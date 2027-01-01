#!/usr/bin/env python3
"""Run the eval cases for skills changed since a base ref.

Usage: script/eval-changed.py [--base main] [--runs 3] [--max-cost-usd 10] [--jobs 2] [--concurrency 2] [--judge-model sonnet] [--model M] [--fresh] [--name-skill] [--dry-run] [-- extra eval flags]

Each case writes evals/results/<case>.json, and the run ends with a comparison against
evals/baseline.json. Accept the new scores with script/eval-baseline.py record.

A case skips its no-plugin runs while the recorded no-plugin score still stands. --fresh runs them anyway.
--name-skill starts each prompt with the skill's command, to test a skill on a model that rarely loads one by itself.
"""

import argparse
import importlib.util
import json
import os
import re
import shutil
import subprocess
import tempfile
from concurrent.futures import ThreadPoolExecutor
import sys
from pathlib import Path

REPO = Path(__file__).parent.parent
EVALS = REPO / "evals"

_spec = importlib.util.spec_from_file_location("eval_baseline", Path(__file__).parent / "eval-baseline.py")
assert _spec and _spec.loader
eb = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(eb)

# The eval sandbox refuses Bash runs when ~/.aws holds a credential_process (aws-vault), so runs
# get a home with only the Claude login: config, keychain, and git identity.
HOME_LINKS = (".claude", ".claude.json", ".gitconfig", "Library")

# A case still gets only the tools its allowed_tools lists, so web access reaches just the research cases.
GRANTED_TOOLS = ("Write", "Edit", "Bash", "WebFetch", "WebSearch")

# Haiku misreads long traces, such as a benchmark run before an edit, so judge with Sonnet.
JUDGE_MODEL = "sonnet"


def parse_tags(text):
    match = re.search(r"^tags:\s*\[([^\]]*)\]", text, re.M)
    return {t.strip() for t in match.group(1).split(",") if t.strip()} if match else set()


def load_cases():
    return {p.parent.name: parse_tags(p.read_text()) for p in sorted(EVALS.glob("*/prompt.md"))}


def select_cases(paths, cases):
    skills, picked = set(), set()
    for path in paths:
        parts = Path(path).parts
        if len(parts) > 2 and parts[0] == "skills":
            skills.add(parts[1])
        elif len(parts) > 2 and parts[0] == "evals" and parts[1] in cases:
            picked.add(parts[1])
    picked |= {name for name, tags in cases.items() if tags & skills}
    return sorted(picked)


def changed_paths(base):
    git = lambda *a: subprocess.run(["git", *a], cwd=REPO, check=True, capture_output=True, text=True).stdout.split()
    merge_base = git("merge-base", "HEAD", base)[0]
    # Uncommitted and untracked work counts, so this runs before the first commit too.
    return git("diff", "--name-only", merge_base) + git("ls-files", "--others", "--exclude-standard")


def model_args(model, judge_model=None):
    # A gateway serves only its own models, so the model under test judges unless told otherwise.
    judge = ["--judge-model", judge_model or model or JUDGE_MODEL]
    return ["--model", model, *judge] if model else judge


def build_cmd(case, runs, max_cost, concurrency, out, extra, judge_model=None, model=None):
    return [
        "claude", "plugin", "eval", ".", "--case", case, "--runs", runs, "--concurrency", concurrency,
        "--max-cost-usd", max_cost, *model_args(model, judge_model), "--scaffold", "--trust-plugin", "--no-publish",
        "--allow-tools", *GRANTED_TOOLS, "--json", str(out), *extra,
    ]


def plan_arms(cases, baseline, runs, extra, fresh=False, reusable=eb.reusable):
    """Extra flags per case: skip the no-plugin arm wherever its recorded score still stands."""
    both = fresh or any(a.split("=")[0] == "--ablation" for a in extra)
    return {c: ["--ablation", "none"] if not both and reusable(baseline.get(c), c, runs) else [] for c in cases}


def owner(case, skills):
    return max((s for s in skills if case.startswith(f"{s}-")), key=len, default=None)


def name_skill(text, skill):
    front = re.match(r"^---\n.*?\n---\n\s*", text, re.DOTALL)
    at = front.end() if front else 0
    return f"{text[:at]}/agent-tools:{skill} {text[at:]}"


def nameable(prompts, skills):
    """The skill to name per case. Must-not-fire cases, and prompts that already name one, are left out."""
    return {
        case: skill
        for case, text in prompts.items()
        if (skill := owner(case, skills)) and "negative" not in parse_tags(text) and not re.search(r"^/agent-tools:", text, re.M)
    }


