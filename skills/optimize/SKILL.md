---
name: optimize
description: Use when code, scripts, CI pipelines, git hooks, or infrastructure are too slow, or use too much CPU, memory, or I/O, and need a performance fix. Load it before you edit code to make it faster, even when the fix looks obvious or touches one function. Sets a measurable target, finds the bottleneck with telemetry and profiles, changes one thing, and proves the gain with repeated benchmarks and load tests. Loads a language reference with profilers, benchmark tools, and fixes by symptom. Triggers on "/optimize", "make this faster", "performance", "slow", "latency", "allocations", "memory use", "benchmark", or "profile".
---

# Optimize

<!-- Workflow adapted from JetBrains, "Go Performance Optimization: A Complete Developer Guide" (2026): https://blog.jetbrains.com/go/2026/12/15/go-performance-optimization/ -->

Improve performance with evidence, not guesses. Readable code wins unless a measurement shows a real problem.

## Steps

1. **Set the target.** Name the metric that matters for this workload, such as latency at a percentile, throughput, CPU, a memory ceiling, or allocations, and the number that is good enough. CPU and memory often trade against each other, so pick a direction.

2. **Locate it.** For a running service, start with metrics, traces, and logs to narrow the problem to an endpoint, dependency, or query. Use the Honeycomb skills when the service sends traces there. For work that runs in parallel, such as CI jobs, find the critical path first: speeding up anything off it gains nothing.

3. **Measure a baseline** with a command that reproduces the problem on realistic input, on a quiet machine. Run it several times and keep the output for the comparison. Where you can't control the machine, such as a shared CI runner, take the baseline as a range over several recent runs.

4. **Profile to find the cause.** Match the profile to the symptom, and change code only where the profile shows most of the time or memory goes.

   | Symptom                                 | Look at                                                    |
   | --------------------------------------- | ---------------------------------------------------------- |
   | CPU busy                                | CPU profile                                                |
   | Memory growth or GC pressure            | Heap and allocation profiles                               |
   | Slow but idle                           | Blocking, lock, and thread profiles, or an execution trace |
   | Most time in a database or network call | The queries and calls, not the code around them            |
   | Many short processes, such as a script  | A per-command timing trace and the number of processes     |

5. **Check dependencies.** If the bottleneck sits in a dependency or tool, compare the installed version to the latest release, and check whether a newer version fixes or speeds up that path. To plan the upgrade, use `agent-tools:research`.

6. **Change one thing.** Prefer fixes in this order: do less work (a better algorithm, no N+1 queries, batched round trips, a cache, no repeated work on identical input), then allocate less on the hot path, then reduce contention. Leave code the profile doesn't flag alone. Prove the output is unchanged: run the old and new code on the same real input and diff the results, ignoring only values that differ between any two runs, such as random names.

7. **Measure again** with the same command and the same number of runs. Compare the sets with a statistical tool, so noise isn't reported as a gain. For a service, confirm the gain under load close to production, because a gain in a small benchmark can shrink or reverse there. Before you credit or blame the change, rule out the environment: a cache miss, a different CPU count, or other tools on another operating system.

8. **Report** the target, the before and after numbers from those runs, and what the change traded away, such as memory or readability.

## References

Load the reference for the hot path:

- Go: [references/go.md](references/go.md)
- Shell scripts and CLI pipelines: [references/shell.md](references/shell.md)
- CI pipelines and git hooks: [references/ci.md](references/ci.md)

For a language without a reference, follow the steps with its standard profiler and benchmark tool, and tell the user there is no reference for it yet.
