class_name Weekly
extends RefCounted
## Three small goals that change each week. The week number picks them, so
## every computer has the same ones and no server is needed. Logic only.

const WEEK_S := 604800.0

var data: Dictionary


func _init(d: Dictionary) -> void:
	data = d


## The week number of a time in seconds since 1970. A week starts on Thursday.
static func week_of(unix_s: float) -> int:
	return int(unix_s / WEEK_S)


## The goals of one week.
func goals(week: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["weekly", week])
	var pool: Array = data.goals.duplicate()
	var out: Array = []
	while out.size() < int(data.per_week) and not pool.is_empty():
		out.append(pool.pop_at(rng.randi() % pool.size()))
	return out


## The record of a player for one week. An old week is forgotten.
static func record(p: Dictionary, week: int) -> Dictionary:
	if int(p.weekly.get("week", -1)) != week:
		p.weekly = {"week": week, "counts": {}, "done": []}
	return p.weekly


## The count of one goal, without changing the record.
static func progress(p: Dictionary, week: int, key: String) -> int:
	if int(p.weekly.get("week", -1)) != week:
		return 0
	return int(p.weekly.counts.get(key, 0))


## Count `amount` for `key`. Returns the goals that this completes.
func count(p: Dictionary, week: int, key: String, amount: int) -> Array:
	var out: Array = []
	for goal: Dictionary in goals(week):
		if goal.key != key:
			continue
		var r := record(p, week)
		r.counts[key] = mini(int(r.counts.get(key, 0)) + amount, int(goal.need))
		if r.counts[key] >= int(goal.need) and not r.done.has(key):
			r.done.append(key)
			out.append(goal)
	return out
