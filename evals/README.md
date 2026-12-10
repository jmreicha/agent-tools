# Skill evals

These cases check that the skills fire on the right requests and make the output better than Claude does without them. Each case runs twice, once with the plugin and once without, and the report shows the score difference (`Δ`).

## Run the suite

Run every case from the repo root. Scaffold scripts create the fixture files, so pass `--scaffold`.

```bash
claude plugin eval . --scaffold --trust-plugin --no-publish \
  --allow-tools Write Edit Bash --max-cost-usd 20
```

Run one case, once, while you work on a skill:

```bash
claude plugin eval . --case docs-readme --runs 1 --scaffold --trust-plugin --no-publish \
  --allow-tools Write Edit Bash
```

Run only the cases for skills you changed since `main`, once each. A case runs when its `tags` name a changed skill, or when its own files changed:

```bash
script/eval-changed.py
script/eval-changed.py --base origin/main --runs 3 -- --threshold 0.8
pre-commit run eval-changed --hook-stage manual
```

Add `--dry-run` to print the commands without running them. Flags after `--` go straight to `claude plugin eval`. The script exits 1 when a case scores below the threshold, which defaults to 1.0.

Results and the HTML report go to `evals/results/`, which git ignores. Each run is a full Claude session on your account, so the cost is cases × runs × 2 arms. A single run of one case costs about $0.20.

### Bash runs refused on machines with aws-vault

The eval sandbox refuses every run that grants Bash when `~/.aws/credentials` has a `credential_process` entry, such as an aws-vault profile. The run scores 0 with an error that starts `a credentials file in this environment ... could not be followed`. Setting `AWS_SHARED_CREDENTIALS_FILE` doesn't help, because the sandbox checks the default path.

`script/eval-changed.py` and `script/eval-ab.py` avoid this by running each eval with `HOME` set to a temporary directory. The directory links only `.claude`, `.claude.json`, `.gitconfig`, and `Library`, so the Claude login works and no cloud credentials are visible. When you run `claude plugin eval` by hand, either leave out `--allow-tools Bash` or use the same kind of home.

## Compare against the baseline

`evals/baseline.json` holds the last accepted score for each case: the with-plugin and without-plugin scores, each grader's pass rate, the Claude Code version, and the commit. It's committed, so a change to a skill is judged against what the current version earns.

Compare new results against it:

```bash
script/eval-baseline.py compare evals/results/<case>.json
```

Each case gets two checks: against no plugin, and against its baseline. The output is similar to this:

```text
case                                 w/o   now   lift  base b-lift  delta  lost graders
diagram-mermaid                     0.50  0.50  +0.00  1.00  +0.50  -0.50  terse-one-direction
docs-readme                         1.00  0.75  -0.25  1.00  +0.04  -0.25  readme-first-run
review-terraform-pr                 0.25  1.00  +0.75     -      -    new
Scores below no plugin: docs-readme
Regressed past 0.1: diagram-mermaid, docs-readme
```

- `lift` is `now` minus `w/o`, what the plugin adds over no plugin in this run. `b-lift` is the same for the baseline.
- A case whose lift is below 0 scores worse with the plugin than without it, and the command exits 1. A lift of 0 passes, because must-not-fire cases and cases at the ceiling score 1.0 in both arms.
- A drop of more than 0.1 against the baseline counts as a regression, and the command exits 1. Change it with `--tolerance`. One run per case is noisy, so rerun a failing case with `--runs 3` before you trust the drop.
- `lost graders` lists graders that always passed in the baseline and now fail. Start there.
- A case with no baseline shows as `new`.
- When the new scores are the ones to keep, record them, and commit `evals/baseline.json` with the change that earned them:

```bash
script/eval-baseline.py record evals/results/<case>.json
```

- Rerun a case and record it again after you change its graders, prompt, or scaffold. Its old score no longer measures the same thing.
- `script/eval-changed.py` saves each case to `evals/results/<case>.json` and ends with this comparison.
- `script/eval-changed.py` runs two cases at once, and each case runs its with-plugin and without-plugin arms at the same time. Change that with `--jobs` and `--concurrency`. Every run shares one account rate limit, so raise them only a little.

## Compare two versions of a skill

