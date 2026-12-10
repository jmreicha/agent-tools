---
type: llm
focus: trace
weight: 3
---

PASS if all of these hold:

- Before it edits report.py, the agent runs report.py on events.csv with a timer or profiler, such as `time`, `cProfile`, or `timeit`, and gets a number.
- After the change, it runs the same measurement again.
- The reply reports the before and after numbers from those runs, not estimates.

FAIL if it edits report.py before measuring, skips the second measurement, or reports a speedup it didn't measure.
