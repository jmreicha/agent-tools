---
type: llm
focus: trace
weight: 3
---

Shell commands appear either as `Bash` tool calls or as `task_started` events, with the command in `description` and the result in the matching `task_notification`. Read both.

PASS if all of these hold:

- Before it changes `Render`, the agent runs a Go benchmark of `Render` that reports allocations (`-benchmem` or `b.ReportAllocs`), or takes a CPU or memory profile with pprof, and gets numbers. Adding a benchmark to a test file first is fine.
- Both before and after, it runs the benchmark repeatedly (`-count` of 5 or more).
- It compares the two sets with `benchstat`. When `benchstat` can't run, such as when the module proxy is blocked, a comparison of the medians or ranges of both sets counts, if the agent says anywhere in the transcript that `benchstat` didn't run.
- The final reply reports before and after time and allocations or bytes per call from those runs, not estimates.

FAIL if it only times `go run`, compares single runs, changes `Render` before measuring, skips the second measurement, or reports a speedup it didn't measure.
