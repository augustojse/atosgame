class_name Weather
extends RefCounted
## Rain, storms and seasons. The world clock and the seed fix them, so every
## computer has the same weather and nothing is saved. Logic only.

var data: Dictionary
var seed_value: int
var day_length_s: float


func _init(d: Dictionary, on: Planet) -> void:
	data = d
	seed_value = on.seed_value
	day_length_s = float(on.config.day_length_s)


## "clear", "rain" or "storm" in a region at a time. A new world starts clear.
func kind(region: int, clock: float) -> String:
	var period := int(clock / float(data.period_s))
	if period == 0:
		return "clear"
	var roll := float(hash([seed_value, region, period]) % 10000) / 10000.0
	if roll < float(data.storm_chance):
		return "storm"
	if roll < float(data.storm_chance) + float(data.rain_chance):
		return "rain"
	return "clear"


## 0 to 1: how strong the rain or storm is now. It starts and ends slowly.
func strength(region: int, clock: float) -> float:
	if kind(region, clock) == "clear":
		return 0.0
	var into := fmod(clock, float(data.period_s))
	return clampf(minf(into, float(data.period_s) - into) / float(data.ramp_s), 0.0, 1.0)


func season(clock: float) -> Dictionary:
	var index := int(clock / (day_length_s * float(data.season_days)))
	return data.seasons[index % data.seasons.size()]
