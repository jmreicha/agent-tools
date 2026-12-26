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
import json
import os
import subprocess
import sys
from datetime import date
from pathlib import Path

REPO = Path(__file__).parent.parent
BASELINE = REPO / "evals" / "baseline.json"


def baseline_path(model):
    # Each model earns different scores, so its runs are judged only against its own history.
    if not model:
        return BASELINE
    return REPO / "evals" / "baselines" / (model.replace("/", "-") + ".json")


# The agent ran out of time or turns: graders may pass on half-done work, so the run fails.
UNFINISHED = ("timed out after", "Reached maximum number of turns")


def unfinished(run):
    return any(m in (run.get("error") or "") for m in UNFINISHED)


def _arm(runs):
    # Other errors measure the harness, not the skill, so those runs don't count.
    good = [r for r in runs or [] if not r.get("error") or unfinished(r)]
    if not good:
        return None, {}, 0
    score = round(sum(0 if unfinished(r) else r["score"] for r in good) / len(good), 3)
    names = {g["name"] for r in good for g in r["graders"]}
    rates = {n: round(sum(g["passed"] and not unfinished(r) for r in good for g in r["graders"] if g["name"] == n) / len(good), 3) for n in sorted(names)}
    return score, rates, len(good)


def summarize(result):
    out = {}
    for case in result["cases"]:
        with_score, graders, runs = _arm(case["arms"].get("with"))
        without_score, _, _ = _arm(case["arms"].get("without"))
        out[case["name"]] = {
            "with": with_score,
            "without": without_score,
            "runs": runs,
            "graders": graders,
            "claude": result.get("claudeVersion"),
            "model": (result.get("suite") or {}).get("modelOverride"),
            "started": result.get("startedAt"),
        }
    return out


def record(baseline, results, commit):
    # Newest run wins when several result files cover the same case.
    for result in sorted(results, key=lambda r: r.get("startedAt") or ""):
        for name, summary in summarize(result).items():
            if summary["with"] is not None:
                # A/B runs skip the no-plugin arm, so keep the last no-plugin score we have.
                if summary["without"] is None and name in baseline:
                    summary["without"] = baseline[name].get("without")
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
        if base and cur["with"] is not None:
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
