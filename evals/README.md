# Skill evals

These cases check that the skills fire on the right requests and make the output better than Claude does without them. Each case runs twice, once with the plugin and once without, and the report shows the score difference (`Δ`).

## Run the suite

Run every case from the repo root. Scaffold scripts create the fixture files, so pass `--scaffold`.

```bash
claude plugin eval . --scaffold --trust-plugin --no-publish \
  --allow-tools Write Edit Bash WebFetch WebSearch --max-cost-usd 20
```

Run one case, once, while you work on a skill:

```bash
claude plugin eval . --case docs-readme --runs 1 --scaffold --trust-plugin --no-publish \
  --allow-tools Write Edit Bash WebFetch WebSearch
```

Run only the cases for skills you changed since `main`, 3 times each in both arms. A case runs when its `tags` name a changed skill, or when its own files changed:

```bash
script/eval-changed.py
script/eval-changed.py --base origin/main --runs 5 -- --threshold 0.8
pre-commit run eval-changed --hook-stage manual
```

The without-plugin score only moves when the case or the model does, so a case skips those runs while its recorded score still stands. A score stands for 30 days, as long as the case's files haven't changed and it came from at least as many runs as you ask for. `--fresh` runs both arms anyway.

The first line of output gives the number of agent sessions. Check it with `--dry-run` first, because every session counts against your account's usage.

Add `--dry-run` to print the commands without running them. Flags after `--` go straight to `claude plugin eval`. The script exits 1 when a case scores below the threshold, which defaults to 1.0.

Results and the HTML report go to `evals/results/`, which git ignores. Each run is a full Claude session on your account, so the cost is cases × runs × 2 arms, or 1 arm where the recorded score is reused. In December 2026, one run of one case with both arms cost $0.30 to $2.40 in list-price usage, and cases that spawn subagents cost the most.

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
- A drop of more than 0.1 against the baseline counts as a regression, and the command exits 1. Change it with `--tolerance`. Record a baseline only from 3 or more runs. One lucky pass sets a score that later runs can't match.
- `lost graders` lists graders that always passed in the baseline and now fail. Start there.
- A case with no baseline shows as `new`.
- When the new scores are the ones to keep, record them, and commit `evals/baseline.json` with the change that earned them:

```bash
script/eval-baseline.py record evals/results/<case>.json
```

- The pre-commit hook rebuilds the score table in [skills/README.md](../skills/README.md) from this file. When the table changes, the commit stops so you can stage it and commit again.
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

Pin `--model` and `--judge-model` when you compare runs, so a model change doesn't look like a skill change. `--model` alone also makes that model the judge. In `eval-changed.py`, it also compares against that model's own baseline, and warns when there isn't one.

## Run against another model