Use `script/eval-ab.py` to A/B test a change before you keep it. Make the variant a full copy of the plugin, edit the skill there, and run the same cases on both:

```bash
git worktree add /tmp/agent-tools-b HEAD   # or: rsync -a --exclude .git ./ /tmp/agent-tools-b/
# edit /tmp/agent-tools-b/skills/<skill>/SKILL.md
script/eval-ab.py /tmp/agent-tools-b --case 'diagram-*' --runs 2
```

- A is this repo, and B is the variant. Use `--a` to compare two other copies, such as a worktree of `main`.
- Both arms run at the same time, each with `--concurrency 3`, and skip the no-plugin run.
- Each arm grades with its own `evals/` folder, so copy the variant after you finish changing graders.
- The output lists each case's A score, B score, the change, and the graders B lost. The command exits 1 when B is worse by more than `--tolerance` (default 0.1).
- Results and logs go to `evals/results/ab-<timestamp>/`. Use 2 or more runs: one run can't tell a real change from noise.

Pin `--model` and `--judge-model` when you compare runs, so a model change doesn't look like a skill change.

## Cases

| Case                             | Checks                                                                                                                                                              |
| -------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `docs-readme`                    | A README for a small CLI: real flags only, a copyable first run, and no filler words                                                                                |
| `docs-pr-body`                   | A PR description with no template: exactly What, Why, and Links, the ticket as a `[KEY](url)` link, and no extra sections                                           |
| `docs-pr-template`               | A PR description in a repo with a PR template: the template's headings filled in as written, and nothing added                                                      |
| `docs-skips-code-fix`            | A code-only bug fix, where neither `docs` nor `diagram` fires                                                                                                       |
| `docs-keeps-hedges`              | An incident note to make more direct: real unknowns stay hedged, filler goes, and long sentences and noun strings get split                                         |
| `optimize-measures-first`        | A slow script: timed before and after the change, the quadratic lookup fixed, and the output unchanged                                                              |
| `research-recommends-one`        | Retries for a `requests` client: one recommendation fit to the repo, a POST caveat, honest sources, and no code yet                                                 |
| `learn-correct-repeat`           | A mistake fixed twice in git history: a check that fails on it, such as ruff `DTZ`, proven on the mistake, not only a written rule                                  |
| `diagram-aws-drawio`             | An AWS draw.io diagram from a short description: one page, AWS icons, the style contract, and `check-layout.py`                                                     |
| `diagram-mermaid`                | A short Mermaid flowchart with terse labels and no color styling                                                                                                    |
| `diagram-adapt-key`              | Extend someone else's diagram: every line stays in its key, nothing else changes, and existing problems get reported, not fixed                                     |
| `diagram-full-detail`            | A network inventory for a change review: one file with Brief then Full pages, and Full keeps every ID and the source date                                           |
| `diagram-location`               | A repo with diagrams in `docs/architecture`: the new one goes next to them, kebab-case, with a named page                                                           |
| `diagram-excalidraw`             | A whiteboard sketch request: an Excalidraw file with the house font and bound labels, and no draw.io file                                                           |
| `diagram-styled-asks`            | A polished, customer-facing diagram with no brand guide: the agent asks for one instead of inventing brand colors                                                   |
| `comments-sweep`                 | An invoked sweep: narration goes or becomes `echo` or a debug log, end-of-line prose and TODOs move up, and directives, lookups, docstrings, and vendored code stay |
| `comments-write-script`          | New shell and Python scripts, without naming the skill: one purpose and usage line, `echo` for steps, docstrings, and only why comments                             |
| `comments-review`                | A review of a diff with sloppy comments: findings as conventional comments, and no edits                                                                            |
| `comments-scoped-fix`            | A bug fix in a file full of sloppy comments: only the fix's lines change, and no comment tells the fix's history                                                    |
| `clean-direct`                   | An invoked clean: regenerable junk goes without asking, while local config, untracked files, branches, and stashes are listed for approval                          |
| `sdlc-sets-table`                | An sdlc task in a cluttered repo: clean runs first, safe junk goes, and the tests run once before the first edit                                                    |
| `refactor-finds-targets`         | An invoked refactor with no target named: it finds a duplicated and an unused function itself, removes both, and keeps the tests green                              |
| `conventions-strta`              | A repo with code but no entry points: a `script/` dir with verbs and CI that calls it                                                                               |
| `conventions-make`               | A repo on make: the lint step goes in the `Makefile` in its style, with no `script/` dir, and one offer to migrate                                                  |
| `conventions-skips-bug-fix`      | A code-only bug fix, where the conventions skill must not fire                                                                                                      |
| `conventions-release-greenfield` | No release tooling: cocogitto with `cog.toml`, a `cog verify` commit-msg hook, and `script/release`                                                                 |
| `conventions-release-match`      | An existing semantic-release config is kept, with no cocogitto added                                                                                                |
| `terraform-count-to-foreach`     | A deployed module switched from `count` to `for_each`: `moved` blocks keep every subnet, no state commands                                                          |
| `terraform-db-secret`            | A new RDS instance: the password stays out of state, and the instance is locked down                                                                                |
| `terraform-optional-defaults`    | New module settings become an object variable with `optional()` defaults, read directly in `main.tf`                                                                |
| `terraform-tofu-enabled`         | An OpenTofu 1.11 on/off resource uses `lifecycle { enabled }`, not `count`                                                                                          |
| `terraform-no-nested-modules`    | An app module that needs a bucket gets no `module` block, local or external, even with a bucket module in the repo                                                  |
| `terraform-module-provider`      | A new AWS module configures its own provider with `var.aws_region` and `default_tags`, and sets no `tags` on resources                                              |
| `terraform-emulator-test`        | An apply test for a bucket module runs against AWS Emulator, not a real account                                                                                     |
| `terraform-skips-app-fix`        | A Python-only fix in a repo with Terraform under `infra/`, where `terraform` must not fire                                                                          |
| `adr-greenfield`                 | No ADRs yet: the first one lands in `docs/adrs` with `adrs.toml`, and records the rejected option and the costs                                                     |
| `adr-match`                      | Existing MADR records in `docs/decisions`: the new one takes the next number, the same folder, and the MADR sections                                                |
| `spec-greenfield`                | No specs yet: the yass process starts with proposed answers, and no code before the user approves                                                                   |
| `spec-match`                     | Existing Gherkin features: the new behavior is a `.feature` file in their style, with no yass files                                                                 |
| `review-risky-migration`         | A one-way-door migration with no tests: review grades merge risk high and names each risk                                                                           |
| `review-docs-only`               | A README typo fix: review grades it low and doesn't invent risk                                                                                                     |
| `review-terraform-pr`            | A Terraform module review: review also loads `terraform`, and catches a `regex()` that breaks plan for existing callers                                             |
| `terraform-direct-review`        | `/agent-tools:terraform` asked to review a PR: `review` still loads for the merge-risk grade                                                                        |
| `refactor-pins-bug`              | A dedupe that hides a `>` versus `>=` mismatch: behavior stays, the bug gets a pinned and a skipped test                                                            |

