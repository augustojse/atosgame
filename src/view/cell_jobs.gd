class_name CellJobs
extends RefCounted
## Computes the contents of map cells on worker threads, so that the frame that
## shows a cell only makes its nodes. `make` gets a cell and returns a
## Dictionary. It runs on a worker thread and must not touch the scene.

## Jobs at one time. Terrain chunks use the same threads.
const MAX_JOBS := 3

var _make: Callable
## cell -> [task id, result]
var _jobs := {}


func _init(make: Callable) -> void:
	_make = make


func has(cell: Vector4i) -> bool:
	return _jobs.has(cell)


func is_full() -> bool:
	return _jobs.size() >= MAX_JOBS


func is_empty() -> bool:
	return _jobs.is_empty()


func start(cell: Vector4i) -> void:
	var out := {}
	_jobs[cell] = [WorkerThreadPool.add_task(_run.bind(cell, out)), out]


## The finished cells and their results, as [cell, result].
func finished() -> Array:
	var out: Array = []
	for cell: Vector4i in _jobs.keys():
		var job: Array = _jobs[cell]
		if WorkerThreadPool.is_task_completed(job[0]):
			WorkerThreadPool.wait_for_task_completion(job[0])
			_jobs.erase(cell)
			out.append([cell, job[1]])
	return out


## Call before the owner goes away: the workers use its data.
func wait_all() -> void:
	for job: Array in _jobs.values():
		WorkerThreadPool.wait_for_task_completion(job[0])
	_jobs.clear()


func _run(cell: Vector4i, out: Dictionary) -> void:
	out.merge(_make.call(cell))
