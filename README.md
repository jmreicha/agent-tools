# `agent-tools`

A curated collection of my various tools and configurations for AI coding agents.

## Plugin usage

This repo is a [Claude Code plugin](https://code.claude.com/docs/en/plugins).

### Test locally

```bash
claude --plugin-dir ./
```

### Install

```bash
claude plugin marketplace add jmreicha/agent-tools
claude plugin install agent-tools@agent-tools
```

## Skills

Skills live in `skills/<skill-name>/SKILL.md` and are invoked as `/agent-tools:<skill-name>`. [Skill scores](skills/README.md) shows how much each one helps, measured with and without it.

<!-- skills-table-start -->

| Skill       | Invocation                 | Description                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      |
| ----------- | -------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| adr         | `/agent-tools:adr`         | Record architecture decisions as ADRs. Matches the repo's existing ADR folder, format, and numbering first, and otherwise sets up the adrs CLI with MADR (context, considered options, decision outcome, consequences) in docs/adr. Use when making or recording a decision that is hard to reverse or that others may later ask "why" about, when superseding or changing the status of an ADR, or when the user mentions an ADR, a decision record, or adrs.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                   |
| ci          | `/agent-tools:ci`          | House standard for CI pipelines, mainly GitHub Actions, built around the ways workflows go wrong, such as a PR title that runs as shell code, a skipped job that passes a required check, a mutable action tag, and a cancelled deploy. Pins every action to a commit SHA and checks every workflow with arbitre. Matches the repo's existing pipeline first. Use whenever writing, changing, reviewing, or debugging anything under .github/workflows, a composite action (action.yml), a reusable workflow, a GitLab pipeline, or arbitre, actionlint, or zizmor config, or when setting up CI, required checks, caching, a matrix, workflow permissions, OIDC, or a release or deploy job.                                                                                                                                                                                                                                                                                                                                                                    |
| clean       | `/agent-tools:clean`       | Mise en place for a repo. Clears junk from the working tree, git state, agent leftovers, and machine caches, then sets the table (synced branch, tools installed, tests green) so work starts clean. Use at the start of a coding task, before shipping, when the repo or disk is cluttered or slow, or when invoked as /clean.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  |
| comments    | `/agent-tools:comments`    | House rules for comments in code and scripts, and a sweep that cleans slop comments out of a repo or path. Use whenever writing or editing a script, function, or module, when reviewing comments, when asked to clean up, strip, or fix comments, or when invoked as /comments.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                 |
| conventions | `/agent-tools:conventions` | Where code lives and how the repo runs it. Matches the repo's existing dirs and entry points first. It adds no Makefile, Taskfile, or other build system, and otherwise sets up the house defaults: language-idiomatic code paths, a canonical script/ dir of thin shell scripts with one verb per task (bootstrap, setup, test, server, cibuild), a docs/ tree with one home per document, tool versions pinned in mise.toml, a pre-commit gate, CI pipelines that call script/cibuild, and Conventional Commits with semver releases cut by cocogitto. Use when deciding where a new file, module, or script goes, adding build, run, test, or lint entry points, setting up a new repo, adopting mise, tenv, pre-commit, or Renovate, setting up Python tooling (uv, ruff, ty, pyproject.toml), testing shell scripts (bats), adding a security scan (opengrep), adding or editing CI pipelines, writing commit messages, or setting up versioning, changelogs, or releases, or when the user asks "where does this go" or mentions scripts to rule them all. |
| diagram     | `/agent-tools:diagram`     | Use whenever the answer includes any diagram, including a short Mermaid flowchart or sequence diagram for a README or chat reply. Covers drawing, sketching, or visualizing architecture, infrastructure, network and traffic paths, request flows, pipelines, and systems as draw.io (.drawio), Excalidraw, or Mermaid, exporting a diagram to PNG, SVG, or PDF, and spotting when an existing doc would read better with a diagram.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            |
| discovery   | `/agent-tools:discovery`   | Read-only inventory, done once, and assessment of existing infrastructure at the start of an effort, such as a migration, takeover, or audit of AWS accounts, Kubernetes clusters, Docker images, Argo CD apps, Terraform, and CI. Produces a plain-language Confluence page and CSV inventories attached to the Jira epic. States what exists and how healthy it is, with evidence, and makes no recommendation. Use when asked to take stock of, inventory, assess, or "find out what we have" in a brownfield platform before planning work on it, or when invoked as /discovery.                                                                                                                                                                                                                                                                                                                                                                                                                                                                             |
| docs        | `/agent-tools:docs`        | Use whenever you write, edit, tighten, rewrite, or review prose that people read, such as READMEs, docs pages and sites, tutorials, how-tos, reference, troubleshooting, runbooks, ADRs, RFCs, design docs, changelogs, PR descriptions, commit messages, issue bodies, incident notes, and status updates. Covers Diátaxis page types, Google developer style, STE and Global English rules, and lint checks for Markdown and prose.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            |
| kubernetes  | `/agent-tools:kubernetes`  | House standard for Kubernetes manifests, Helm charts, Kustomize, Argo CD apps, and Crossplane, built around the ways cluster changes go wrong, such as removed APIs, objects the apiserver rejects, silent delete-and-recreate, and commands run against the wrong cluster. Matches the repo's existing tools and test tiers first. Use whenever writing, changing, reviewing, or testing Kubernetes YAML, Helm charts or values files and their layout, Kustomize overlays, Argo CD apps, sync waves, and hooks, CRDs, admission policies (conftest, OPA, Kyverno), or Crossplane compositions, XRDs, XRs, and the Python, KCL, or Go functions that compose managed resources, upgrading Kubernetes or a chart, or setting up cluster checks such as helm-unittest, kubeconform, trivy, kubescape, pluto, kwok, or kind e2e.                                                                                                                                                                                                                                   |
| labels      | `/agent-tools:labels`      | Which tags, labels, annotations, and telemetry attributes to set, and what to name them. Uses the keys, case, and values the repo or organization already has, and falls back to the house keys (tier, category, env, service, owner, cost-center, provisioner, repo) only in greenfield work. Covers AWS tags, GCP labels, Kubernetes labels, Docker and OCI image labels, OpenTelemetry semantic conventions, and Prometheus and log labels. Use when tagging or labeling infrastructure, choosing tag keys or a tagging policy, setting up cost allocation, adding LABEL to a Dockerfile, naming OpenTelemetry resource or span attributes, or adding a metric or log label. Load it alongside the terraform or kubernetes skill, which own how to apply them.                                                                                                                                                                                                                                                                                                |
| learn       | `/agent-tools:learn`       | Turn mistakes and corrections into lasting changes. Reflect mines the session transcript for lessons and routes each one to a skill, a `CLAUDE.md` rule, or memory. Correct finds mistakes agents repeat in a repo and makes them impossible with architecture, types, lints, or tests. Use for /learn, "reflect", "what did we learn", "make sure this never happens again", or when the user corrects the same mistake twice.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  |
| optimize    | `/agent-tools:optimize`    | Use when code, scripts, CI pipelines, git hooks, or infrastructure are too slow, or use too much CPU, memory, or I/O, and need a performance fix. Load it before you edit code to make it faster, even when the fix looks obvious or touches one function. Sets a measurable target, finds the bottleneck with telemetry and profiles, changes one thing, and proves the gain with repeated benchmarks and load tests. Loads a language reference with profilers, benchmark tools, and fixes by symptom. Triggers on "/optimize", "make this faster", "performance", "slow", "latency", "allocations", "memory use", "benchmark", or "profile".                                                                                                                                                                                                                                                                                                                                                                                                                  |
| planning    | `/agent-tools:planning`    | Turn a plan into tracked work in Jira or GitHub Issues, and keep it current. Breaks a design, ADR, or spec into an epic or parent with child tickets, where every ticket says why it's needed, uses one repeatable structure, and records order as tracker links. Use when breaking work into tickets, issues, or subtasks, drafting or rewriting a ticket, planning an epic or sprint, triaging bugs, updating issue status, or reporting on progress.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          |
| pr          | `/agent-tools:pr`          | Iterate on a PR until CI passes. Use when you need to fix CI failures, resolve review feedback, or continuously push fixes until all checks are green. Automates the feedback-fix-push-wait cycle.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                               |
| refactor    | `/agent-tools:refactor`    | Change the structure of code without changing its behavior. Pins current behavior with tests first, deletes before it adds, moves in small steps that keep the tests green, and reports any bug it finds instead of fixing it. Use when asked to refactor, clean up, restructure, simplify, deduplicate, extract, split, rename, or reorganize code, or to remove duplication, dead code, or structural drift, such as tests named for a deleted script.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                         |
| research    | `/agent-tools:research`    | Gather context before building, from current library docs and source (context7), real code on GitHub, and the web, then recommend one approach. Use when about to implement a feature, adopt or upgrade a library, choose between approaches or technologies, or see how other projects solved a similar problem. Also use before you patch, override, fork, or work around a bug or limit in software someone else maintains, even when the task arrives as a ready plan or handoff, to see where upstream stands first.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        |
| review      | `/agent-tools:review`      | Review a change before merge. Finds bugs and security issues that a run can prove, then grades merge risk (low, medium, or high) on alignment, impact, verification, rollback cost, and error detection. Use when reviewing a PR, a branch, or a diff, when asked whether a change is safe or ready to merge or ship, or before opening or merging a PR.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                         |
| scaffold    | `/agent-tools:scaffold`    | Sets up the standard files a repo should have for its type (Go, Python, Terraform, Kubernetes and Helm, or none of these), such as script/bootstrap and script/setup, mise.toml, the pre-commit gate, linter configs, Renovate, CI, cocogitto releases, ADRs, .editorconfig, and AGENTS.md, and audits an existing repo for the ones it lacks. Copies real files with common-repo and never overwrites what the repo already has. Use when creating or bootstrapping a repo or a Terraform module, when asked to scaffold, standardize, or bring a repo up to house standards, when asked which standard files or tools a repo is missing, when setting up or changing .common-repo.yaml, or when invoked as /scaffold.                                                                                                                                                                                                                                                                                                                                          |
| sdlc        | `/agent-tools:sdlc`        | Entry point for software work. Sets a measurable goal with done checks, finds the lifecycle stage (design, spec, test, implement, security review, observe, refactor, docs, ship, learn), and routes to the matching agent-tools skill and any domain skill, such as Terraform. Splits a prompt that holds several tasks and runs the independent ones in parallel subagents. Use when starting any coding, infrastructure, or docs task, when one prompt asks for several things, when asked "where do I start", "set a goal", or "what does done look like", or when invoked as /sdlc.                                                                                                                                                                                                                                                                                                                                                                                                                                                                         |
| spec        | `/agent-tools:spec`        | Write, change, and implement behavior specs that drive tests and code. Matches the repo's existing spec format first (yass, Spec Kit, OpenSpec, Kiro, Gherkin, or a PRD folder), and otherwise uses yass. Use when starting a new feature or project that needs its behavior pinned down, when writing or changing a spec, acceptance criteria, or requirements, when implementing against an existing spec, or when the user mentions a spec, yass, or a .yass.yaml file.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                       |
| terraform   | `/agent-tools:terraform`   | House standard for Terraform, OpenTofu, and Terragrunt, built around the ways IaC changes go wrong in production, such as recreated resources, secrets in state, oversize blast radius, and unreviewed applies. Matches the repo's existing layout, tool, and module style first. Use whenever writing, changing, reviewing, refactoring, testing, or debugging .tf, .tftest.hcl, Terragrunt files (terragrunt.hcl, root.hcl), creating modules, moving resources between addresses or state, upgrading providers, or setting up IaC checks and pipelines. Load it before you edit or test any .tf file, even when the request names only the resource, such as a NAT gateway or a bucket, and never says Terraform. That includes small edits, such as adding a local, a list entry, or a map key in main.tf.                                                                                                                                                                                                                                                   |
| testing     | `/agent-tools:testing`     | Test first development that picks TDD or BDD for each change and runs a fast red, green, refactor loop. Use when adding a feature, fixing a bug or regression, changing behavior, refactoring, adding tests to untested code, or when the user mentions TDD, BDD, a failing test, a regression test, or Given-When-Then.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                         |

<!-- skills-table-end -->

<!-- skills-details-start -->

### `adr`

**Invocation:** `/agent-tools:adr`

Record one decision and why we made it, so the next person doesn't relitigate it.

Write an ADR for a decision that's hard to reverse, crosses more than one component or team, or that someone may ask "why" about later. Don't write one for a routine choice. For how we plan to build something, write a design doc with `agent-tools:docs` instead.

---

### `ci`

**Invocation:** `/agent-tools:ci`

Write pipelines that fail when they should, and that an outsider can't steer. A workflow runs code from other people, with your token, on every pull request. The costly bugs don't show in a green run: a check that never ran, or a permission nobody needed.

---

### `clean`

**Invocation:** `/agent-tools:clean`

_Mise en place_: everything in its place before the work starts. Junk that collects between the mechanical checks slows every later step: stale build output, forgotten scratch files, merged branches, caches nobody prunes.

---

### `comments`

**Invocation:** `/agent-tools:comments`

A comment is the last resort. Reach first for a clearer name, a smaller function, a test, or output the person running the code sees. What's left earns a comment only when it says **why**: a constraint, a workaround, a rejected alternative, or a choice a reader would question.

---

### `conventions`

**Invocation:** `/agent-tools:conventions`

Where code lives and how the repo runs it: the canonical dirs, the `script/` shell scripts that run everything, the `docs/` tree, tool versions, the local gate, dependency updates, and the CI pipelines that call the scripts.

Placement that follows convention is not a design decision. When something already has a home, put it there and move on. Stress-test a genuinely new shape with the `grilling` skill when it's installed, and record a decision that is hard to reverse with `agent-tools:adr`.

This skill owns placement, not content. Prose rules belong to `agent-tools:docs`, behavior contracts to `agent-tools:spec`, and test method to `agent-tools:testing`.

---

### `diagram`

**Invocation:** `/agent-tools:diagram`

Plain black and white boxes, right-angle arrows, real vendor icons, and terse free floating text.
The look stays close to draw.io defaults. Color is for vendor icons and the occasional emphasis.

---

### `discovery`

**Invocation:** `/agent-tools:discovery`

Take stock of a platform before anyone plans changes to it. The output is the shared picture of what exists and how healthy it is. Decisions come later, from design, an ADR, and `agent-tools:planning`, so discovery makes no recommendation.

Run it once, at the start of an effort. It isn't a stage of the `agent-tools:sdlc` loop.

---

### `docs`

**Invocation:** `/agent-tools:docs`

<!-- Forked from cursor/plugins pstack/skills/technical-writing (MIT, (c) 2026 Lauren Tan). -->

Write so a tired engineer understands on the first read.

- Cut every word that does no work.
- Use the short, everyday word: "use", not "utilize".
- When a rule makes a sentence worse, fix the sentence another way or leave it alone.
- Write the real symbol, file, flag, or command name, not a synonym or a description of it.
- Don't invent jargon. Use the words a developer would say out loud. Say what a named pattern means the first time.

Read [references/voice.md](skills/docs/references/voice.md) first, and write in that voice from the first draft. It's the author's own voice, and it overrides the rules below where they conflict. The rules and linters come after.

---

### `kubernetes`

**Invocation:** `/agent-tools:kubernetes`

Write cluster changes whose render a reviewer can trust. A reviewer reads templates and values. The cluster gets the render. The costly bugs live in that gap: a render that looks fine in the diff and that the apiserver rejects, or that deletes and recreates something. Every rule here closes part of the gap.

---

### `labels`

**Invocation:** `/agent-tools:labels`

Label a thing so a stranger can answer four questions from the resource alone: what is it, who owns it, what does it cost, and which file do I edit to change it? "Label" here covers tags, labels, annotations, and attributes.

---

### `learn`

**Invocation:** `/agent-tools:learn`

Change something durable so the next agent doesn't repeat the mistake. A lesson that only lives in chat is lost at the end of the session.

Run **reflect** by default. Run **correct** when the user asks for it, or when reflect finds a mistake that has happened at least twice.

---

### `optimize`

**Invocation:** `/agent-tools:optimize`

<!-- Workflow adapted from JetBrains, "Go Performance Optimization: A Complete Developer Guide" (2026): https://blog.jetbrains.com/go/2026/12/15/go-performance-optimization/ -->

Improve performance with evidence, not guesses. Readable code wins unless a measurement shows a real problem.

---

### `planning`

**Invocation:** `/agent-tools:planning`

Turn a plan into tickets someone can pick up cold. A ticket that only says what to do can't be prioritized, deferred, or dropped safely, so every ticket says why.

---

### `pr`

**Invocation:** `/agent-tools:pr`

Keep fixing and pushing the current branch until every CI check passes and the review feedback is resolved.

This skill needs the GitHub CLI (`gh`), signed in.

---

### `refactor`

**Invocation:** `/agent-tools:refactor`

<!-- Adapted from cursor/plugins pstack refactoring playbook (MIT) and marekkirejczyk/skills refactor-tests (MIT). -->

The structure changes. The behavior doesn't. Every caller sees the same results, errors, writes, and calls as before.

A refactor that adds a feature or fixes a bug is two changes. Do the refactor first, against today's behavior, and ship the feature or fix after it with `agent-tools:testing`.

---

### `research`

**Invocation:** `/agent-tools:research`

Find out how the library and other projects actually work before you build, so the plan rests on facts instead of memory.

---

### `review`

**Invocation:** `/agent-tools:review`

<!-- Merge risk grading adapted from warpdotdev/common-skills merge-risk (MIT), which credits mattpocock/skills pr. -->

Tell the author what could break and how risky the merge is, with evidence. Report what you find. Don't fix it unless the user asks.

---

### `scaffold`

**Invocation:** `/agent-tools:scaffold`

Give a repo the house files by copying them, not by writing them again. The files live in [files/](skills/scaffold/files/), and `common-repo` copies them. `agent-tools:conventions` owns the reasons behind each one.

---

### `sdlc`

**Invocation:** `/agent-tools:sdlc`

Set the goal, find the stage, and hand off to the skill that owns it. Every skill below also works on its own.

---

### `spec`

**Invocation:** `/agent-tools:spec`

A spec says what the system must do, as checks that code and tests can be held to. It's the contract: the user approves it before anyone builds, and when the code comes out wrong, the fix usually starts with a line in the spec.

A spec isn't a decision record or a build plan. Record a decision with `agent-tools:adr`. Explain how we plan to build something in a design doc with `agent-tools:docs`.

---

### `terraform`

**Invocation:** `/agent-tools:terraform`

Write infrastructure code whose plan a reviewer can trust. The costly Terraform bugs are changes that look small in the diff and destroy, expose, or drift something in the plan. Every rule here guards against one of them.

The rules cover Terraform and OpenTofu alike. Where they differ, use the repo's binary: `terraform` or `tofu`.

---

### `testing`

**Invocation:** `/agent-tools:testing`

Pick test driven development (TDD) or behavior driven development (BDD) for each change, and switch between them as the work moves.

Use TDD to design and verify internal behavior with fast feedback. Use BDD to define what users see: workflows and acceptance criteria. Choose by scope, not preference. Most features end up using both: BDD for the outside, TDD for the parts.

<!-- skills-details-end -->

To add a skill:

```bash
mkdir -p skills/my-skill
# create skills/my-skill/SKILL.md with YAML frontmatter + instructions
```

Run `/reload-plugins` inside Claude Code to pick up new skills.

## `arbiter`

A mod that turns the "always/never" lines in `CLAUDE.md` into rules Claude Code enforces at every
tool call: deny with a hint, ask first, or warn. Rules are YAML with inline tests, layered across
plugin, user, and project folders.

- [Guide](hooks/arbiter/README.md): what it is, why you'd use it, quick start, and recipes.
- [Examples](hooks/arbiter/examples/rules.yaml): commented, tested rules to copy from.
- [Rule reference](docs/arbiter/reference.md): every field, matcher, and command.

Requires Claude Code ≥ 2.1.287. Run `/arbiter init` in a session to get started.

## LSP servers

`.lsp.json` connects language servers for the languages Anthropic's official LSP plugins don't
cover. Claude gets diagnostics after each edit and an `LSP` tool for definitions and references.

| Server                        | Files             | Install with mise                                         |
| ----------------------------- | ----------------- | --------------------------------------------------------- |
| `bash-language-server`        | `.sh`, `.bash`    | `mise use -g npm:bash-language-server`, plus `shellcheck` |
| `yaml-language-server`        | `.yaml`, `.yml`   | `mise use -g npm:yaml-language-server`                    |
| `terraform-ls`                | `.tf`, `.tfvars`  | `mise use -g aqua:hashicorp/terraform-ls`                 |
| `docker-langserver`           | `.dockerfile`     | `mise use -g npm:dockerfile-language-server-nodejs`       |
| `vale-ls`                     | `.md`             | `mise use -g github:vale-cli/vale-ls`, plus `vale`        |
| `terragrunt-ls`               | `.hcl`            | `mise use -g github:gruntwork-io/terragrunt-ls`           |
| `vscode-json-language-server` | `.json`, `.jsonc` | `mise use -g npm:vscode-langservers-extracted`            |
| `taplo`                       | `.toml`           | `mise use -g aqua:tamasfe/taplo`                          |
| `regal`                       | `.rego`           | `mise use -g aqua:open-policy-agent/regal`                |

The plugin doesn't include the servers. Install them with mise, which puts each binary on the
`PATH` of the shell you start `claude` from. A missing one shows up in the `/plugin` **Errors**
tab, and the other servers still work. Install the servers for Anthropic's official plugins the
same way, such as `mise use -g npm:pyright` or `mise use -g go:golang.org/x/tools/gopls`.

- `.zsh` isn't mapped, because shellcheck doesn't support zsh and reports false errors.
- YAML uses SchemaStore schemas (GitHub Actions, compose and so on). Kubernetes schemas apply to
  files under `k8s/`, `manifests/` or `kubernetes/` directories. Edit `settings` in `.lsp.json`
  to change that.
- Claude Code matches files by extension only, so a plain `Dockerfile` (no extension) isn't
  covered. Only names like `app.dockerfile` are.
- `terraform-ls` doesn't understand `terragrunt.hcl`, so `terragrunt-ls` covers it. It runs on every
  `.hcl` file, because Claude Code can't match file names, so other HCL files, such as Packer or
  Nomad configs, may get Terragrunt diagnostics. It's at version 0.0.x, and runs with its `exec`
  and command features off.
- JSON checks files against the schema in their `$schema` key, plus SchemaStore schemas for
  `package.json`, `tsconfig*.json`, `renovate.json`, and Claude Code settings files. Add more under
  `settings.json.schemas` in `.lsp.json`.
- `taplo` uses a schema when the TOML file names one, and `regal` lints Rego with the repo's
  `.regal/config.yaml` when it has one.
- `vale-ls` lints Markdown with the repo's `.vale.ini`, or your global one when the repo has none.
  It uses the `vale` on your `PATH` and doesn't run `vale sync`, so run `vale sync` once per repo
  to download its styles.