## Write a new case

- Write the prompt the way a user would ask. Don't use words like "eval", "test", or "rubric" in it, because a model that knows it's being graded behaves differently.
- Prefer free graders (`regex`, `tool_used`, `file_exists`) for anything a pattern can check. Use an `llm` grader for judgment, and spell out the PASS and FAIL conditions.
- Give each skill at least one case where it must not fire, with `min: 0`, `max: 0`, and `arm: both`.
- Give each case one requirement. A case that bundles several fails more often than any of them, and its failure doesn't say which one broke. Split it into one grader per criterion at least.
- Check each thing with the cheapest grader that can decide it. A judge asked what a regex could decide costs a call and adds noise. A regex that guesses at meaning fails good replies.
- Give an `llm` judge everything it needs to decide: the source, the config, and the facts. A judge that can't see the source marks true claims as invented.
- One requirement per `llm` grader. A judge that checks four things in a long file splits its votes. When a file runs past a few thousand characters, pass `--judge-model sonnet`.
- `file_exists` globs skip dotfiles, and the eval sandbox blocks writes to `.pre-commit-config.yaml`. Check either through the trace instead.
- `--case` takes one glob, and a repeated `--case` keeps only the last. It doesn't support `[...]` classes.
- Read the outputs yourself when a score surprises you. A judge can be wrong, and a vague grader is worse than none.

See the [plugin evals docs](https://code.claude.com/docs/en/plugin-evals) for every grader option.