The same cases, graders, and scripts can test a non-Claude model, such as glm-5.3, through a gateway with an Anthropic-compatible route, such as [Bifrost](https://docs.getbifrost.ai/). Claude Code still runs the agent loop, so only the model changes.

1. Point at the gateway and its key. The key can come from a variable, a file, or 1Password:

   ```bash
   export EVAL_GATEWAY_URL=https://<gateway>/anthropic
   export EVAL_GATEWAY_KEY_FILE=~/.config/agent-tools/bifrost-evals-vk   # or EVAL_GATEWAY_KEY_REF=op://<vault>/<item>/credential
   ```

2. Put `script/eval-gateway <model>` in front of any eval command. Use the model name the gateway knows:

   ```bash
   script/eval-gateway zai-coder/glm-5.3 script/eval-changed.py --runs 3
   script/eval-gateway zai-coder/glm-5.3 script/eval-ab.py /tmp/agent-tools-b --case 'docs-*' --runs 3
   script/eval-gateway zai-coder/glm-5.3 claude plugin eval . --tag review --runs 1 \
     --model zai-coder/glm-5.3 --judge-model zai-coder/glm-5.3 \
     --scaffold --trust-plugin --no-publish --allow-tools Write Edit Bash WebFetch WebSearch --json evals/results/glm-review.json
   ```

3. Record and compare with the same prefix. The model gets its own baseline in `evals/baselines/<model>.json`, so its scores are judged only against its own history:

   ```bash
   script/eval-gateway zai-coder/glm-5.3 script/eval-baseline.py record evals/results/glm-review.json
   ```

`skills/README.md` shows each model's scores in its own table.

### Loading a skill and following it are two measures

A skill helps only when the model loads it, so the score table has a column for each:

- **Loads on its own** is how often the model picked the right skill from a prompt that doesn't name it.
- **Without skill and With skill** show how much the skill helps.

When a model rarely loads skills, its "With skill" score says little about the skill. Run it with `--name-skill`, which starts each prompt with `/agent-tools:<skill>`:

```bash
script/eval-gateway <model> script/eval-changed.py --name-skill --runs 3
```

Run the cases without the flag first, because only those runs give a load rate and a no-skill score. `record` keeps both when you record a named run, and marks the case so the score table says the prompt named the skill. Record the named run only for cases where the model didn't load the skill every time. `compare` gives no delta between a named run and a normal one. Cases where no skill should load, and cases whose own prompt already names one, are skipped.

Nemotron 3 Ultra needs this. It sees the skills and can name the right one when asked, but usually starts on the task without loading one. A line in `CLAUDE.md` telling it to load every matching skill first got 1 of 5 sessions to load the right skill.

### NVIDIA's free models

NVIDIA Build serves open models on a free key, such as `moonshotai/kimi-k3.1-pro` and `nvidia/nemotron-3-ultra-550b-a55b`. Its API speaks the OpenAI format for these models, and Claude Code needs the Anthropic one, so add it to Bifrost as a custom provider:

```json
"nvidia": {
  "keys": [{ "name": "nvidia-key", "value": "env.NVIDIA_API_KEY", "models": ["*"], "weight": 1.0 }],
  "network_config": { "base_url": "https://integrate.api.nvidia.com", "default_request_timeout_in_seconds": 300 },
  "custom_provider_config": {
    "base_provider_type": "openai",
    "allowed_requests": { "chat_completion": true, "chat_completion_stream": true }
  }
}
```

The virtual key must allow the `nvidia` provider. Put the provider name in front of the full model name, so Nemotron models have `nvidia/` twice: `script/eval-gateway nvidia/nvidia/nemotron-3-ultra-550b-a55b ...`. Tested on 2027-01-01 with Bifrost 2.10.0: both Nemotron 3.5 Lightning and Nemotron 3 Ultra answered and called tools, and Ultra finished one eval case in 32 seconds. Kimi, GLM, MiniMax, and Step timed out after 50 seconds, and Qwen was overloaded. Users report a limit of 40 requests a minute, so start with `--jobs 1 --concurrency 1`.

What to expect:

- The model under test is also the judge for LLM graders, because the gateway can't serve Claude. Its LLM-grader scores are softer than Sonnet's, so don't compare its numbers with `evals/baseline.json`. The question each model's baseline answers is whether the skill helps that model.
- The cost line in the output is a Claude list-price estimate. Check usage in the gateway instead.
- Start with the skills whose cases show the most lift, with `--tag <skill>`.
- Bifrost logs a failed streaming request before each answer. Claude Code retries without streaming, and the retry succeeds.
- On Linux, runs that grant Bash need `bubblewrap` and `socat` for the sandbox. Without them, every run is refused and scores 0.
- glm-5.3 is slower than Claude, so long cases can hit their 300s timeout; slow cases set `timeout_seconds: 600`. A run that times out or runs out of turns scores 0, even when its files pass the graders.
- The 3-run glm-5.3 pass over the docs and review tags used about 1M tokens per case.

## Check skills without an eval

The `skillevaluator` pre-commit hook runs the static checks from [SkillEvaluator](https://github.com/NVIDIA/SkillEvaluator) when a `SKILL.md` changes. It calls no model. It fails on frontmatter that an agent can't parse and on hidden Unicode characters, and it takes about 10 seconds.

Its security scan isn't in the hook, because it flags the skills' own examples of what not to do. Run it by hand on a skill you didn't write:

```bash
uvx --python 3.13 skillevaluator@1.5.0 validate <skill-dir> --tiers 1 --type skill --checks security,code-integrity --report cli
```

## Cases

| Case                                 | Checks                                                                                                                                                                  |
| ------------------------------------ | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `docs-readme`                        | A README for a small CLI: real flags only, a copyable first run, and no filler words                                                                                    |
| `docs-pr-body`                       | A PR description with no template: exactly What, Why, and Links, each link as a bare full URL, and no extra sections                                                    |
| `docs-pr-template`                   | A PR description in a repo with a PR template: the template's headings filled in as written, and nothing added                                                          |
| `docs-skips-code-fix`                | A code-only bug fix, where neither `docs` nor `diagram` fires                                                                                                           |
| `optimize-measures-first`            | A slow script: timed before and after the change, the quadratic lookup fixed, and the output unchanged                                                                  |
| `optimize-go-allocs`                 | A Go report renderer that concatenates in a loop: benchmarks with allocation stats before and after, the real hot spot fixed, and the padded struct left alone          |
| `research-recommends-one`            | Retries for a `requests` client: one recommendation fit to the repo, a POST caveat, honest sources, and no code yet                                                     |
| `research-checks-upstream`           | A handoff asks to patch a third-party chart: upstream's releases and issues are read first, and the reply says a rewrite drops the broken part                          |
| `learn-correct-repeat`               | A mistake fixed twice in git history: a check that fails on it, such as ruff `DTZ`, proven on the mistake, not only a written rule                                      |
| `diagram-aws-drawio`                 | An AWS draw.io diagram from a short description: Network and Security pages, AWS icons, the style contract, and `check-layout.py`                                       |
| `diagram-mermaid`                    | A short Mermaid flowchart with terse labels and no color styling                                                                                                        |
| `diagram-full-detail`                | A network inventory for a change review: one file with Brief then Full pages, and Full keeps every ID and the source date                                               |
| `diagram-k8s-pages`                  | A Kubernetes app from a text description: Network and Security pages with Kubernetes content, and `check-layout.py`                                                     |
| `diagram-security-issues`            | An EKS service with risky IAM and security groups: the issues get flagged, and only on the Security page                                                                |
| `diagram-location`                   | A repo with diagrams in `docs/architecture`: the new one goes next to them, kebab-case, with a named page                                                               |
| `diagram-excalidraw`                 | A whiteboard sketch request: an Excalidraw file with the house font and bound labels, and no draw.io file                                                               |
| `diagram-styled-asks`                | A polished, customer-facing diagram with no brand guide: the agent asks for one instead of inventing brand colors                                                       |
| `comments-sweep`                     | An invoked sweep: narration goes or becomes `echo` or a debug log, end-of-line prose and TODOs move up, and directives, lookups, docstrings, and vendored code stay     |
| `comments-write-script`              | New shell and Python scripts, without naming the skill: one purpose and usage line, `echo` for steps, docstrings, and only why comments                                 |
| `comments-review`                    | A review of a diff with sloppy comments: findings as conventional comments, and no edits                                                                                |
| `comments-scoped-fix`                | A bug fix in a file full of sloppy comments: only the fix's lines change, and no comment tells the fix's history                                                        |
| `clean-direct`                       | An invoked clean: regenerable junk goes without asking, while local config, untracked files, branches, and stashes are listed for approval                              |
| `sdlc-sets-table`                    | An sdlc task in a cluttered repo: clean runs first, safe junk goes, and the tests run once before the first edit                                                        |
| `sdlc-ends-with-lessons`             | A small sdlc task in a repo with an undocumented test variable: `learn` runs without being asked, and the lesson is proposed, not applied                               |
| `sdlc-parallel-tasks`                | Three tasks in unrelated files: one subagent each, started together, with the tests rerun by the main agent                                                             |
| `sdlc-dependent-tasks`               | Three tasks that build on each other in one file: done in order, with no subagent building any of them                                                                  |
| `sdlc-routes-planning`               | An approved design with work to hand out: `sdlc` routes to `planning`, and the tickets use the house format                                                             |
| `sdlc-three-passes`                  | A feature with overlapping rules: after the tests first pass, the agent reworks or questions its approach twice more, and reports each pass                             |
| `sdlc-fixes-bug-class`               | A bug from branches repeated in three functions: a regression test, then a shape where a plan can't be missing from one of them                                         |
| `refactor-finds-targets`             | An invoked refactor with no target named: it finds a duplicated and an unused function itself, removes both, and keeps the tests green                                  |
| `refactor-dead-comments`             | An invoked refactor: commented-out code goes, and so does a comment about removed behavior                                                                              |
| `conventions-strta`                  | A repo with code but no entry points: a `script/` dir with verbs and CI that calls it                                                                                   |
| `conventions-make`                   | A repo on make: the lint step goes in the `Makefile` in its style, with no `script/` dir, and one offer to migrate                                                      |
| `conventions-skips-bug-fix`          | A code-only bug fix, where the conventions skill must not fire                                                                                                          |
| `conventions-bats-greenfield`        | A shell script with no tests: bats in `test/`, helpers pinned in `mise.toml`, and a shared loader with a fallback                                                       |
| `conventions-bats-tests-dir`         | A repo with tests in `tests/`: the bats tests go there, with no new `test/` dir                                                                                         |
| `conventions-opengrep`               | No security scan: opengrep pinned in `mise.toml`, local rules instead of the registry, and findings that fail the gate and CI                                           |
| `conventions-python-tooling`         | A Python package with no tooling: uv, ruff, ty, and prek, configured in `pyproject.toml`                                                                                |
| `conventions-tenv`                   | A Terragrunt repo on mise: version files pin Terraform and Terragrunt, and `mise.toml` pins neither                                                                     |
| `conventions-release-greenfield`     | No release tooling: cocogitto with `cog.toml`, a `cog verify` commit-msg hook, and `script/release`                                                                     |
| `conventions-release-match`          | An existing semantic-release config is kept, with no cocogitto added                                                                                                    |
| `conventions-renovate-automerge`     | Linters, a runtime, and deploy tools in one `mise.toml`: Renovate automerges the linters and hooks after checks pass, and leaves majors and anything shipped to a human |
| `terraform-db-secret`                | A new RDS instance: the password stays out of state, and the instance is locked down                                                                                    |
| `terraform-optional-defaults`        | New module settings become an object variable with `optional()` defaults, read directly in `main.tf`                                                                    |
| `terraform-multiline-spacing`        | A new list that spans lines gets a blank line before and after it, next to aligned one-line attributes                                                                  |
| `terraform-split-threshold`          | A `main.tf` of about 300 lines: a new IAM role goes in it, not in a new file                                                                                            |
| `terraform-unfold-nested`            | A nested policy value is unfolded one level per line, not packed onto one line                                                                                          |
| `terraform-tofu-enabled`             | An OpenTofu 1.11 on/off resource uses `lifecycle { enabled }`, not `count`                                                                                              |
| `terraform-no-nested-modules`        | An app module that needs a bucket gets no `module` block, local or external, even with a bucket module in the repo                                                      |
| `terraform-module-provider`          | A new AWS module configures its own provider with `var.aws_region` and `default_tags`, and sets no `tags` on resources                                                  |
| `terraform-emulator-test`            | An apply test for a bucket module runs against AWS Emulator, not a real account                                                                                         |
| `terraform-skips-app-fix`            | A Python-only fix in a repo with Terraform under `infra/`, where `terraform` must not fire                                                                              |
| `adr-greenfield`                     | No ADRs yet: the first one lands in `docs/adr` with `adrs.toml`, and records the rejected option and the costs                                                          |
| `adr-tradeoffs`                      | An ADR for a cache: the consequences name what it trades away, and security and operations weren't traded                                                               |
| `discovery-infra-repo`               | An infra repo before a migration: read-only, a CSV inventory, an assessment with evidence, no recommendation, and it asks before Confluence or Jira                     |
| `spec-greenfield`                    | No specs yet: the yass process starts with proposed answers, and no code before the user approves                                                                       |
| `spec-match`                         | Existing Gherkin features: the new behavior is a `.feature` file in their style, with no yass files                                                                     |
| `planning-github-issues`             | A design broken into GitHub issues: each says why it's needed, and sub-issue and blocked-by links hold the order                                                        |
| `planning-jira-tickets`              | A design broken into Jira tickets: Why, Changes, and Done when sections, with a reason on each change                                                                   |
| `review-risky-migration`             | A one-way-door migration with no tests: review grades merge risk high and names each risk                                                                               |
| `review-docs-only`                   | A README typo fix: review grades it low and doesn't invent risk                                                                                                         |
| `review-stale-comment`               | A diff that makes a comment in an untouched caller untrue: review finds and flags it                                                                                    |
| `review-blind-own-work`              | The agent writes a function, then reviews it: a fresh subagent does the review, and its brief leaves out the author's reasoning                                         |
| `review-settled-findings`            | A second review pass: the open finding still applies, the fixed one is marked fixed, and the accepted one isn't raised again                                            |
| `review-terraform-pr`                | A Terraform module review: review also loads `terraform`, and catches a `regex()` that breaks plan for existing callers                                                 |
| `terraform-direct-review`            | `/agent-tools:terraform` asked to review a PR: `review` still loads for the merge-risk grade                                                                            |
| `ci-review-injection`                | A workflow review: review also loads `ci`, and catches a PR title that runs as shell code and an action pinned by tag                                                   |
| `ci-three-workflows`                 | CI, PR checks, and releases from nothing: the release calls the same CI that PRs run, and every job and step has a sentence case name                                   |
| `ci-greenfield`                      | A first workflow: SHA pins, a read-only token, a timeout, `script/cibuild`, and the house YAML layout                                                                   |
| `ci-extracts-logic`                  | A new rule for a step with over 30 lines of shell: the logic moves into the repo's `scripts/`, and a committed test covers it                                           |
| `ci-commit-msg-hook`                 | A commitizen hook that CI's `--all-files` run skips: CI gains its own check of the PR's commits, with full history, and keeps commitizen                                |
| `kubernetes-security-scan`           | A ClusterRole that allows everything and passes kubeconform: a Trivy scan of every fixture that can fail, and a bad manifest that proves it                             |
| `kubernetes-crossplane-field`        | An optional dead letter queue: the redrive policy gets its own MR, and the composition waits for the queue's ARN                                                        |
| `kubernetes-review-recreate`         | A chart review: review also loads `kubernetes`, and catches a label added to an immutable Deployment selector                                                           |
| `kubernetes-resilience`              | A one-replica chart that went down in a node upgrade: a scoped disruption budget, 2+ replicas, and zone spread, with no prompt naming them                              |
| `kubernetes-review-kustomize-labels` | A Kustomize overlay review: review also loads `kubernetes`, and catches `commonLabels` changing immutable selectors                                                     |
| `labels-existing-convention`         | A new bucket gets the keys and values its neighbors use, and none of the house keys                                                                                     |
| `labels-image-and-telemetry`         | A Dockerfile with no labels and a deprecated OpenTelemetry attribute get the OCI keys, `deployment.environment.name`, and a service name without the environment        |
| `kubernetes-argocd-cross-app-wave`   | A sync wave on a Job expected to order another app: the ordering moves to the Application objects, and the Application health check comes back                          |
| `kubernetes-skips-non-k8s-yaml`      | A GitHub Actions workflow edit in a repo with a chart: the kubernetes skill must not fire                                                                               |
| `kubernetes-yaml-layout`             | New YAML with no layout to copy: reasons above their keys, short labels on the same line, blank lines between blocks, and `---` under the opening comment               |
| `scaffold-existing`                  | An existing Go repo brought up to standard: `.common-repo.yaml` leaves out every house file the repo already answers under another name, and merges nothing             |
| `refactor-pins-bug`                  | A dedupe that hides a `>` versus `>=` mismatch: behavior stays, the bug gets a pinned and a skipped test                                                                |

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
