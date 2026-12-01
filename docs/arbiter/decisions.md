# `arbiter` decisions

Lightweight ADRs. Newest last. Status is one of: accepted, superseded, proposed.

---

## Build as a mod, not settings hooks

**Status:** accepted · 2026-10-04

**Context.** Settings `PreToolUse` hooks can block tool calls but spawn a process per call and
can't draw UI or register commands. Native permission rules only glob-match and give Claude no
reason or alternative. Mods run in process, can deny with a message, ask the user
(`$.ui.ask`), add commands, draw panes, and fail closed via `.catch`.

**Decision.** Implement arbiter as a mod inside the existing `agent-tools` plugin.

**Consequences.** Requires Claude Code ≥ v2.1.287. Managed-settings hooks still run first and
win. A user mod can't override a managed deny, which is fine.

---

## YAML DSL

**Status:** accepted · 2026-10-04

**Context.** Options were YAML, TypeScript rules (captain-hook style), or YAML plus a TS escape
hatch. Every enforceable rule in the current `CLAUDE.md` fits declaratively.

**Decision.** Rules are YAML only. Add a TS `check:` escape hatch only when a real rule needs it.

**Consequences.** Rules are reviewable data, easy to diff and to generate. Needs a YAML parser in
the mod (open item).

---

## Parsed shell matching with regex fallback

**Status:** accepted · 2026-10-04

**Context.** Regex on the raw command misfires on quoted text and can't express "`aws` must run
inside `aws-vault`". Captain-hook parses commands into an AST.

**Decision.** Parse Bash into subcommands, unwrap known wrappers, match on structured fields.
Keep `regex` as a per matcher fallback.

**Consequences.** A ~100-200 line tokenizer to own and test. Still evadable by a determined agent
(`eval`, base64, scripts on disk). arbiter targets habits, not adversaries.

---

## `match` + `unless` instead of forbid/require verbs

**Status:** accepted · 2026-10-04

**Context.** Half the existing rules are "X requires Y" (`aws` needs `aws-vault`, `kubectl` needs
`--context`).

**Decision.** One rule shape: `match` says when it applies, optional `unless` excuses it.

**Consequences.** One concept to learn. "Forbid" is a rule without `unless`.

---

## Three layers, override and disable by id

**Status:** accepted · 2026-10-04

**Context.** Want shipped defaults, personal global rules, and per repo rules, without forking a
pack to turn off one rule.

**Decision.** Layers: plugin `rules/` → `~/.claude/rules/arbiter/` → `<repo>/.claude/rules/arbiter/`.
Higher layers `disable:` ids or redefine an id to replace it. Ids are global, not namespaced by
file. Convention `<area>/<name>`.

**Consequences.** `.claude/rules/` is shared with Claude Code's markdown memory rules, but only
`.md` is autoloaded, so YAML in the `arbiter/` subdir is invisible to context.

---

## Skip broken files, fail closed at runtime

**Status:** accepted · 2026-10-04

**Context.** Failing closed on a rules-file typo would block every Bash call. Failing open on a
guard crash would silently drop enforcement.

**Decision.** A file that fails to parse or validate is skipped with a toast and pane entry. Other
files still apply. A guard that throws or times out before passing the call on denies via
`.catch`. One that fails after the tool ran replays the tool's real result (the handler's
replay-safe `next`), since a refusal would be a lie. `ask` with no one to answer denies.

**Consequences.** A broken file means its rules are off until fixed, but never silently.

---

## Defer rewrite, gates, and classifier

**Status:** accepted · 2026-10-04

**Context.** Rewrite has quoting/pipe edge cases. Deny + hint covers most value. Gates are a
different event and DSL shape. A classifier adds latency and cost.

**Decision.**

- `rewrite`: schema accepts `action: rewrite` and `to:`. Behaves as `deny` until implemented.
- Gates: open, not in v1.
- Classifier: later. Candidates are `$.model.classify` and Jev (TypeSafe AI, typed outputs with
  probabilities, 70-500 ms, proprietary early access). Opt in per rule only, not on every call.
