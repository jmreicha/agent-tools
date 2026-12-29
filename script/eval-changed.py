#!/usr/bin/env python3
"""Run the eval cases for skills changed since a base ref.

Usage: script/eval-changed.py [--base main] [--runs 3] [--max-cost-usd 10] [--jobs 2] [--concurrency 2] [--judge-model sonnet] [--model M] [--dry-run] [-- extra eval flags]

Each case writes evals/results/<case>.json, and the run ends with a comparison against
evals/baseline.json. Accept the new scores with script/eval-baseline.py record.
"""

import argparse
import os
import re
import subprocess
import tempfile
from concurrent.futures import ThreadPoolExecutor
import sys
from pathlib import Path

REPO = Path(__file__).parent.parent
EVALS = REPO / "evals"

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
    ap.add_argument("--dry-run", action="store_true", help="Print the commands, run nothing")
    args, extra = ap.parse_known_args(argv)
    return args, [a for a in extra if a != "--"]


def main():
    args, extra = parse_args()

    cases = select_cases(changed_paths(args.base), load_cases())
    if not cases:
        print(f"No eval cases cover the changes since {args.base}.")
        return 0

    # Only symlinks live here, so cleanup never touches the real files.
    home_dir = tempfile.TemporaryDirectory(prefix="eval-home-")
    env = eval_env(eval_home(Path.home(), Path(home_dir.name)))

    def run(case):
        out = EVALS / "results" / f"{case}.json"
        cmd = build_cmd(case, args.runs, args.max_cost_usd, args.concurrency, out, extra, args.judge_model, args.model)
        if args.dry_run:
            return case, "+ " + " ".join(cmd), True, None
        # Capture output so parallel cases don't interleave their logs.
        proc = subprocess.run(cmd, cwd=REPO, env=env, capture_output=True, text=True)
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
