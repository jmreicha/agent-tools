#!/usr/bin/env python3
"""Record eval results as the baseline, or compare new results against it.

Usage:
  script/eval-baseline.py record evals/results/<run>.json ...
  script/eval-baseline.py compare evals/results/<run>.json ... [--tolerance 0.1]

compare shows each case's lift over no plugin, now and in the baseline, and exits 1 when a
case regressed against the baseline or scores below no plugin.

The baseline lives in evals/baseline.json and is committed, so every change is judged
against the scores the last accepted version earned. Runs on another model (--model, or
EVAL_MODEL from script/eval-gateway) use evals/baselines/<model>.json instead.
"""

import argparse
import hashlib
import json
import os
import re
import subprocess
import sys
from datetime import date
from pathlib import Path

REPO = Path(__file__).parent.parent
CASES = REPO / "evals"
BASELINE = CASES / "baseline.json"
# The default model moves without notice, so a no-plugin score this old no longer describes it.
MAX_AGE_DAYS = 30


def baseline_path(model):
    # Each model earns different scores, so its runs are judged only against its own history.
    if not model:
        return BASELINE
    return REPO / "evals" / "baselines" / (model.replace("/", "-") + ".json")


# The agent ran out of time or turns: graders may pass on half-done work, so the run fails.
UNFINISHED = ("timed out after", "Reached maximum number of turns")


def unfinished(run):
    return any(m in (run.get("error") or "") for m in UNFINISHED)


NAMES_SKILL = re.compile(r"\s*/agent-tools:[a-z0-9-]+\b")


def own_prompt(case, cases=CASES):
    f = cases / case / "prompt.md"
    return re.sub(r"^---\n.*?\n---\n", "", f.read_text(), count=1, flags=re.DOTALL) if f.exists() else ""


def grader_files(case, cases=CASES):
    return {f.stem: f.read_text() for f in (cases / case / "graders").glob("*.md")}


def _has(meta, field, value):
    return bool(re.search(rf"^{field}:\s*{value}\s*$", meta, re.M))


def fired_graders(case, cases=CASES):
    """Graders that check that the model loaded a skill. A must-not-fire grader isn't one."""
    return {name for name, meta in grader_files(case, cases).items() if _has(meta, "tool", "Skill") and not _has(meta, "max", "0")}


def with_only_graders(case, cases=CASES):
    """Graders that say whether a skill fired, which can't pass without the plugin."""
    return {
        name
        for name, meta in grader_files(case, cases).items()
        if (_has(meta, "tool", "Skill") and not _has(meta, "arm", "both")) or _has(meta, "arm", "with")
    }


def _as_loaded(run, fired):
    # A slash command loads the skill without a Skill call, so these graders would fail on a skill that did load.
    graders = [{**g, "passed": g["passed"] or g["name"] in fired} for g in run["graders"]]
    scored = [g for g in graders if g.get("scored")]
    total = sum(g.get("weight", 1) for g in scored)
    score = sum(g.get("weight", 1) for g in scored if g["passed"]) / total if total else run["score"]
    return {**run, "graders": graders, "score": score}


def _score(run, skip):
    scored = [g for g in run["graders"] if g.get("scored")]
    kept = [g for g in scored if g["name"] not in skip]
    if not kept or len(kept) == len(scored):
        return run["score"]
    return sum(g.get("weight", 1) for g in kept if g["passed"]) / sum(g.get("weight", 1) for g in kept)


def _counted(runs):
    # Other errors measure the harness, not the skill, so those runs don't count.
    return [r for r in runs or [] if not r.get("error") or unfinished(r)]


def _load_rate(runs, fired):
    # A run that ran out of turns scores 0, but it still shows whether the model loaded the skill.
    checks = [g["passed"] for r in _counted(runs) for g in r["graders"] if g["name"] in fired]
    return round(sum(checks) / len(checks), 3) if checks else None


def _arm(runs, skip=frozenset()):
    good = _counted(runs)
    if not good:
        return None, {}, 0
    score = round(sum(0 if unfinished(r) else _score(r, skip) for r in good) / len(good), 3)
    names = {g["name"] for r in good for g in r["graders"]}
    rates = {n: round(sum(g["passed"] and not unfinished(r) for r in good for g in r["graders"] if g["name"] == n) / len(good), 3) for n in sorted(names)}
    return score, rates, len(good)


def summarize(result, cases=CASES):
    out = {}
    for case in result["cases"]:
        without_score, _, without_runs = _arm(case["arms"].get("without"))
        # With one arm, claude plugin eval counts the skill-fired graders too. Leave them out, so scores match two-arm runs.
        skip = frozenset() if case["arms"].get("without") else with_only_graders(case["name"], cases)
        with_runs, fired = case["arms"].get("with"), fired_graders(case["name"], cases)
        case_names_skill = bool(NAMES_SKILL.match(own_prompt(case["name"], cases)))
        named = not case_names_skill and bool(NAMES_SKILL.match(case.get("promptMarkdown") or ""))
        if named:
            with_runs = [_as_loaded(r, fired) for r in with_runs or []]
        with_score, graders, runs = _arm(with_runs, skip)
        if named:
            graders = {name: rate for name, rate in graders.items() if name not in fired}
        out[case["name"]] = {
            "with": with_score,
            "without": without_score,
            "runs": runs,
            "without_runs": without_runs,
            "loads": None if named or case_names_skill else _load_rate(with_runs, fired),
            "named": named,
            "graders": graders,
            "claude": result.get("claudeVersion"),
            "model": (result.get("suite") or {}).get("modelOverride"),
            "started": result.get("startedAt"),
        }
    return out