def named_plugin(target, named):
    """A copy of the plugin whose prompts name the skill, so the real cases stay as they are."""
    shutil.copytree(REPO, target, ignore=shutil.ignore_patterns(".git", "results", ".*_cache", "__pycache__"))
    for case, skill in named.items():
        prompt = target / "evals" / case / "prompt.md"
        prompt.write_text(name_skill(prompt.read_text(), skill))
        # A slash command loads the skill without a Skill call, so these would fail every run.
        for grader in eb.fired_graders(case, target / "evals"):
            (prompt.parent / "graders" / f"{grader}.md").unlink()
    return target


def session_count(plan, runs):
    return sum(runs * (1 if flags else 2) for flags in plan.values())


def eval_home(real_home, home):
    for name in HOME_LINKS:
        if (real_home / name).exists():
            (home / name).symlink_to(real_home / name)
    return home


def eval_env(home):
    return {**os.environ, "HOME": str(home)}


def parse_args(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--base", default="main", help="Git ref to compare against (default: main)")
    # One run is noisy: a lucky pass became a baseline that later runs could never match.
    ap.add_argument("--runs", default="3", help="Runs per case and arm (default: 3)")
    ap.add_argument("--max-cost-usd", default="10", help="Cost ceiling per case, across all its runs (default: 10)")
    ap.add_argument("--jobs", type=int, default=2, help="Cases to run at once (default: 2)")
    ap.add_argument("--concurrency", default="2", help="Agent runs at once within a case, so both arms run together (default: 2)")
    ap.add_argument("--judge-model", help=f"Model for LLM graders (default: --model, else {JUDGE_MODEL})")
    ap.add_argument("--model", default=os.environ.get("EVAL_MODEL"), help="Model to run, and to judge with unless --judge-model is set (default: $EVAL_MODEL, else Claude)")
    ap.add_argument("--fresh", action="store_true", help=f"Run the no-plugin arm for every case, even where the recorded score is under {eb.MAX_AGE_DAYS} days old and the case hasn't changed")
    ap.add_argument("--name-skill", action="store_true", help="Start each prompt with /agent-tools:<skill>, and skip the no-plugin arm, which has no such command")
    ap.add_argument("--dry-run", action="store_true", help="Print the commands, run nothing")
    args, extra = ap.parse_known_args(argv)
    return args, [a for a in extra if a != "--"]


def main():
    args, extra = parse_args()

    cases = select_cases(changed_paths(args.base), load_cases())
    if not cases:
        print(f"No eval cases cover the changes since {args.base}.")
        return 0

    named = {}
    if args.name_skill:
        skills = [p.parent.name for p in (REPO / "skills").glob("*/SKILL.md")]
        named = nameable({c: (EVALS / c / "prompt.md").read_text() for c in cases}, skills)
        cases = sorted(named)

    recorded = eb.baseline_path(args.model)
    plan = {c: ["--ablation", "none"] for c in cases} if args.name_skill else plan_arms(cases, json.loads(recorded.read_text()) if recorded.exists() else {}, int(args.runs), extra, args.fresh)
    reused = sum(bool(flags) for flags in plan.values())
    print(f"{len(cases)} cases, up to {session_count(plan, int(args.runs))} agent sessions. {reused} skip the no-plugin arm.", flush=True)

    # Only symlinks live here, so cleanup never touches the real files.
    home_dir = tempfile.TemporaryDirectory(prefix="eval-home-")
    env = eval_env(eval_home(Path.home(), Path(home_dir.name)))
    plugin_dir = tempfile.TemporaryDirectory(prefix="eval-plugin-")
    plugin = named_plugin(Path(plugin_dir.name) / "agent-tools", named) if named and not args.dry_run else REPO

    def run(case):
        out = EVALS / "results" / f"{case}.json"
        cmd = build_cmd(case, args.runs, args.max_cost_usd, args.concurrency, out, [*plan[case], *extra], args.judge_model, args.model)
        if args.dry_run:
            return case, "+ " + " ".join(cmd), True, None
        # Capture output so parallel cases don't interleave their logs.
        proc = subprocess.run(cmd, cwd=plugin, env=env, capture_output=True, text=True)
        return case, "+ " + " ".join(cmd) + "\n" + proc.stdout + proc.stderr, proc.returncode == 0, out if out.exists() else None

    # Every run shares one account rate limit, so keep jobs x concurrency modest.
    failed, outputs = [], []
    with ThreadPoolExecutor(max_workers=max(1, args.jobs)) as pool:
        for case, log, ok, out in pool.map(run, cases):
            print(log, flush=True)
            if not ok:
                failed.append(case)
            if out:
                outputs.append(str(out))

    if failed:
        print(f"Below threshold or errored: {', '.join(failed)}")
    # The baseline comparison is the real verdict: did this change make any case worse?
    regressed = bool(outputs) and subprocess.run([sys.executable, str(REPO / "script" / "eval-baseline.py"), "compare", *outputs, *(["--model", args.model] if args.model else [])], cwd=REPO).returncode != 0
    return 1 if failed or regressed else 0


if __name__ == "__main__":
    sys.exit(main())