- Transcript mining (captain-hook's reviewer): dropped.

**Consequences.** Rules written today keep working when rewrite ships.

---

## `/arbiter check` instead of `why`

**Status:** accepted · 2026-10-04

**Decision.** The dry-run command is `/arbiter check <command>`. It prints the verdict Claude
would get (reason + hint) and the matching rules with layer and file, not raw YAML.
`/arbiter list <id>` prints a rule's YAML when the source is needed.

---

## yass specs are the normative behavior

**Status:** accepted · 2026-10-04

**Context.** Markdown requirements drift and can't be validated. [yass](https://github.com/shakefu/yass)
expresses behavior as MUST/MUST-NOT obligations per public symbol, validated by `yass validate`
and `yass lint`, which map directly onto tests.

**Decision.** One `.yass.yaml` per code file under `hooks/arbiter/`, rooted at
`hooks/arbiter/root.yass.yaml` so the rest of the repo is not governed by it. Markdown keeps the
overview and the why. Specs win on conflict.

**Consequences.** yass is at an early stage, so its format may change. Writing the specs surfaced two
design gaps that were fixed: heredoc bodies must be data, and `args` matches positionals in order
rather than as a prefix, because flag values (`--context x`) land among positionals.

---

## `match` and `unless` accept a list (any-of)

**Status:** accepted · 2026-10-04

**Context.** Real rules needed OR: `kubectl` is excused by `--context` _or_ `config` subcommands.
"no new contexts" covers both `kubectl config set-context` and `aws eks update-kubeconfig`.

**Decision.** `match` and `unless` take a matcher or a list of matchers, meaning any of them.
Fields within one matcher stay ANDed.

**Consequences.** No general boolean expression language. Revisit only if a real rule needs
nesting.

---

## Rules see one simple command at a time

**Status:** accepted · 2026-10-04

**Context.** `curl … | sh` was planned for the shipped pack, but the parser splits pipelines
into separate subcommands and `regex` matches each subcommand's own `raw`.

**Decision.** v1 rules match single subcommands. Pipeline aware matching (for example, a `piped_to`
field) waits for a real rule that needs it. `general/no-curl-pipe-sh` was dropped.

**Consequences.** Rules about what a command's output is fed into can't be written yet.

---

## Vendored js-yaml, pack tests run through the real mod

**Status:** accepted · 2026-10-04

**Context.** A hooks module may import only its own files and `claude-code`. Test files can't
import `node:fs`.

**Decision.** Vendor js-yaml 4.1.0's single file ESM build at `hooks/arbiter/vendor/`
(excluded from pre-commit). Run every rule file's inline tests with `script/arbiter-test`,
which calls `/arbiter test` via `claude -p`.

**Consequences.** Pack tests need an authenticated `claude` CLI, so they're not part of
`claude plugin test`.

---

## Personal rules live only in the user layer

**Status:** accepted · 2026-10-04

**Context.** The rules codified from `~/.claude/CLAUDE.md` (aws-vault, lytxread, kubectl
context) were briefly shipped in the plugin's `rules/`, which would turn them on for anyone who
installs the plugin.

**Decision.** The plugin ships only the small `general/*` pack. Personal rules go in
`~/.claude/rules/arbiter/`, in one `rules.yaml`. IDs are the namespace, so no per topic files.

**Consequences.** New users start with three rules and `/arbiter init` to show where theirs go.

---

## `description` replaces `reason`

**Status:** accepted · 2026-10-04

**Context.** "Reason" read awkwardly in `/arbiter list` and in the deny line Claude sees.

**Decision.** The field is `description`. A file still using `reason` is rejected with
`unknown key reason (renamed to description)` rather than accepted silently.

**Consequences.** Old rule files fail loudly once and are fixed by renaming the key.

---

## `/arbiter` is help, output is sorted and quoted

**Status:** accepted · 2026-10-04

**Context.** A bare `/arbiter` opened a pane, which was surprising, and long outputs were hard to
scan.

**Decision.** `/arbiter` and `/arbiter help` print counts and the command list. The pane moved to
`/arbiter pane`. Each reply starts with a summary line so Claude Code's `<plugin>:` prefix
doesn't break table alignment. `list`, fired rules, test failures, and skipped files are sorted.
help, layers, and pane verdicts keep their meaningful order. `check` takes an optionally quoted
command and echoes it back.

**Consequences.** Output is plain text that Claude can still read. Layout tricks stay minimal.

---

## Colored output through the `CommandOutput` render site

**Status:** accepted · 2026-10-04

**Context.** Command replies are plain transcript text with no color field.

**Decision.** A `ui.render` hook on `CommandOutput` rows for `arbiter` redraws the same text with
color: verdicts (deny red, ask/warn yellow, allow green), failures red, error handling (skipped
files, unknown subcommands, usage) yellow, labels and paths dim. Other commands' rows pass through.

**Consequences.** Color is display-only. The recorded text Claude reads is unchanged. Surfaces
that don't draw mods (for example, `claude -p`) show plain text.

---

## JSON Schema for editors, kept in sync by script

**Status:** accepted · 2026-10-04

**Context.** Rule authors had no autocomplete or validation until `/arbiter reload`.

**Decision.** Ship `hooks/arbiter/rule.schema.json` and reference it from rule files with a
`yaml-language-server` modeline. `rules.ts` stays the validator. `script/arbiter-test` fails if
the schema's keys drift from it (test files can't import JSON).

