# CI pipelines and git hooks

The tools for each step in the [optimize skill](../SKILL.md) when the slow thing is a CI workflow or a pre-commit hook. For the script inside a slow step, also load the [shell reference](shell.md).

## Set the target

- CI wall time is set by the slowest job that runs in parallel with the others. Speeding up any other job gains nothing, so find the critical path first.
- A git hook's cost is paid on every commit, often on a small laptop. Count the work a typical one-file commit triggers, not only the full run.

## Measure

Shared runners are noisy: the same commit can vary by a third. Take the baseline as a range over several recent runs on the default branch, and judge a change by several runs too.

Read job and step durations from the API instead of the web page:

```bash
gh run view <run-id> --json jobs --jq '.jobs[] | .name as $n | .steps[]
  | "\($n) / \(.name): \(((.completedAt | fromdate) - (.startedAt | fromdate)))s"'
```

- A hook runner such as pre-commit or prek hides a hook's output when it passes. Turn on verbose output for slow hooks (`verbose: true` in the hook config), and have long scripts print the elapsed time of each phase, so CI logs show where time goes.
- The runner isn't your laptop. GitHub's standard Linux runner has 4 CPUs, and a default of one job per CPU can run slower there than a fixed higher count. Test a parallelism setting on the runner itself.

## Before you credit or blame a change

- **Cache misses.** Hook runner caches are often keyed on the hook config file, so any edit to it reinstalls every hook environment once. Read the log for `No cache found` or `Cache restored` before you read a slowdown as a regression.
- **Runner differences.** CI runs on Linux, so GNU tools apply. A script that passed on macOS with BSD tools can fail or slow down in CI.
- **Conflicts.** GitHub doesn't run `pull_request` workflows on a pull request that conflicts with its base branch. No runs means rebase, not wait.

## Fixes by symptom

| The measurement shows                                 | Fix                                                                                                                                                                                         |
| ----------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Every commit runs the whole test suite                | Run only the tests the changed files can reach, and run everything when a shared input changes. CI still runs everything. Test the selection, because a missed test only fails later in CI. |
| A test suite runs its files one after another         | Run test files in parallel, and split a file that dominates the total.                                                                                                                      |
| A hook filter that skips files the tests read         | Widen the filter, and add a test that every tracked file a test names matches it.                                                                                                           |
| The same setup repeated by several jobs or test files | Cache it between runs when its inputs are pinned, keyed on those inputs.                                                                                                                    |