def fingerprint(case, cases=CASES):
    digest = hashlib.sha256()
    for f in sorted(p for p in (cases / case).rglob("*") if p.is_file() and not p.name.startswith(".")):
        digest.update(f.relative_to(cases).as_posix().encode() + b"\0" + f.read_bytes() + b"\0")
    return digest.hexdigest()[:12]


def reusable(entry, case, runs, cases=CASES, today=None):
    """Whether the recorded no-plugin score still stands, so a new run can skip that arm."""
    if not entry or entry.get("without") is None or not entry.get("without_recorded"):
        return False
    age = (today or date.today()) - date.fromisoformat(entry["without_recorded"])
    return age.days <= MAX_AGE_DAYS and entry.get("without_runs", 0) >= runs and entry.get("without_case") == fingerprint(case, cases)


def fill_without(now, baseline, cases=CASES, today=None):
    filled, reused = dict(now), []
    for case, summary in now.items():
        if summary["without"] is None and reusable(baseline.get(case), case, 1, cases, today):
            filled[case] = {**summary, "without": baseline[case]["without"]}
            reused.append(case)
    return filled, reused


def record(baseline, results, commit):
    # Newest run wins when several result files cover the same case.
    for result in sorted(results, key=lambda r: r.get("startedAt") or ""):
        for name, summary in summarize(result).items():
            if summary["with"] is not None:
                if summary["without"] is not None:
                    summary |= {"without_recorded": date.today().isoformat(), "without_case": fingerprint(name)}
                elif name in baseline:
                    # This run skipped the no-plugin arm, so keep the last score, with the date and case files that earned it.
                    summary |= {k: v for k, v in baseline[name].items() if k.startswith("without")}
                if summary["named"] and name in baseline:
                    # Only a run that picks its own skill can measure this.
                    summary["loads"] = baseline[name].get("loads")
                baseline[name] = {**summary, "commit": commit, "recorded": date.today().isoformat()}
    return dict(sorted(baseline.items()))


def _lift(summary):
    # Lift is what the plugin adds over no plugin; A/B runs have no no-plugin arm.
    if not summary or summary.get("with") is None or summary.get("without") is None:
        return None
    return round(summary["with"] - summary["without"], 3)


def negative_lift(now):
    # Lift 0 passes: must-not-fire cases and cases at the ceiling score 1.0 in both arms.
    return sorted(name for name, summary in now.items() if (_lift(summary) or 0) < 0)


def compare(baseline, now, tolerance):
    rows, regressed = [], []
    for name in sorted(now):
        cur, base = now[name], baseline.get(name)
        row = {"case": name, "with": cur["with"], "without": cur["without"], "lift": _lift(cur), "baseline": None, "base_lift": _lift(base), "delta": None, "lost": []}
        # A run told which skill to use and one that had to pick it aren't comparable.
        if base and cur["with"] is not None and bool(base.get("named")) == bool(cur.get("named")):
            row["baseline"] = base["with"]
            row["delta"] = round(cur["with"] - base["with"], 3)
            row["lost"] = sorted(g for g, rate in base["graders"].items() if rate == 1.0 and cur["graders"].get(g, 0) < 1.0)
            if row["delta"] < -tolerance:
                regressed.append(name)
        rows.append(row)
    return rows, regressed


def _fmt(x):
    return "-" if x is None else f"{x:.2f}"


def _signed(x):
    return "-" if x is None else f"{x:+.2f}"


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("action", choices=["record", "compare"])
    ap.add_argument("results", nargs="+", type=Path, help="Result files from claude plugin eval --json")
    ap.add_argument("--tolerance", type=float, default=0.1, help="Allowed drop before a case counts as a regression (default: 0.1)")
    ap.add_argument("--model", default=os.environ.get("EVAL_MODEL"), help="Model the results came from; picks its baseline file (default: $EVAL_MODEL, else Claude)")
    args = ap.parse_args()

    path = baseline_path(args.model)
    results = [json.loads(p.read_text()) for p in args.results]
    baseline = json.loads(path.read_text()) if path.exists() else {}

    if args.action == "record":
        commit = subprocess.run(["git", "rev-parse", "--short", "HEAD"], cwd=REPO, capture_output=True, text=True).stdout.strip()
        updated = record(baseline, results, commit)
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(json.dumps(updated, indent=2) + "\n")
        print(f"Recorded {len(updated)} cases in {path.relative_to(REPO)}")
        return 0

    if not path.exists():
        print(f"No baseline at {path.relative_to(REPO)}, so nothing was checked for regressions.", file=sys.stderr)

    now = {}
    for result in sorted(results, key=lambda r: r.get("startedAt") or ""):
        now.update(summarize(result))
    now, reused = fill_without(now, baseline)
    if reused:
        print(f"Reused the recorded no-plugin score for {len(reused)} of {len(now)} cases.")
    rows, regressed = compare(baseline, now, args.tolerance)
    hurts = negative_lift(now)
    print(f"{'case':34} {'w/o':>5} {'now':>5} {'lift':>6} {'base':>5} {'b-lift':>6} {'delta':>6}  lost graders")
    for r in rows:
        delta = "new" if r["baseline"] is None else _signed(r["delta"])
        print(
            f"{r['case']:34} {_fmt(r['without']):>5} {_fmt(r['with']):>5} {_signed(r['lift']):>6} "
            f"{_fmt(r['baseline']):>5} {_signed(r['base_lift']):>6} {delta:>6}  {', '.join(r['lost'])}"
        )
    if hurts:
        print(f"Scores below no plugin: {', '.join(hurts)}")
    if regressed:
        print(f"Regressed past {args.tolerance}: {', '.join(regressed)}")
    return 1 if regressed or hurts else 0


if __name__ == "__main__":
    sys.exit(main())