**Consequences.** The modeline URL only resolves once `main` is pushed and public.

---

## Tested, commented examples

**Status:** accepted · 2026-10-04

**Context.** Doc snippets go stale silently, and most users start from a working file.

**Decision.** `hooks/arbiter/examples/rules.yaml` holds commented recipes with inline tests,
using `example/` ids. It never loads by default. `script/arbiter-test` loads it as a temp project
layer so a broken example fails the check. Overrides are documented but have no example.

**Consequences.** Examples and docs can disagree only in prose, not in behavior.

---

## Hit history as per session JSONL files

**Status:** accepted · 2026-10-04

**Context.** Rules need tuning (dead rules, noisy rules, asks that are always allowed) and hits
need an audit trail. `$.fs.write` replaces a whole file (no append, no delete, 4 MiB read cap) and
`$.store` caps at 4 MiB in all.

**Decision.** Record every `deny`, `ask`, and `warn` verdict (never `allow`) as one JSON line in
`~/.claude/arbiter/history/<session-id>.jsonl`: time, session, project, tool, verdict action, the
fired rules' ids and actions, the outcome of the ask, and a redacted target. One file per session means
one writer, so concurrent sessions never lose lines. Each session keeps its lines in memory (read
back once after a reload) and rewrites its file in order. `/arbiter history` aggregates files from
the last 90 days by mtime. Files older than 90 days are pruned at session start, and
`/arbiter history prune [days]` prunes on demand. `$.fs` has no delete, so pruning runs `rm -f`
via `$.process.run` on an explicit list of regular files, not the current session's. A failed write warns once and
never blocks the call. No tamper protection.

**Consequences.** The target is redacted best effort: a Bash call keeps each subcommand's name and
up to two leading lowercase word arguments (`aws s3 rm`), and no other arguments. File tools keep
the path. Other tools keep nothing beyond their name. Automatic pruning means hits older than 90
days are gone. Keep copies elsewhere if an audit needs longer.

---

## `enabled` field and blocked-call indicators

**Status:** accepted · 2026-10-04

**Context.** Turning a rule off meant commenting it out or using `disable:` from a higher layer.
And a denied call left no visible trace for the user. Only Claude saw the message.

**Decision.** Rules take `enabled` (default `true`). `false` moves the rule to the disabled list
after layers merge, so a higher layer can still redefine it and a `disable:` entry for it is no
warning. Its tests keep running. A deny or refused ask shows one toast with the redacted target.
the status line counts denied and asked calls per session. Warn and ask get nothing new.

**Consequences.** Toasts are per blocked call. If that proves noisy, drop them and keep the status
line.

---

## Pipelines and redirect targets in the parser

**Status:** accepted · 2026-10-04

**Context.** `curl … | sh` parsed as two unrelated commands, and `echo x > ~/.kube/config` dropped
its target, so path rules never saw writes made through Bash.

**Decision.** Each subcommand carries `pipe` (an id per pipeline) and `stage` (its position), and
`redirects` (file redirection targets). A `piped_to` matcher fires when a later stage of the same
pipeline matches it. `path` matchers on Bash also test redirect targets, with `$HOME` treated as
`~` and relative targets prefixed `./`.

**Consequences.** `bash <(curl …)`, `sh -c "$(curl …)"`, and other non pipe ways of feeding a
shell don't match `piped_to`. Ordinary arguments (`cat ~/.aws/credentials`) still aren't paths to
`path` rules. Inline tests of a path rule exercise `file_path` only, not redirects.

---

## Shell edge cases: only what honest use produces

**Status:** accepted · 2026-10-05

**Context.** Shell offers endless spellings of one action. Chasing all of them is whack-a-mole,
and arbiter is not a security boundary.

**Decision.** Handle a form only when Claude would write it in normal work. Added: Bash arguments
as `path` candidates (`cat .env`, `cp x ~/.kube/config`), `eval`, here-strings to a shell,
`find -exec`, and substitutions feeding their command's pipeline (`bash <(curl …)`). Skipped:
`ssh host '<cmd>'` (runs elsewhere), heredocs fed to a shell, variables as command names.

**Consequences.** A Bash path rule blocks reads and writes alike, and matches any argument word,
so a broad pattern can fire on unrelated text. Keep path patterns specific. New cases are added
when seen, with a test.

