class_name BenchStats
extends RefCounted
## Turns a list of frame times into the numbers of the performance report.

## A frame longer than this is a hitch.
const HITCH_MS := 50.0


## `times` holds frame durations in seconds. All results except `fps` and
## `frames` and `hitches` are milliseconds.
static func summarize(times: PackedFloat64Array) -> Dictionary:
	if times.is_empty():
		return {"frames": 0, "seconds": 0.0, "fps": 0.0, "median_ms": 0.0, "p95_ms": 0.0,
			"p99_ms": 0.0, "worst_ms": 0.0, "hitches": 0}
	var sorted := times.duplicate()
	sorted.sort()
	var total := 0.0
	var hitches := 0
	for t in sorted:
		total += t
		if t * 1000.0 > HITCH_MS:
			hitches += 1
	return {"frames": sorted.size(), "seconds": total, "fps": sorted.size() / total,
		"median_ms": percentile(sorted, 0.5) * 1000.0, "p95_ms": percentile(sorted, 0.95) * 1000.0,
		"p99_ms": percentile(sorted, 0.99) * 1000.0, "worst_ms": sorted[sorted.size() - 1] * 1000.0,
		"hitches": hitches}


## Nearest-rank percentile of an already sorted list. `p` is 0 to 1.
static func percentile(sorted: PackedFloat64Array, p: float) -> float:
	if sorted.is_empty():
		return 0.0
	return sorted[clampi(ceili(p * sorted.size()) - 1, 0, sorted.size() - 1)]

