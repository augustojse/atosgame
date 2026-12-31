class_name Skills
extends RefCounted
## Experience from doing things, and the talents that its points buy. The state
## is in the player Dictionary: xp, talents, recent and places.
## Rules are in design/gdd/progression-and-skills.md.

var data: Dictionary


func _init(config: Dictionary) -> void:
	data = config


## Total experience needed to reach a level.
func xp_total(level: int) -> int:
	return roundi(float(data.xp_base) * pow(level - 1, float(data.xp_power)))


func level(p: Dictionary, discipline: String) -> int:
	var have := int(p.xp.get(discipline, 0))
	var out := 1
	while out < int(data.level_cap) and have >= xp_total(out + 1):
		out += 1
	return out


## Talent points not yet spent.
func points(p: Dictionary, discipline: String) -> int:
	var spent := 0
	for talent: String in p.talents:
		spent += int(data.talents[talent].of == discipline)
	return level(p, discipline) / int(data.point_every) - spent


## Add experience for an action. The same action again and again gives less.
## Returns the new level when it went up, or 0.
func gain(p: Dictionary, discipline: String, amount: int, what: String, now: float) -> int:
	var times: Array = p.recent.get(what, []).filter(
			func(t: float) -> bool: return t > now - float(data.repeat_window_s) and t <= now)
	var share := maxf(float(data.repeat_floor), 1.0 - float(data.repeat_step) * times.size())
	times.append(now)
	if times.size() > 16:
		times.pop_front()
	p.recent[what] = times
	var before := level(p, discipline)
	p.xp[discipline] = int(p.xp.get(discipline, 0)) + maxi(1, roundi(amount * share))
	var after := level(p, discipline)
	return after if after > before else 0


## Why a talent cannot be learned, or "" when it can.
func problem(p: Dictionary, talent: String) -> String:
	if not data.talents.has(talent):
		return "Unknown talent."
	var info: Dictionary = data.talents[talent]
	if talent in p.talents:
		return "You know this."
	if info.needs != "" and not info.needs in p.talents:
		return "Learn %s first." % data.talents[info.needs].name
	if points(p, info.of) <= 0:
		return "You need a talent point."
	return ""


func learn(p: Dictionary, talent: String) -> bool:
	if problem(p, talent) != "":
		return false
	p.talents.append(talent)
	return true


## A number of the game as this player has it, after their talents.
func value(p: Dictionary, key: String, base: float) -> float:
	var add := 0.0
	var mult := 1.0
	for talent: String in p.talents:
		var info: Dictionary = data.talents.get(talent, {})
		if info.get("key", "") == key:
			add += float(info.get("add", 0.0))
			mult *= float(info.get("mult", 1.0))
	return (base + add) * mult