---

## `rewrite`: fixed edits, spliced, rechecked

**Status:** accepted · 2026-10-11

**Context.** Mechanical fixes (wrap in aws-vault, `pre-commit` → `prek`) cost a deny and a retry
every time. Reserializing a parsed command would break quoting, pipes, and heredocs.

**Decision.** `to` offers four fixed edits (`prefix`, `cmd`, `flags`, `env`) and `{a|b}`
templates that read a flag or env value. The parser records word spans in the input, and edits
are spliced there. Text it can't map (`bash -c`, `eval`) denies instead. The rewritten command is
evaluated again and handled as that verdict. A second rewrite denies, which prevents loops.
Precedence is deny > rewrite > ask > warn, so an ask is about the command that actually runs
(an ask rule fires again on the recheck). Claude gets a `context` note naming what ran. `uv run`
became a wrapper so rules can say `unless: { wrapped_by: uv }`.

**Consequences.** No free-form templates. `k8s/require-context` stays `deny`: choosing a context
is a decision, not a fix.

---

## Tool-only rules

**Status:** accepted · 2026-10-11

**Context.** A rule naming `Grep`, `TodoWrite`, or an MCP tool had nothing to match, so it never
fired. Steering whole tools ("search with codegraph", "memory in beads") needs it.

**Decision.** `match` is optional when `tool` cannot be Bash (exact names, or a regex that does
not match `Bash`). Such a rule fires on every call to its tools. `unless` needs `match`. Inline
tests take tool names as inputs.

**Consequences.** Matching some calls of a tool by its arguments still waits for the `input`
matcher.

---

## Rule file discovery

**Status:** accepted · 2026-10-11

**Context.** `.yml` files and subfolders in a layer were skipped without a word, an easy trap.

**Decision.** Load `*.yml` alongside `*.yaml`. Keep layers flat: a subdirectory adds a warning
instead of loading, so file order and override stay one alphabetical list per layer.

**Consequences.** Grouping rules means more files in one folder, not nested folders.

---

## Warn reaches Claude

**Status:** accepted · 2026-10-17

**Context.** `warn` logged a line to the transcript and ran the call. Claude never saw it, so it
repeated the behavior: a warn was a note to the user, not steering. Rewrites already hand Claude
a context note.

**Decision.** A `warn` verdict also adds its message to the call's result as context, after any
rewrite note. A refused result gets none.

**Consequences.** `warn` becomes the soft tier between `allow` and `deny`: the call runs and the
next one changes. A rule meant purely as a quiet trial run would need its own action (`audit`).
not added until wanted.

---

## Repeat rules

**Status:** accepted · 2026-10-17

**Context.** Some habits are only visible across calls, most often rerunning the same slow,
failing test with no change between runs. Each call is fine alone, so per call rules can't see
it. captain-hook uses NLP signals over recent messages, then an LLM classifier.

**Decision.** A rule may carry `repeat: { count, within, reset_on, same }` and fires only when its
match has held on `count` of the last `within` tool calls since a `reset_on` tool. The engine stays
pure: the mod keeps the session's last 200 run calls (tool, key, matched repeat-rule ids) and
passes them to `evaluate`. Tests are call sequences. No classifier.

**Consequences.** Structural counting covers the common case with no latency or cost. When a
fuzzier judgment is needed, the counter is the gate in front of the planned `judge:` field, so a
model is only consulted after the cheap signal trips. Subagents share one window until the call
event exposes an agent id. Plan: [plan-warn-repeat.md](plan-warn-repeat.md).

---

## Resolve `$var` arguments within one command

**Status:** accepted · 2026-12-01

**Context.** Claude often writes shell functions and loops, such as
`run() { aws-vault exec $p -- …; }; run a/lytxread …`. Rules saw the literal `$p`, so
`unless: { args: [exec, "*/lytxread"] }` never excused them and every call asked.

**Decision.** After parsing, each sub-command with `$var` words becomes one copy per value the
variables can take, gathered flow-insensitively from assignments, `export`/`local`, `for … in`,
and function call sites. A rule fires if it fires on any copy, so a command is excused only when
every value is. Anything unresolved keeps the literal word, as before. Rewrites splice the
original sub-command, once.

**Consequences.** Resolution can only turn a false ask or deny into an allow when every possible
value passes, and it can make a rule fire on a value it couldn't see before. A variable set in a
subshell or used before its assignment can be misjudged, which is fine for a guardrail. Variables
in command names and redirect targets stay unresolved.
