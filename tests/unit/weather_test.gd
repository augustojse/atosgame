extends TestCase


## The first time after the start with this weather in region 0.
func _time_of(sim: GameSim, kind: String) -> float:
	var period := float(sim.weather.data.period_s)
	for i in 500:
		if sim.weather.kind(0, i * period + 1.0) == kind:
			return i * period + period * 0.5
	return -1.0


func test_weather_comes_from_the_clock_and_starts_clear() -> void:
	var a := GameSim.create()
	var b := GameSim.create()
	check_eq(a.weather.kind(0, 10.0), "clear", "a new world is clear")
	check_eq(a.weather.season(10.0).name, "calm", "and calm")
	for kind in ["clear", "rain", "storm"]:
		check(_time_of(a, kind) >= 0.0, "there is %s" % kind)
	for i in 30:
		check_eq(a.weather.kind(2, i * 240.0), b.weather.kind(2, i * 240.0), "same on each computer")
	var storm := _time_of(a, "storm")
	check_near(a.weather.strength(0, storm), 1.0, 0.001, "full in the middle")
	check(a.weather.strength(0, storm - 119.0) < 0.1, "weak at the start")


func test_a_storm_is_cold_away_from_a_fire() -> void:
	var sim := GameSim.create()
	var p: Dictionary = sim.add_player(1)
	sim.clock = _time_of(sim, "storm")
	p.region = 0
	check(not sim._is_warm(p), "cold in a storm")
	sim.buildings.append({"kind": "tent", "pos": p.pos.copy()})
	check(sim._is_warm(p), "warm in a tent")


func test_rain_and_seasons_change_thirst() -> void:
	var sim := GameSim.create()
	var p: Dictionary = sim.add_player(1)
	p.region = 0
	p.water_grace = 0.0
	var used := func(at: float) -> float:
		sim.clock = at
		p.water = 50.0
		sim._tick_player(1, p, 1.0)
		return 50.0 - p.water
	var dry: float = float(sim.planet.config.day_length_s) * 6.0 + 1.0
	var clear_dry := 0.0
	var clear_calm: float = used.call(1.0)
	var rain: float = used.call(_time_of(sim, "rain"))
	for i in 40:
		if sim.weather.kind(0, dry + i * 240.0) == "clear":
			clear_dry = used.call(dry + i * 240.0)
			break
	check(rain < clear_calm, "less thirsty in rain")
	check(clear_dry > clear_calm, "more thirsty in the dry season")
