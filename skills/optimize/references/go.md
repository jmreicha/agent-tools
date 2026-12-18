# Go

The Go tools for each step in the [optimize skill](../SKILL.md), and the usual fixes by profile symptom. Adapted from the JetBrains guide [Go Performance Optimization: A Complete Developer Guide](https://blog.jetbrains.com/go/2026/12/15/go-performance-optimization/).

## Benchmark

Write the benchmark with `b.Loop` (Go 1.24 and later). It times only the loop body, so setup before the loop doesn't count. On an older `go` directive, loop `b.N` times instead.

```go
func BenchmarkRender(b *testing.B) {
	lines := Sample(50_000)
	for b.Loop() {
		Render(lines)
	}
}
```

Run each side 10 times with allocation stats, then compare the two sets with `benchstat`. A single run each way can't tell a gain from noise.

```bash
go test -run='^$' -bench=Render -benchmem -count=10 > old.txt
# make the change
go test -run='^$' -bench=Render -benchmem -count=10 > new.txt
go run golang.org/x/perf/cmd/benchstat@latest old.txt new.txt
```

Use `benchstat` from the `PATH` when it's installed. When neither it nor the module proxy is available, compare the median and the spread of the 10 runs on each side, and tell the user `benchstat` didn't run.

Report ns/op, B/op, and allocs/op from the comparison. Run `go test ./...` after the change. Run `go test -race ./...` after any change to concurrency.

## Profile

Pick the profile from the symptom table in the [optimize skill](../SKILL.md).

| Profile                            | From a benchmark          | From a running service (`net/http/pprof`)                     |
| ---------------------------------- | ------------------------- | ------------------------------------------------------------- |
| CPU                                | `-cpuprofile cpu.out`     | `/debug/pprof/profile?seconds=30`                             |
| Heap (live) and allocs (all past)  | `-memprofile mem.out`     | `/debug/pprof/heap`, `/debug/pprof/allocs`                    |
| Block                              | `-blockprofile block.out` | `/debug/pprof/block`, after `runtime.SetBlockProfileRate`     |
| Mutex                              | `-mutexprofile mutex.out` | `/debug/pprof/mutex`, after `runtime.SetMutexProfileFraction` |
| Goroutine                          | none                      | `/debug/pprof/goroutine`                                      |
| Goroutine leak (Go 1.27 and later) | none                      | `/debug/pprof/goroutineleak`                                  |
| Execution trace                    | `-trace trace.out`        | `/debug/pprof/trace?seconds=5`                                |

- Read a profile with `go tool pprof -top cpu.out`. For memory, add `-sample_index=alloc_space` to see total allocation, not only live memory.
- Open a trace with `go tool trace trace.out`. Use it for latency, scheduler delays, and GC pauses, which a sampled profile averages away.
- For production latency spikes, keep a rolling trace with `runtime/trace.NewFlightRecorder` (Go 1.25 and later) and call `WriteTo` when the spike happens. A full trace of a long running service is too big to keep.
- The goroutine leak profile catches goroutines stuck on channels and locks. For goroutines stuck on network calls, read the goroutine profile.
- When continuous profiling is in place, such as Grafana Pyroscope or the Datadog profiler, use it. Compare the profile from before the regression with one from after.

## Load test

Confirm a service change under load with one of these:

- [Vegeta](https://github.com/tsenart/vegeta): holds a constant request rate and reports latency histograms. Best for latency under pressure.
- [k6](https://github.com/grafana/k6): scripted flows of several steps with thresholds that can fail a CI build.
- [hey](https://github.com/rakyll/hey) or [bombardier](https://github.com/codesenberg/bombardier): fire many requests at one endpoint with no setup.

## Fixes by symptom

Apply a fix only when the profile or benchmark points at it.

| The profile shows                                                                   | Check                                                                                                                             | Fix                                                                                                                                                                                                                   |
| ----------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `runtime.mallocgc`, `growslice`, or `concatstrings` near the top, or high allocs/op | Allocations inside a loop                                                                                                         | Size slices up front with `make([]T, 0, n)`. Build strings with `strings.Builder` and `Grow`. Reuse buffers.                                                                                                          |
| `runtime.convT*` on the hot path                                                    | Values boxed into interfaces                                                                                                      | Pass concrete types or use generics on that path.                                                                                                                                                                     |
| `slicebytetostring` or `stringtoslicebyte`                                          | Conversions between `string` and `[]byte`                                                                                         | Keep one type through the path.                                                                                                                                                                                       |
| An allocation site you can't explain                                                | `go build -gcflags='-m -m' ./<pkg>` reports what escapes to the heap and why                                                      | Return values instead of pointers, and don't capture the value in a closure or pass it through an interface.                                                                                                          |
| High GC time, such as `gcBgMarkWorker`                                              | The allocation rate                                                                                                               | Cut allocations first. Then tune `GOGC`, or set `GOMEMLIMIT` for a hard memory ceiling.                                                                                                                               |
| Short lived, large objects allocated on every request                               | The allocs profile                                                                                                                | `sync.Pool`, and benchmark it. It adds code and can hold memory.                                                                                                                                                      |
| Memory bound by a struct held in big slices or maps                                 | Padding, reported by [`fieldalignment`](https://pkg.go.dev/golang.org/x/tools/go/analysis/passes/fieldalignment)                  | Order fields widest first. Skip it for small or rarely used structs, where readable field order wins.                                                                                                                 |
| Hot block or mutex profile                                                          | Lock contention                                                                                                                   | Shrink the critical section. Use `sync/atomic` for counters. Try `sync.RWMutex` when reads far outnumber writes, and benchmark it, because it isn't always faster.                                                    |
| Goroutine count that keeps growing                                                  | Leaks: a channel nobody closes, or a call with no timeout                                                                         | Give every goroutine a way out: a context that can be canceled, deadlines on blocking calls, and a close on each channel you range over.                                                                              |
| Spikes from one goroutine per request or per item                                   | Unbounded concurrency                                                                                                             | Cap it with a worker pool, a semaphore, or `errgroup.SetLimit`.                                                                                                                                                       |
| Most time waiting on a database or network call                                     | N+1 queries, missing indexes, and `database/sql` pool settings, which by default allow unlimited open connections and keep 2 idle | Fix the query. Batch round trips. Cache results that are costly and rarely change. Set `SetMaxOpenConns`, `SetMaxIdleConns`, and `SetConnMaxLifetime` from a load test. Put a context timeout on every external call. |
| CPU bound code that has been stable for a while                                     | A CPU profile from production                                                                                                     | Profile guided optimization: save the profile as `default.pgo` in the main package, and `go build` uses it.                                                                                                           |

Don't chase zero allocations. Most allocations are harmless, and code tuned past the measured problem is harder to read for no gain.
