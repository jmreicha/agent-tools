# Shell scripts and pipelines

The tools for each step in the [optimize skill](../SKILL.md) when the hot path is a Bash script or a pipeline of CLI tools, such as `yq`, `jq`, `helm`, or `kubectl`.

## Profile

A slow script is almost always slow because of how many processes it starts or how much data one tool reads, not because of Bash itself. Measure both before you change anything.

Trace every command with a timestamp, then add up the time per command:

```bash
PS4='+ $EPOCHREALTIME ' bash -x script.sh args 2>trace.txt >/dev/null
awk '/^\++ [0-9.]+ /{t=$2; if (p && t > p) c[cmd] += t - p; p = t; cmd = $3}
  END {for (k in c) printf "%7.2f %s\n", c[k], k}' trace.txt | sort -rn | head
```

- `bash -x` doesn't trace a child `bash -c` or a script the trace calls. Export `SHELLOPTS` after `set -x` so the children trace too.
- A pipeline is traced before it runs, so its time lands on whichever stage the trace printed first. Read the stage names, not only the total.
- Work that runs in parallel (`&`, `xargs -P`) overlaps in the trace. Profile it with one job, such as the script's own `JOBS=1` setting, so each command's time is its own.
- Run `/usr/bin/time -l` (macOS) or `/usr/bin/time -v` (Linux) for CPU and peak memory. When `user` plus `sys` time is far below `real` time, the script is waiting, not computing: look at network calls, sleeps, and polls.

## Fixes by symptom

| The trace shows                                                                | Fix                                                                                                                                    |
| ------------------------------------------------------------------------------ | -------------------------------------------------------------------------------------------------------------------------------------- |
| Hundreds of short `yq`, `jq`, or stub calls                                    | Do the loop inside one `jq` or `awk` call that emits every result, instead of one process per item.                                    |
| A `while read` loop over large piped data                                      | Bash's `read` takes a pipe one byte at a time. Have `awk` write the files or lines.                                                    |
| `yq` over the same large YAML more than once                                   | Convert it to JSON lines once (`yq -o json -I0`), then query that with `jq`. Use `grep -l` to send `yq` only the files that can match. |
| The same input processed once per caller, such as one chart in every fixture   | Deduplicate before the expensive step, and keep the result the old order would have produced (for example, last copy wins).            |
| A comparison or check of two outputs that are usually identical                | Check `cmp -s` first and skip the expensive comparison when the bytes match.                                                           |
| A wait or poll that checks objects one at a time, such as `kubectl wait --all` | Poll one list call that covers every object, once a second, with a timeout.                                                            |
| `awk` building one huge string, such as a document of several megabytes        | Filter whole files with `grep -l` instead. BSD `awk` (macOS) slows down badly on large string concatenation.                           |
| CPU at 100% on every core with many parallel jobs                              | The work is CPU-bound, so more jobs only add contention. Make each job cheaper.                                                        |
| Parallel jobs mostly waiting on forks or I/O                                   | More jobs than CPUs can finish sooner. Measure it on the target machine.                                                               |

## Keep behavior the same

- Under `set -e` and `pipefail`, a check written as `! cmd | grep -q x` passes when `cmd` fails. Capture the output, or make the reader treat empty input as a failure.
- A background job's failure is lost unless you `wait` on its PID. `wait "$pid"` under `set -e` keeps the old stop-on-failure behavior.
- Scripts that run on Linux in CI and macOS locally hit GNU and BSD differences. GNU `xargs` runs its command once on empty input, where BSD doesn't, so use `xargs -r`. `yq` with no file prints its usage to stdout.
