class_name GameSim
extends RefCounted
## Authoritative game state. Every player action goes through submit(), so a
## co-op host can run the same code for all players.

signal event(player_id: int, text: String)

var planet: Planet
var rules: Dictionary
var items: Dictionary
var creature_config: Dictionary
var flight_config: Dictionary
var creature: CreatureSim
var spawn_dir: DVec3
var ship_pos: DVec3
## Seconds of game time. Day begins at 0; a new game starts in the morning.
var clock: float = 0.0
var players: Dictionary = {}
## token -> player who left, with their place and things. Only the host has these.
var absent: Dictionary = {}
## Item id -> clock time when it grows back.
var harvested: Dictionary = {}
## [{"kind": String, "pos": DVec3}]
## Snap pieces of the bases.
var building: Building
var skills: Skills
var hoppers: HopperSim
var wildlife: Wildlife
var weather: Weather
var village: Village
var wreck: Wreck
## The id of this world, see Galaxy.
var world := Travel.HOME
## What a companion can search for.
const SEEK_KINDS := ["ferrite", "bulbfruit"]
## [item, restore rule, words], the best first. A raw fish is not eaten.
const FOODS := [["fish_stew", "stew_restore", "fish stew"],
	["cooked_fish", "cooked_fish_restore", "a cooked fish"],
	["roast_bulbfruit", "roast_restore", "a roast bulbfruit"],
	["bulbfruit", "fruit_restore", "a bulbfruit"]]
var study: Study
var regions: Regions
var story: Story
## Player id -> the clock time when they can comb a hopper again.
var combed: Dictionary = {}
## The thorn burr on the Orrun. It takes two players: one cuts, one calms.
var burr_progress := 0.0
## The clock time when a burr has grown again.
var burr_ready := 0.0
var buildings: Array[Dictionary] = []
var repaired: Dictionary = {}
var pods_ready: Array[float] = []
var skitters: SkitterSim
## Dropped packs: [{"pos": DVec3, "inventory": Dictionary}]
var packs: Array[Dictionary] = []
## The Elder Belltree, the one landmark tree of Teyra.
var elder_dir: DVec3

var _jumps: int = 0


func _init(planet_cfg: Dictionary, survival_cfg: Dictionary, item_cfg: Dictionary,
		creature_cfg: Dictionary, flight_cfg: Dictionary) -> void:
	planet = Planet.new(planet_cfg)
	world = String(planet_cfg.get("id", Travel.HOME))
	rules = survival_cfg
	items = item_cfg
	skills = Skills.new(GameData.load_json("skills"))
	building = Building.new(planet, GameData.load_json("pieces"))
	creature_config = creature_cfg
	flight_config = flight_cfg
	spawn_dir = planet.find_spawn()
	clock = float(planet.config.day_length_s) * float(planet.config.day_fraction) * 0.25
	ship_pos = planet.surface_point(spawn_dir)
	# Before anything that asks for a height: the regions shape the land.
	var region_data := GameData.load_json("regions").duplicate(true)
	var names: Array = planet.config.get("region_names", [])
	for i in mini(names.size(), region_data.regions.size()):
		region_data.regions[i].name = names[i]
	regions = Regions.new(planet, region_data, start_position())
	var story_data := GameData.load_json("story").duplicate(true)
	if world == Galaxy.rare_world():
		story_data.beacons = [story_data.heart]
	elif world.begins_with("s"):
		var number := (Galaxy.system_of(world) - 1) * 2 + int(world.get_slice("w", 1)) - 1
		story_data.beacons = [story_data.far[number % story_data.far.size()]]
	elif world != Travel.HOME:
		story_data.beacons = []
	story = Story.new(planet, story_data, start_position())
	var village_data := GameData.load_json("village").duplicate(true)
	if world != Travel.HOME:
		village_data.people = []
	village = Village.new(planet, village_data, start_position())
	var wreck_data := GameData.load_json("wreck").duplicate(true)
	if world != Travel.HOME:
		wreck_data.crates = []
	wreck = Wreck.new(planet, wreck_data, start_position())
	swimmer = Swimmer.new(planet, spawn_dir, GameData.load_json("swimmer"))
	station_data = GameData.load_json("station")
	var out := spawn_dir.tangent().scaled(float(station_data.offset_m) / planet.radius)
	station_pos = planet.surface_point(spawn_dir.add(out).normalized(), float(station_data.altitude_m))
	var near := ship_pos.add(spawn_dir.tangent().scaled(170.0)).normalized()
	var giant := creature_cfg.duplicate(true)
	giant.look = Giants.look(world)
	# A giant that floats carries its back higher and has no feet that hurt.
	giant.shoulder_height_m = float(giant.shoulder_height_m) + float(giant.look.get("float_m", 0.0))
	creature = CreatureSim.new(planet, giant, near)
	for i in int(creature_cfg.pods):
		pods_ready.append(0.0)
	skitters = SkitterSim.new(planet, GameData.load_json("fauna").skitter)
	hoppers = HopperSim.new(planet, GameData.load_json("fauna").hopper)
	study = Study.new(GameData.load_json("study"))
	hoppers.set_camp(start_position())
	var weather_data := GameData.load_json("weather").duplicate(true)
	# The dead star has no weather.
	if not planet.config.get("weather", true):
		weather_data.rain_chance = 0.0
		weather_data.storm_chance = 0.0
	weather = Weather.new(weather_data, planet)
	weekly = Weekly.new(GameData.load_json("weekly"))
	wildlife = Wildlife.new(planet, GameData.load_json("wildlife"), regions)
	study.data = study.data.duplicate(true)
	study.data.species.merge(wildlife.journal())
	elder_dir = _find_elder()


## A forest point 450 to 900 m from the crash site. The seed fixes it.
func _find_elder() -> DVec3:
	var side := spawn_dir.tangent()
	var other := spawn_dir.cross(side)
	for ring in range(0, 10):
		for i in 24:
			var a := TAU * i / 24.0
			var offset := side.scaled(cos(a)).add(other.scaled(sin(a))).scaled(500.0 + ring * 45.0)
			var d := ship_pos.add(offset).normalized()
			if planet.height(d) > 4.0 and planet.biome(d) == "forest":
				return d
	return ship_pos.add(side.scaled(500.0)).normalized()


static func create(world := Travel.HOME) -> GameSim:
	var planet_cfg := GameData.load_json("planet").duplicate(true)
	planet_cfg.merge(Galaxy.config(world), true)
	planet_cfg["id"] = world
	return GameSim.new(planet_cfg, GameData.load_json("survival"),
		GameData.load_json("items"), GameData.load_json("creature"), GameData.load_json("flight"))


## Direction to the sun. It moves in one plane fixed to the planet and stands
## high over the crash site at noon.
func sun_direction() -> Vector3:
	var day := float(planet.config.day_length_s)
	var lit := day * float(planet.config.day_fraction)
	var t := fposmod(clock, day)
	var angle := PI * t / lit if t < lit else PI + PI * (t - lit) / (day - lit)
	var zenith := spawn_dir.to_v3()
	var east := spawn_dir.tangent().to_v3()
	return (east * cos(angle) + zenith * sin(angle) + zenith.cross(east) * 0.25).normalized()


## Day and night depend on where you stand on the planet.
func is_night_at(pos: DVec3) -> bool:
	return sun_direction().dot(pos.normalized().to_v3()) < -0.05


## The modules fitted to the Lark, ids of items.modules.
var modules: Array = []
var weekly: Weekly
## The week number for the weekly goals. The game sets it from the date.
var week := 0
var swimmer: Swimmer
## data/station.json, and where the station of this world is.
var station_data: Dictionary
var station_pos: DVec3
## What the crew members carry to this world, by their computer.
var guests: Dictionary = {}

## Universe position where a player starts or wakes up.
func start_position() -> DVec3:
	for b in buildings:
		if b.kind == "bed":
			return planet.surface_point(b.pos.normalized(), 1.0)
	var side := spawn_dir.tangent()
	return planet.surface_point(ship_pos.add(side.scaled(9.0)).normalized(), 1.0)


func add_player(id: int) -> Dictionary:
	players[id] = {
		"pos": _start_for(id), "health": float(rules.max_health), "stamina": float(rules.max_stamina),
		"water": float(rules.max_water), "food": float(rules.max_food), "inventory": {},
		"flask": 0, "water_grace": float(rules.water_grace_s), "food_grace": float(rules.food_grace_s),
		"rest": 0.0, "face": Vector3.FORWARD, "gliding": false, "sprinting": false, "climbing": false, "riding": false, "in_ship": false, "mounted": false, "logs": [], "air": float(rules.air_s), "companion": -1, "seek": "ferrite", "quests": {}, "looted": [], "bite_at": 0.0, "garden": [], "weekly": {},
		"reached_orbit": false, "deaths": 0, "warps": 0, "cold": false, "token": "",
		"number": _free_number(),
		"xp": {}, "talents": [], "recent": {}, "places": {}, "glided": 0.0, "working": false, "study": {}, "region": 0, "found": [],
	}
	return players[id]


## The lowest player number that nobody uses. The host's choice reaches everyone.
func _free_number() -> int:
	var used := players.values().map(func(p: Dictionary) -> int: return p.number)
	var number := 1
	while number in used:
		number += 1
	return number


## The host starts at the start point. Others start around it, not inside it.
func _start_for(id: int) -> DVec3:
	var start := start_position()
	if id == 1:
		return start
	var up := start.normalized().to_v3()
	var side := start.tangent().to_v3().rotated(up, fposmod(id * 2.4, TAU))
	return planet.surface_point(start.add_v3(side * 2.5).normalized(), 0.3)


func remove_player(id: int) -> void:
	if players.has(id):
		_dismount(players[id])
	if players.has(id) and players[id].get("token", "") != "":
		absent[players[id].token] = _parked(players[id])
	players.erase(id)


## A player who joins gets back what they had here. `token` names their computer.
func claim(id: int, token: String) -> bool:
	if not players.has(id) or token == "":
		return false
	for other: Dictionary in players.values():
		if other.get("token", "") == token:
			return false
	if absent.has(token):
		var saved: Dictionary = absent[token]
		# A new warp count tells their computer to move to the saved place.
		saved.warps = int(saved.warps) + int(players[id].warps) + 1
		saved.number = players[id].number
		players[id] = saved
		absent.erase(token)
	players[id].token = token
	if guests.has(token):
		# This player flew here with the host. They stand at the camp.
		var p: Dictionary = players[id]
		for key: String in guests[token]:
			p[key] = guests[token][key]
		p.pos = _start_for(id)
		p.warps = int(p.warps) + 1
		guests.erase(token)
	return true


## A copy of a player who stands on the ground, out of the ship and off the beast.
func _parked(p: Dictionary) -> Dictionary:
	var out := p.duplicate(true)
	out.pos = p.pos.copy()
	if p.in_ship or p.riding or p.climbing:
		out.pos = planet.surface_point(p.pos.normalized(), 0.3)
	for key in ["in_ship", "riding", "climbing", "gliding", "sprinting", "working", "mounted"]:
		out[key] = false
	return out


## The state for the save file: the host, and everyone else by their computer.
func save_state() -> Dictionary:
	var state := snapshot(true)
	var away := {}
	for token: String in absent:
		away[token] = absent[token]
	for id: int in players:
		if id != 1 and players[id].get("token", "") != "":
			away[players[id].token] = _parked(players[id])
	for token: String in away:
		var p: Dictionary = away[token].duplicate(true)
		p.pos = away[token].pos.to_array()
		away[token] = p
	state.absent = away
	for id: int in state.players.keys():
		if id != 1:
			state.players.erase(id)
	return state


func load_state(state: Dictionary) -> void:
	apply_snapshot(state, -1)
	# Nobody else is connected yet.
	for id: int in players.keys():
		if id != 1:
			players.erase(id)
	absent = {}
	var away: Dictionary = state.get("absent", {})
	for token: String in away:
		var p: Dictionary = away[token].duplicate(true)
		p.pos = DVec3.from_array(away[token].pos)
		absent[token] = p


## Movement is owned by the player's own computer; the sim records it.
func report_motion(id: int, pos: DVec3, sprinting: bool, climbing: bool, riding: bool,
		face := Vector3.FORWARD, gliding := false, working := false) -> void:
	if not players.has(id):
		return
	var p: Dictionary = players[id]
	if gliding and p.gliding:
		p.glided += minf(p.pos.distance_to(pos), 10.0)
		if p.glided >= 50.0:
			p.glided -= 50.0
			_learn_by(id, p, "wayfaring", "glide_50m", "glide")
	if riding and not p.riding:
		_learn_by(id, p, "wayfaring", "climb_top", "climb")
	p.pos = pos
	p.sprinting = sprinting
	p.climbing = climbing
	p.riding = riding
	p.face = face
	p.gliding = gliding
	p.working = working and riding
	if p.in_ship:
		ship_pos = pos.copy()


## Give experience and say so when a level comes.
func _learn_by(id: int, p: Dictionary, discipline: String, action: String, what: String) -> void:
	var level := skills.gain(p, discipline, int(skills.data.xp[action]), what, clock)
	if level > 0:
		var point := " A talent point waits in the menu, under Skills." \
				if level % int(skills.data.point_every) == 0 else ""
		event.emit(id, "%s level %d.%s" % [skills.data.disciplines[discipline], level, point])


## A piece of ground that this player sees for the first time teaches something.
func _see_place(id: int, p: Dictionary) -> void:
	if p.in_ship:
		return
	var size := float(skills.data.place_m)
	var cell := "%d:%d:%d" % [floori(p.pos.x / size), floori(p.pos.y / size), floori(p.pos.z / size)]
	if p.places.has(cell):
		return
	# The ground under the first step is not a discovery.
	var first: bool = p.places.is_empty()
	p.places[cell] = true
	if not first:
		_learn_by(id, p, "wayfaring", "place", "place:" + cell)


## Say when a player enters a region or finds its landmark.
func _see_region(id: int, p: Dictionary) -> void:
	if p.in_ship:
		return
	var now := regions.at(p.pos, int(p.region))
	if now != int(p.region):
		p.region = now
		event.emit(id, "You entered %s." % regions.data.regions[now].name)
	var mark := regions.landmark_near(p.pos)
	if mark >= 0 and not p.found.has(float(mark)):
		# Numbers from a save file are floats.
		p.found.append(float(mark))
		var info: Dictionary = regions.data.regions[mark]
		event.emit(id, "You found %s." % info.landmark)
		_learn_by(id, p, "wayfaring", "landmark", "landmark:%d" % mark)


## A number of the rules as this player has it, after their talents.
func rule_for(id: int, key: String, rule: String) -> float:
	return skills.value(players[id], key, float(rules[rule]))


func count(id: int, item: String) -> int:
	return int(players[id].inventory.get(item, 0))


func has_station(kind: String, pos: DVec3) -> bool:
	if kind == "":
		return true
	for b in buildings:
		if b.kind == kind and b.pos.distance_to(pos) <= float(rules.station_range_m):
			return true
	return false


func is_harvested(item_id: String) -> bool:
	return harvested.get(item_id, 0.0) > clock


## Apply one action. Types: harvest{id}, craft{recipe}, build{kind},
## repair{part}, drink, fill, eat, pick_pod, board, leave, jump, stomp, fall{speed},
## take_pack, remove, push, scan{species}, help{species}, comb, mount, dismount, return_to_ship,
## debug_repair. Returns true when the action was legal.
func submit(id: int, action: Dictionary) -> bool:
	if not players.has(id):
		return false
	var p: Dictionary = players[id]
	match String(action.get("type", "")):
		"harvest":
			return _harvest(id, p, String(action.get("id", "")))
		"craft":
			return _craft(id, p, String(action.get("recipe", "")))
		"build":
			return _build(id, p, String(action.get("kind", "")))
		"place":
			return action.get("spot") is Dictionary and _place(id, p, String(action.get("kind", "")), action.spot)
		"unplace":
			return action.get("spot") is Dictionary and _unplace(id, p, action.spot)
		"learn":
			var why := skills.problem(p, String(action.get("talent", "")))
			if why != "":
				event.emit(id, why)
				return false
			skills.learn(p, String(action.talent))
			event.emit(id, "Learned: %s." % skills.data.talents[action.talent].name)
			return true
		"respec":
			if p.talents.is_empty() or p.pos.distance_to(ship_pos) > float(rules.ship_range_m):
				event.emit(id, "Go to the ship to learn your talents again.")
				return false
			p.talents = []
			return true
		"repair":
			return _repair(id, p, String(action.get("part", "")))
		"drink":
			return _drink(id, p)
		"fill":
			if count(id, "flask") == 0 or not planet.near_water(p.pos.normalized(), float(rules.reach_m)):
				return false
			p.flask = int(rules.flask_drinks)
			event.emit(id, "Flask filled.")
			return true
		"eat":
			return _eat(id, p)
		"pick_pod":
			return _pick_pod(id, p)
		"board":
			if p.in_ship or p.pos.distance_to(ship_pos) > float(rules.ship_range_m):
				return false
			if repaired.size() < items.repairs.size():
				event.emit(id, "The Lark is broken. Repair all three systems first.")
				return false
			p.in_ship = true
			return true
		"leave":
			if not p.in_ship or planet.altitude(p.pos) > float(flight_config.exit_max_height_m) \
					or planet.height(p.pos.normalized()) < 0.5:
				return false
			p.in_ship = false
			ship_pos = planet.surface_point(p.pos.normalized())
			return true
		"jump":
			if p.riding:
				if not Study.friend(p, "orrun"):
					_jumps += 1
			return p.riding
		"stomp":
			if p.in_ship or p.riding \
					or p.pos.distance_to(creature.pos) > float(creature_config.length_m):
				return false
			p.health = maxf(1.0, p.health - float(creature_config.foot_damage))
			event.emit(id, "The %s knocked you down." % creature_config.name)
			return true
		"fall":
			var over := float(action.get("speed", 0.0)) - skills.value(p, "safe_fall", float(rules.safe_fall_speed))
			if over <= 0.0:
				return false
			p.health -= over * float(rules.fall_damage_per_mps)
			return true
		"take_pack":
			return _take_pack(id, p)
		"remove":
			return _remove(id, p)
		"push":
			if count(id, "cutter") == 0 or p.in_ship or p.riding:
				return false
			return skitters.push(p.pos, 2.0 if study.watched(p, "skitter") else 1.0) > 0
		"scan":
			return _scan(id, p, String(action.get("species", "")))
		"help":
			return _help(id, p, String(action.get("species", "")))
		"comb":
			return _comb(id, p)
		"mount":
			return _mount(id, p)
		"dismount":
			return _dismount(p)
		"adopt":
			return _adopt(id, p)
		"fish":
			return _fish(id, p)
		"trade":
			return _trade(id, p, int(action.get("offer", -1)))
		"fit":
			return _fit(id, p, String(action.get("module", "")))
		"strike":
			return _strike(id, p)
		"loot":
			return _loot(id, p, int(action.get("crate", -1)))
		"talk":
			return _talk(id, p, int(action.get("person", -1)))
		"seek":
			if int(p.companion) < 0 or not String(action.get("kind", "")) in SEEK_KINDS:
				return false
			p.seek = String(action.kind)
			return true
		"release":
			if int(p.companion) < 0:
				return false
			p.companion = -1
			event.emit(id, "Your companion went home.")
			return true
		"read":
			return _read(id, p, int(action.get("beacon", -1)))
		"return_to_ship":
			_dismount(p)
			p.pos = start_position()
			p.in_ship = false
			p.riding = false
			p.warps += 1
			event.emit(id, "You returned to your camp.")
			return true
		"debug_repair":
			for part in items.repairs:
				repaired[part] = true
			event.emit(id, "Debug: the Lark is repaired.")
			return true
	return false


func _can_pay(p: Dictionary, cost: Dictionary) -> bool:
	for item in cost:
		if int(p.inventory.get(item, 0)) < int(cost[item]):
			return false
	return true


func _pay(p: Dictionary, cost: Dictionary) -> void:
	for item in cost:
		p.inventory[item] = int(p.inventory[item]) - int(cost[item])
		if p.inventory[item] <= 0:
			p.inventory.erase(item)


## How many of one item this player can carry.
func stack(p: Dictionary) -> int:
	return int(skills.value(p, "stack", float(rules.inventory_stack)))


func _give(p: Dictionary, item: String, amount: int) -> bool:
	var have := int(p.inventory.get(item, 0))
	if have + amount > stack(p):
		return false
	p.inventory[item] = have + amount
	return true


func _harvest(id: int, p: Dictionary, item_id: String) -> bool:
	if p.in_ship or is_harvested(item_id):
		return false
	var node := Scatter.find(planet, item_id)
	if node.is_empty() or not items.nodes.has(node.kind):
		return false
	if p.pos.distance_to(planet.surface_point(node.dir)) > skills.value(p, "gather_reach", float(rules.reach_m)):
		return false
	var info: Dictionary = items.nodes[node.kind]
	if info.tool != "" and count(id, info.tool) == 0:
		event.emit(id, "You need a %s." % info.tool)
		return false
	var amount := int(skills.value(p, "yield", float(info.yield)))
	if info.item in weather.season(clock).extra_yield:
		amount += 1
	if not _give(p, info.item, amount):
		event.emit(id, "You cannot carry more %s." % info.item)
		return false
	harvested[item_id] = clock + skills.value(p, "respawn", float(info.respawn_days)) \
			* float(planet.config.day_length_s)
	event.emit(id, "+%d %s" % [amount, info.item])
	_count_week(id, p, "gather:" + info.item, amount)
	_learn_by(id, p, "harvest", "harvest", "harvest:" + node.kind)
	return true


func _craft(id: int, p: Dictionary, recipe: String) -> bool:
	if not items.recipes.has(recipe):
		return false
	var r: Dictionary = items.recipes[recipe]
	if recipe in ["cutter", "flask", "glider", "rod"] and count(id, recipe) > 0:
		return false
	if not has_station(r.station, p.pos):
		event.emit(id, "You need a %s nearby." % r.station)
		return false
	if not _can_pay(p, r.cost) or int(p.inventory.get(recipe, 0)) >= stack(p):
		return false
	_pay(p, r.cost)
	_give(p, recipe, 1)
	event.emit(id, "Crafted: %s." % r.name)
	_count_week(id, p, "craft", 1)
	return true


func _build(id: int, p: Dictionary, kind: String) -> bool:
	if not items.buildings.has(kind) or p.in_ship or p.riding:
		return false
	var info: Dictionary = items.buildings[kind]
	var dir: DVec3 = p.pos.normalized()
	if planet.height(dir) < 0.5 or not _can_pay(p, info.cost):
		return false
	_pay(p, info.cost)
	buildings.append({"kind": kind, "pos": planet.surface_point(dir)})
	event.emit(id, "Built: %s." % info.name)
	_count_week(id, p, "build", 1)
	return true


func _place(id: int, p: Dictionary, kind: String, spot: Dictionary) -> bool:
	if p.in_ship or p.riding or not spot.has_all(["base", "origin", "yaw", "key", "rot"]):
		return false
	var why := building.problem(kind, spot)
	if why == "" and p.pos.distance_to(building.spot_position(spot)) > float(building.data.reach_m):
		why = "That is too far away."
	if why == "" and not _can_pay(p, building.data.pieces[kind].cost):
		why = "You do not have the materials."
	if why != "":
		event.emit(id, why)
		return false
	_pay(p, building.data.pieces[kind].cost)
	if not building.place(kind, spot):
		return false
	_count_week(id, p, "build", 1)
	return true


func _unplace(id: int, p: Dictionary, spot: Dictionary) -> bool:
	if p.in_ship or p.riding or not spot.has_all(["base", "origin", "yaw", "key", "rot"]):
		return false
	var key: Variant = building.piece_at(spot)
	if key == null or p.pos.distance_to(building.spot_position(spot)) > float(building.data.reach_m):
		return false
	if not building.can_remove(spot.base, key):
		event.emit(id, "Remove the pieces that it holds up first.")
		return false
	var kind: String = building.bases[spot.base].pieces[key][0]
	var cost: Dictionary = building.data.pieces[kind].cost
	for item in cost:
		if count(id, item) + int(cost[item]) > stack(p):
			event.emit(id, "You cannot carry the materials.")
			return false
	building.remove(spot.base, key)
	for item in cost:
		p.inventory[item] = count(id, item) + int(cost[item])
	return true


func _repair(id: int, p: Dictionary, part: String) -> bool:
	if not items.repairs.has(part) or repaired.has(part):
		return false
	var info: Dictionary = items.repairs[part]
	if p.pos.distance_to(ship_pos) > float(rules.ship_range_m) or not _can_pay(p, info.cost):
		return false
	_pay(p, info.cost)
	repaired[part] = true
	event.emit(id, "%s repaired." % info.name)
	return true


func _drink(id: int, p: Dictionary) -> bool:
	if p.water >= float(rules.max_water):
		return false
	if planet.near_water(p.pos.normalized(), float(rules.reach_m)):
		p.water = float(rules.max_water)
	elif p.flask > 0:
		p.flask -= 1
		p.water = minf(float(rules.max_water), p.water + float(rules.drink_restore))
	else:
		return false
	p.water_grace = float(rules.water_grace_s)
	event.emit(id, "You drank water.")
	return true


func _eat(id: int, p: Dictionary) -> bool:
	if p.food >= float(rules.max_food):
		return false
	for food in FOODS:
		if int(p.inventory.get(food[0], 0)) > 0:
			_pay(p, {food[0]: 1})
			p.food = minf(float(rules.max_food), p.food + skills.value(p, "food", float(rules[food[1]])))
			var wet := skills.value(p, "food_water", 0.0)
			if food[0] == "fish_stew":
				wet += float(rules.stew_water)
			p.water = minf(float(rules.max_water), p.water + wet)
			p.food_grace = float(rules.food_grace_s)
			event.emit(id, "You ate %s." % food[2])
			return true
	return false


func pack_near(pos: DVec3) -> int:
	for i in packs.size():
		if packs[i].pos.distance_to(pos) <= float(rules.reach_m):
			return i
	return -1


func _take_pack(id: int, p: Dictionary) -> bool:
	var i := pack_near(p.pos)
	if i < 0 or p.in_ship:
		return false
	var left: Dictionary = packs[i].inventory
	for item in left.keys():
		var room := stack(p) - count(id, item)
		var taken := mini(room, int(left[item]))
		if taken > 0:
			_give(p, item, taken)
			left[item] = int(left[item]) - taken
		if left[item] <= 0:
			left.erase(item)
	if left.is_empty():
		packs.remove_at(i)
	event.emit(id, "You took your pack.")
	return true


## Take down the closest camp object and get all its materials back.
func _remove(id: int, p: Dictionary) -> bool:
	for i in buildings.size():
		if buildings[i].pos.distance_to(p.pos) <= float(rules.reach_m):
			var info: Dictionary = items.buildings[buildings[i].kind]
			for item in info.cost:
				if count(id, item) + int(info.cost[item]) > stack(p):
					event.emit(id, "You cannot carry the materials.")
					return false
			for item in info.cost:
				_give(p, item, int(info.cost[item]))
			buildings.remove_at(i)
			event.emit(id, "Removed: %s." % info.name)
			return true
	return false


## The weather where a player is: "clear", "rain" or "storm".
func weather_of(p: Dictionary) -> String:
	return "clear" if p.in_ship else weather.kind(int(p.region), clock)


## Nights and storms are cold away from a fire or a tent.
func _is_warm(p: Dictionary) -> bool:
	if p.in_ship or (not is_night_at(p.pos) and weather_of(p) != "storm"):
		return true
	for b in buildings:
		if (b.kind == "campfire" and b.pos.distance_to(p.pos) <= float(rules.campfire_warm_m)) \
				or (b.kind == "tent" and b.pos.distance_to(p.pos) <= float(rules.tent_warm_m)):
			return true
	return village.centre != null and village.centre.distance_to(p.pos) <= float(village.data.warm_m)


## The closest beacon that is farther than `beyond` metres, or null.
func nearest_beacon(from: DVec3, beyond: float) -> DVec3:
	var best: DVec3 = null
	var far := INF
	for b in buildings:
		var d: float = b.pos.distance_to(from)
		if b.kind == "beacon" and d > beyond and d < far:
			far = d
			best = b.pos
	return best


## Where the animals of a species are now.
func positions(species: String) -> Array:
	match species:
		"hopper":
			return hoppers.herd.map(func(h: Dictionary) -> DVec3: return h.pos)
		"skitter":
			return skitters.pack.map(func(s: Dictionary) -> DVec3: return s.pos)
		"orrun":
			return [creature.pos]
		"swimmer":
			return [swimmer.pos(clock)] if swimmer.lives() else []
		_:
			if species == wildlife.id_of(wildlife.kind):
				return wildlife.herd.map(func(h: Dictionary) -> DVec3: return h.pos)
	return []


## Distance to the closest animal of a species. INF when there is none.
func distance_to_species(species: String, from: DVec3) -> float:
	var best := INF
	match species:
		"hopper":
			for h in hoppers.herd:
				best = minf(best, h.pos.distance_to(from))
		"skitter":
			for s in skitters.pack:
				best = minf(best, s.pos.distance_to(from))
		"orrun":
			# From the side of the body, not from its middle.
			best = maxf(0.0, creature.pos.distance_to(from) - float(creature_config.length_m) * 0.5)
		"swimmer":
			if swimmer.lives():
				best = maxf(0.0, swimmer.pos(clock).distance_to(from) - float(swimmer.config.length_m) * 0.5)
		_:
			for at: DVec3 in positions(species):
				best = minf(best, at.distance_to(from))
	return best


## The species a player can help now, or "".
func helpable(id: int) -> String:
	var p: Dictionary = players[id]
	for species: String in study.data.species:
		var info: Dictionary = study.data.species[species]
		if not study.watched(p, species) or Study.friend(p, species) \
				or count(id, info.food) < int(info.amount):
			continue
		if species == "orrun":
			if p.riding and creature.to_local(p.pos).z < -float(creature_config.deck_half_length_m) * 0.6:
				return species
		elif not p.riding and distance_to_species(species, p.pos) <= float(study.data.help_m):
			return species
	return ""


func can_comb(id: int) -> bool:
	var p: Dictionary = players[id]
	return Study.friend(p, "hopper") and float(combed.get(id, 0.0)) <= clock \
			and hoppers.nearest(p.pos, float(study.data.help_m)) >= 0


## True when the player can put a line in the water.
func can_fish(id: int) -> bool:
	var p: Dictionary = players[id]
	return count(id, "rod") > 0 and not p.in_ship and not p.riding and not p.mounted \
			and not is_diving(p) and planet.near_water(p.pos.normalized(), float(rules.reach_m))


## Cast the line, or pull it in. A pull just after the bite catches a fish.
func _fish(id: int, p: Dictionary) -> bool:
	if not can_fish(id):
		return false
	if p.bite_at == 0.0:
		var wait := float(hash([planet.seed_value, id, int(clock * 10.0)]) % 1000) / 1000.0
		p.bite_at = clock + lerpf(float(rules.bite_min_s), float(rules.bite_max_s), wait)
		event.emit(id, "You cast the line. Wait for a bite.")
		return true
	var late: float = clock - p.bite_at
	p.bite_at = 0.0
	if late < 0.0:
		event.emit(id, "Too early. The fish swims away.")
	elif not _give(p, "fish", 1):
		event.emit(id, "You cannot carry more fish.")
	else:
		event.emit(id, "You caught a fish.")
		_count_week(id, p, "fish", 1)
		_learn_by(id, p, "harvest", "harvest", "harvest:fish")
	return true


func _tick_line(id: int, p: Dictionary, dt: float) -> void:
	if p.bite_at == 0.0:
		return
	if not can_fish(id):
		p.bite_at = 0.0
		return
	if clock - dt < p.bite_at and clock >= p.bite_at:
		event.emit(id, "A bite! Pull now.")
	elif clock > p.bite_at + float(rules.bite_window_s):
		p.bite_at = 0.0
		event.emit(id, "The fish got away.")


func _strike(id: int, p: Dictionary) -> bool:
	if p.in_ship or p.riding or not wreck.in_strike(p.pos, clock):
		return false
	if count(id, "cutter") == 0:
		event.emit(id, "You need a cutter to strike.")
		return false
	if wreck.strike(clock, float(planet.config.day_length_s)):
		event.emit(id, "The guard shuts down. The cargo is open.")
	else:
		event.emit(id, "You hit the guard. %d more." % wreck.guard_health)
	return true


## Has this player emptied a crate?
func has_looted(p: Dictionary, crate: int) -> bool:
	return p.looted.has(crate) or p.looted.has(float(crate))


## Put a module into the Lark. The player stands beside it.
func _fit(id: int, p: Dictionary, module: String) -> bool:
	if not items.modules.has(module) or modules.has(module):
		return false
	if p.in_ship or p.pos.distance_to(ship_pos) > float(rules.ship_range_m):
		event.emit(id, "Stand beside the Lark to fit a module.")
		return false
	var info: Dictionary = items.modules[module]
	if not _can_pay(p, info.cost):
		return false
	_pay(p, info.cost)
	modules.append(module)
	event.emit(id, "%s fitted: %s." % [info.name, info.about])
	return true


## The flight numbers of data/flight.json, with what the modules change.
func ship_flight() -> Dictionary:
	var faster := 1.0
	for module: String in modules:
		faster *= float(items.modules[module].speed)
	if faster == 1.0:
		return flight_config
	var out := flight_config.duplicate()
	for key in ["atmosphere_speed", "space_speed", "atmosphere_climb_speed", "space_climb_speed"]:
		out[key] = float(out[key]) * faster
	return out


## What a flight to `to` takes from the pack of the pilot.
func flight_price(to: String) -> Dictionary:
	return {} if modules.has("coil") else Galaxy.cost(world, to)


## Count toward the weekly goals, and give the reward of one that completes.
func _count_week(id: int, p: Dictionary, key: String, amount: int) -> void:
	for goal: Dictionary in weekly.count(p, week, key, amount):
		for item: String in goal.reward:
			# A full pack still gets the reward.
			p.inventory[item] = int(p.inventory.get(item, 0)) + int(goal.reward[item])
		event.emit(id, "Weekly goal done: %s. You get %s." % [goal.text, Village.list(goal.reward)])


## A pilot near the station can trade.
func at_station(id: int) -> bool:
	var p: Dictionary = players[id]
	return p.in_ship and p.pos.distance_to(station_pos) <= float(station_data.reach_m)


## Why an offer is not open to this player, or "".
func trade_problem(id: int, offer: int) -> String:
	var p: Dictionary = players[id]
	var o: Dictionary = station_data.offers[offer]
	for item: String in o.give:
		if count(id, item) < int(o.give[item]):
			return "not enough materials"
	for item: String in o.get:
		if count(id, item) + int(o.get[item]) > stack(p):
			return "your pack is full"
	return ""


func _trade(id: int, p: Dictionary, offer: int) -> bool:
	if offer < 0 or offer >= station_data.offers.size() or not at_station(id) \
			or trade_problem(id, offer) != "":
		return false
	var o: Dictionary = station_data.offers[offer]
	_pay(p, o.give)
	for item: String in o.get:
		_give(p, item, int(o.get[item]))
	event.emit(id, "You traded %s for %s." % [Village.list(o.give), Village.list(o.get)])
	return true


func _loot(id: int, p: Dictionary, crate: int) -> bool:
	if crate < 0 or crate >= wreck.crates.size() or has_looted(p, crate) \
			or p.pos.distance_to(wreck.crates[crate]) > float(wreck.data.open_m):
		return false
	if wreck.awake(clock):
		event.emit(id, "The crate is locked. The guard holds the lock.")
		return false
	var cargo: Dictionary = wreck.data.crates[crate]
	for item: String in cargo:
		if count(id, item) + int(cargo[item]) > stack(p):
			event.emit(id, "Your pack is too full for this cargo.")
			return false
	for item: String in cargo:
		_give(p, item, int(cargo[item]))
	p.looted.append(crate)
	event.emit(id, "You found %s." % Village.list(cargo))
	return true


func _tick_wreck(dt: float) -> void:
	var people: Array = []
	for id in players:
		if not players[id].in_ship and not players[id].riding:
			people.append({"id": id, "pos": players[id].pos})
	var hit := wreck.tick(dt, clock, people)
	if hit != 0:
		players[hit].health = maxf(0.0, players[hit].health - float(wreck.data.guard.damage))
		event.emit(hit, "The guard hit you.")


## Give a person what they ask for, or hear what it is.
func _talk(id: int, p: Dictionary, person: int) -> bool:
	if person < 0 or person >= village.places.size() \
			or p.pos.distance_to(village.places[person]) > float(village.data.talk_m):
		return false
	var who: Dictionary = village.data.people[person]
	var task := village.task(p, person)
	if task.is_empty():
		event.emit(id, "%s: %s" % [who.name, who.done])
		return true
	for item: String in task.want:
		if count(id, item) < int(task.want[item]):
			event.emit(id, "%s: %s Bring me %s." % [who.name, task.say, Village.list(task.want)])
			return true
	for item: String in task.give:
		if count(id, item) + int(task.give[item]) > stack(p):
			event.emit(id, "%s: Your pack is too full for my gift." % who.name)
			return true
	_pay(p, task.want)
	for item: String in task.give:
		_give(p, item, int(task.give[item]))
	p.quests[str(person)] = int(p.quests.get(str(person), 0)) + 1
	event.emit(id, "%s gave you %s." % [who.name, Village.list(task.give)])
	return true


## The repaired ship can leave from above the air.
func can_travel(id: int) -> bool:
	var p: Dictionary = players[id]
	return p.in_ship and repaired.size() == items.repairs.size() \
			and planet.altitude(p.pos) >= float(flight_config.star_map_height_m)


## Take what a flight to `to` uses. False when the pack does not have it.
func pay_flight(id: int, to: String) -> bool:
	var price := flight_price(to)
	if not can_travel(id) or to == world or not Galaxy.exists(to) or not _can_pay(players[id], price):
		return false
	if to == Galaxy.rare_world() and not Galaxy.rare_open(players[id].garden):
		return false
	_pay(players[id], price)
	return true


## A young animal of a friendly kind can come with a player.
func can_adopt(id: int) -> bool:
	var p: Dictionary = players[id]
	var here := wildlife.kind
	return here >= 0 and int(p.companion) != here and not p.in_ship and not p.riding \
			and Study.friend(p, wildlife.id_of(here)) \
			and distance_to_species(wildlife.id_of(here), p.pos) <= float(study.data.help_m)


func _adopt(id: int, p: Dictionary) -> bool:
	if not can_adopt(id):
		return false
	p.companion = wildlife.kind
	event.emit(id, "A young %s comes with you. It searches for ore." \
			% wildlife.species[wildlife.kind].name)
	p.seek = "ferrite"
	return true


func _read(id: int, p: Dictionary, beacon: int) -> bool:
	if beacon < 0 or beacon >= story.places.size() \
			or p.pos.distance_to(story.places[beacon]) > float(story.data.read_m):
		return false
	if not p.logs.has(beacon) and not p.logs.has(float(beacon)):
		p.logs.append(beacon)
		event.emit(id, "%s. It is in your tasks now." % story.data.beacons[beacon].title)
	# A stone of a far world counts for the Long Garden, on every world.
	if world != Travel.HOME and not p.garden.has(world):
		var was_open := Galaxy.rare_open(p.garden)
		p.garden.append(world)
		_give(p, "ship_part", 1)
		event.emit(id, "A ship part lies at the foot of the stone.")
		if not was_open and Galaxy.rare_open(p.garden):
			event.emit(id, "A new star is on your star map: the dead star.")
	return true


## A friend of the herd can ride an animal of it.
func can_mount(id: int) -> bool:
	var p: Dictionary = players[id]
	return Study.friend(p, "hopper") and not p.mounted and not p.in_ship and not p.riding \
			and hoppers.nearest(p.pos, float(study.data.help_m)) >= 0


func _mount(id: int, p: Dictionary) -> bool:
	if not can_mount(id):
		return false
	# The animal under a rider is not part of the herd until they get off.
	hoppers.herd.remove_at(hoppers.nearest(p.pos, float(study.data.help_m)))
	p.mounted = true
	event.emit(id, "You ride the ridgehopper.")
	return true


func _dismount(p: Dictionary) -> bool:
	if not p.mounted:
		return false
	p.mounted = false
	hoppers.take_back(p.pos)
	return true


func _scan(id: int, p: Dictionary, species: String) -> bool:
	if not study.data.species.has(species) or Study.seen(p, species) \
			or distance_to_species(species, p.pos) > float(study.data.scan_m):
		return false
	Study.entry(p, species).seen = true
	_count_week(id, p, "scan", 1)
	event.emit(id, "Scanned: %s. Stay near it and watch." % study.data.species[species].name)
	return true


func _help(id: int, p: Dictionary, species: String) -> bool:
	if species == "" or species != helpable(id):
		return false
	var info: Dictionary = study.data.species[species]
	_pay(p, {info.food: int(info.amount)})
	_befriend(id, p, species)
	return true


func _befriend(id: int, p: Dictionary, species: String) -> void:
	var info: Dictionary = study.data.species[species]
	Study.entry(p, species).friend = true
	event.emit(id, "The %s trusts you. %s" % [info.name, info.friend])


func _comb(id: int, p: Dictionary) -> bool:
	if not can_comb(id):
		return false
	p.inventory["fiber"] = mini(stack(p), count(id, "fiber") + int(hoppers.config.wool))
	combed[id] = clock + float(planet.config.day_length_s)
	event.emit(id, "You combed %d fiber from the ridgehopper." % int(hoppers.config.wool))
	return true


## The wild animals have their own list of who they fear.
func _tick_wildlife(dt: float) -> void:
	var people: Array = []
	for id in players:
		var p: Dictionary = players[id]
		if p.in_ship:
			continue
		var friends: Array = []
		for i in wildlife.species.size():
			if Study.friend(p, wildlife.id_of(i)):
				friends.append(i)
		var here := wildlife.id_of(wildlife.kind)
		people.append({"pos": p.pos, "running": p.sprinting and not p.mounted,
				"calm": study.watched(p, here) or wildlife.kind in friends, "friends": friends})
	wildlife.tick(dt, is_night_at(people[0].pos), people)


func _tick_study(dt: float) -> void:
	for id in players:
		var p: Dictionary = players[id]
		if p.in_ship or p.sprinting:
			continue
		for species: String in study.data.species:
			if distance_to_species(species, p.pos) <= float(study.data.watch_m) \
					and study.watch(p, species, dt):
				var info: Dictionary = study.data.species[species]
				event.emit(id, "You know the %s now. %s" % [info.name, info.watched])


func _tick_fauna(dt: float) -> void:
	var people: Array = []
	for id in players:
		var p: Dictionary = players[id]
		if not p.in_ship:
			people.append({"pos": p.pos, "running": p.sprinting and not p.mounted,
					"calm": study.watched(p, "hopper")})
	if not people.is_empty():
		hoppers.tick(dt, is_night_at(people[0].pos), people)
		_tick_wildlife(dt)
	_tick_study(dt)
	var targets := {}
	for id in players:
		if not players[id].in_ship and not players[id].riding and is_night_at(players[id].pos) \
				and not Study.friend(players[id], "skitter"):
			targets[id] = players[id].pos
	var fires: Array = []
	for b in buildings:
		if b.kind == "campfire":
			fires.append(b.pos)
	for id in skitters.tick(dt, not targets.is_empty(), targets, fires):
		players[id].health -= float(skitters.config.bite_damage)
		event.emit(id, "A skitter bit you.")


func ripe_pods() -> int:
	var n := 0
	for t in pods_ready:
		n += 1 if t <= clock else 0
	return n


func _pick_pod(id: int, p: Dictionary) -> bool:
	if not p.riding:
		return false
	for i in pods_ready.size():
		if pods_ready[i] <= clock and _give(p, "skyseed", 1):
			pods_ready[i] = clock + float(planet.config.day_length_s)
			event.emit(id, "+1 skyseed")
			return true
	return false


func tick(dt: float) -> void:
	clock += dt
	var sprinting := 0
	for id in players:
		if players[id].riding and players[id].sprinting and not Study.friend(players[id], "orrun"):
			sprinting += 1
	_tick_burr(dt)
	creature.tick(dt, is_night_at(creature.pos), sprinting, _jumps)
	_jumps = 0
	_tick_fauna(dt)
	_tick_wreck(dt)
	for id in players:
		_tick_player(id, players[id], dt)


func has_burr() -> bool:
	return clock >= burr_ready


## Which job a rider stands at: "cut", "calm" or "".
func burr_spot(id: int) -> String:
	var p: Dictionary = players[id]
	if not p.riding or not has_burr():
		return ""
	var task: Dictionary = creature_config.task
	var at := creature.to_local(p.pos)
	for spot in ["cut", "calm"]:
		if Vector2(at.x, at.z - float(task[spot + "_z"])).length() <= float(task.spot_m):
			return spot
	return ""


func _tick_burr(dt: float) -> void:
	var task: Dictionary = creature_config.task
	var cutters: Array = []
	var calmers: Array = []
	for id in players:
		if not players[id].working:
			continue
		var spot := burr_spot(id)
		if spot == "cut" and count(id, "cutter") > 0:
			cutters.append(id)
		elif spot == "calm":
			calmers.append(id)
	if cutters.is_empty() or calmers.is_empty():
		burr_progress = maxf(0.0, burr_progress - dt)
		# Nobody calms it, so the cut hurts and the Orrun shakes soon.
		if not cutters.is_empty() and creature.shake_left == 0.0:
			creature.stress = minf(100.0, creature.stress + float(task.cut_stress_per_s) * dt)
		return
	# A calm head keeps the whole beast calm.
	creature.stress = 0.0
	burr_progress += dt
	if burr_progress < float(task.seconds):
		return
	burr_progress = 0.0
	burr_ready = clock + float(planet.config.day_length_s)
	for id in cutters + calmers:
		var p: Dictionary = players[id]
		p.inventory["skyseed"] = mini(stack(p), count(id, "skyseed") + int(task.skyseeds))
		var level := skills.gain(p, "wayfaring", int(task.xp), "burr", clock)
		event.emit(id, "The %s is free of the burr. It drops %d skyseeds for you.%s" % [
				creature_config.name, int(task.skyseeds),
				" Wayfaring level %d." % level if level > 0 else ""])
		if not Study.friend(p, "orrun"):
			Study.entry(p, "orrun").seen = true
			Study.entry(p, "orrun").watch = float(study.data.watch_s)
			_befriend(id, p, "orrun")


func _tick_player(id: int, p: Dictionary, dt: float) -> void:
	var thirst := float(weather.season(clock).water_drain)
	if weather_of(p) != "clear":
		# The rain goes into your mouth.
		thirst *= float(weather.data.rain_water_drain)
	_tick_need(p, "water", "water_grace", float(rules.water_drain_per_s) * thirst, dt)
	_tick_need(p, "food", "food_grace", float(rules.food_drain_per_s), dt)
	var starving: bool = p.water <= 0.0 or p.food <= 0.0
	if starving and p.health > float(rules.needs_health_floor):
		p.health = maxf(float(rules.needs_health_floor), p.health - float(rules.needs_damage_per_s) * dt)
	elif not starving and p.health > 0.0 and p.water > float(rules.regen_min_need) \
			and p.food > float(rules.regen_min_need):
		p.health = minf(float(rules.max_health), p.health + float(rules.regen_per_s) * dt)

	_tick_air(id, p, dt)
	_tick_line(id, p, dt)
	p.cold = not _is_warm(p)
	_see_place(id, p)
	_see_region(id, p)
	var cost := 0.0
	if p.sprinting:
		cost += skills.value(p, "sprint_cost", float(rules.sprint_cost_per_s))
	if p.climbing:
		cost += skills.value(p, "climb_cost", float(rules.climb_cost_per_s))
	if p.riding and creature.shake_left > 0.0:
		cost += float(creature_config.shake_drain_per_s)
	var limit := float(rules.max_stamina) * (0.5 if starving else 1.0)
	if cost > 0.0:
		p.stamina = maxf(0.0, p.stamina - cost * dt)
		p.rest = 0.0
	else:
		p.rest += dt
		if p.rest >= float(rules.stamina_regen_delay_s):
			var rate := float(rules.stamina_regen_per_s)
			if p.cold:
				rate *= float(rules.cold_stamina_factor)
			p.stamina = minf(limit, p.stamina + rate * dt)

	if p.in_ship and not p.reached_orbit \
			and planet.altitude(p.pos) >= float(flight_config.star_map_height_m):
		p.reached_orbit = true
		event.emit(id, "Orbit reached. Press E for the star map.")
	if p.health <= 0.0:
		if not p.inventory.is_empty():
			packs.append({"pos": planet.surface_point(p.pos.normalized()), "inventory": p.inventory})
			p.inventory = {}
		_dismount(p)
		p.warps += 1
		p.health = float(rules.max_health)
		p.air = float(rules.air_s)
		p.water = float(rules.max_water) * 0.6
		p.food = float(rules.max_food) * 0.6
		p.pos = start_position()
		p.in_ship = false
		p.riding = false
		p.deaths += 1
		event.emit(id, "You collapsed. You woke up at your camp. Your pack is where you fell.")


func _tick_need(p: Dictionary, need: String, grace: String, drain: float, dt: float) -> void:
	if p[grace] > 0.0:
		p[grace] = maxf(0.0, p[grace] - dt)
	else:
		p[need] = maxf(0.0, p[need] - drain * dt)


## True when the head of the player is under the sea.
func is_diving(p: Dictionary) -> bool:
	return not p.in_ship and p.pos.length() - planet.radius < -float(rules.head_under_m)


func _tick_air(id: int, p: Dictionary, dt: float) -> void:
	if not is_diving(p):
		p.air = minf(float(rules.air_s), p.air + float(rules.air_refill_per_s) * dt)
		return
	if Study.friend(p, "swimmer") and distance_to_species("swimmer", p.pos) <= float(swimmer.config.air_m):
		p.air = float(rules.air_s)
		return
	var before: float = p.air
	p.air = maxf(0.0, p.air - dt)
	if before > 10.0 and p.air <= 10.0:
		event.emit(id, "Air is low. Swim up.")
	if p.air <= 0.0:
		p.health = maxf(0.0, p.health - float(rules.drown_damage_per_s) * dt)


## The next goal of the Stage 1 chain, as text for the HUD.
func objective(id: int) -> String:
	var p: Dictionary = players[id]
	var built := {}
	for b in buildings:
		built[b.kind] = true
	if not story.places.is_empty() and world != Travel.HOME and story.next_unread(p) >= 0:
		return "You are on %s. A stone of the Long Garden shows a gold light." % planet.config.name
	if world != Travel.HOME:
		return "You are on %s. For the star map, climb to 2000 m in the Lark and press E." % planet.config.name
	if p.reached_orbit and repaired.size() == items.repairs.size():
		return "Fly to other worlds: climb to 2000 m in the Lark and press E."
	if p.reached_orbit:
		return "You reached orbit. Stage 1 is complete."
	if repaired.size() == items.repairs.size():
		return "Board the Lark ({use}) and climb to 2000 m."
	if count(id, "cutter") == 0:
		return "Make a cutter: %s. Then press {inventory}." % _need(id, items.recipes.cutter.cost)
	for kind: String in ["campfire", "workbench", "smelter"]:
		if built.has(kind) or (kind == "smelter" and repaired.has("hull")):
			continue
		var cost: Dictionary = items.buildings[kind].cost
		var title := String(items.buildings[kind].name).to_lower()
		if _can_pay(p, cost):
			return "Press {build} and build a %s. You have the materials." % title
		return "Build a %s ({build}): %s." % [title, _need(id, cost)]
	if not repaired.has("hull"):
		return _repair_goal(id, "hull", "ferrite_plate")
	if not repaired.has("engines"):
		return _repair_goal(id, "engines", "fuel_cell")
	return "Climb an Orrun leg (hold {use}), pick skyseeds (%d/%d), then repair the Lark." % [
			mini(count(id, "skyseed"), int(items.repairs.lift_core.cost.skyseed)),
			int(items.repairs.lift_core.cost.skyseed)]


## "stone 1/3, fiber 0/4", and where to find the first thing that is missing.
func _need(id: int, cost: Dictionary) -> String:
	var parts: Array = []
	var hint := ""
	for item: String in cost:
		var have := count(id, item)
		var want := int(cost[item])
		parts.append("%s %d/%d" % [item.replace("_", " "), mini(have, want), want])
		if hint == "" and have < want and items.found.has(item):
			hint = ". Look for %s" % items.found[item]
	return ", ".join(parts) + hint


func _repair_goal(id: int, part: String, item: String) -> String:
	var want := int(items.repairs[part].cost[item])
	var have := count(id, item)
	if have >= want:
		return "Take %d %ss to the Lark and press {use} to repair the %s." % [
				want, item.replace("_", " "), part]
	var recipe: Dictionary = items.recipes[item]
	return "%ss %d/%d. Make them near the %s ({inventory}). Each needs %s." % [
			String(recipe.name), have, want, recipe.station, Village.list(recipe.cost)]


## Plain-data copy of the shared state, for sending to other players.
func snapshot(for_save: bool = false) -> Dictionary:
	var list := {}
	for id in players:
		var p: Dictionary = players[id].duplicate(true)
		p.pos = players[id].pos.to_array()
		# Who a player is, and what they did, stays with the host.
		if not for_save:
			for key in ["token", "recent", "places"]:
				p.erase(key)
		list[id] = p
	var built: Array = []
	for b in buildings:
		built.append([b.kind, b.pos.to_array()])
	var dropped: Array = []
	for pack in packs:
		dropped.append([pack.pos.to_array(), pack.inventory.duplicate()])
	return {"world": world, "burr": [burr_progress, burr_ready], "building": building.snapshot(), "packs": dropped, "skitters": skitters.snapshot(), "hoppers": hoppers.snapshot(), "wildlife": wildlife.herd_snapshot(), "wreck": wreck.snapshot(), "combed": combed.duplicate(), "clock": clock, "players": list, "harvested": harvested.duplicate(), "buildings": built,
		"repaired": repaired.duplicate(), "week": week, "modules": modules.duplicate(), "pods": pods_ready.duplicate(), "ship": ship_pos.to_array(),
		"creature": creature.snapshot()}


## The parts that change every frame. Small enough for one network packet.
func motion_snapshot() -> Dictionary:
	var where := {}
	for id in players:
		var p: Dictionary = players[id]
		where[id] = [p.pos.to_array(), p.face, p.gliding, p.climbing, p.riding]
	return {"world": world, "clock": clock, "burr": burr_progress, "creature": creature.snapshot(), "skitters": skitters.snapshot(),
			"hoppers": hoppers.snapshot(), "wildlife": wildlife.herd_snapshot(), "wreck": wreck.snapshot(),
		"players": where}


func apply_motion(s: Dictionary, own_id: int) -> void:
	clock = s.clock
	burr_progress = s.burr
	for id in s.players:
		if id != own_id and players.has(id):
			var m: Array = s.players[id]
			players[id].pos = DVec3.from_array(m[0])
			players[id].face = m[1]
			players[id].gliding = m[2]
			players[id].climbing = m[3]
			players[id].riding = m[4]
	creature.apply_snapshot(s.creature, is_night_at(creature.pos))
	skitters.apply_snapshot(s.skitters)
	hoppers.apply_snapshot(s.hoppers)
	wildlife.apply_herd(s.wildlife)
	wreck.apply(s.wreck)


## Apply the host's state on a client. The client keeps its own motion.
func apply_snapshot(s: Dictionary, own_id: int) -> void:
	clock = s.clock
	var next := {}
	for id in s.players:
		var p: Dictionary = s.players[id].duplicate(true)
		p.pos = DVec3.from_array(p.pos)
		for key: String in ["xp", "talents", "recent", "places", "glided", "working", "study", "region", "found", "token", "number", "mounted", "logs", "air", "companion", "seek", "quests", "looted", "bite_at", "garden", "weekly"]:
			if not p.has(key):
				p[key] = {"xp": {}, "talents": [], "recent": {}, "places": {}, "glided": 0.0, "working": false, "study": {}, "region": 0, "found": [],
						"token": "", "number": id if id <= 4 else 2, "mounted": false, "logs": [], "air": float(rules.air_s), "companion": -1, "seek": "ferrite", "quests": {}, "looted": [], "bite_at": 0.0, "garden": [], "weekly": {}}[key]
		if id == own_id and players.has(id) and p.warps == players[id].warps:
			for key in ["pos", "face", "gliding", "sprinting", "climbing", "riding", "working"]:
				p[key] = players[id][key]
		next[id] = p
	players = next
	harvested = s.harvested.duplicate()
	building.apply(s.get("building", {}))
	var burr: Array = s.get("burr", [0.0, 0.0])
	burr_progress = burr[0]
	burr_ready = burr[1]
	buildings.clear()
	for b in s.buildings:
		buildings.append({"kind": b[0], "pos": DVec3.from_array(b[1])})
	repaired = s.repaired.duplicate()
	modules = s.get("modules", []).duplicate()
	week = int(s.get("week", week))
	pods_ready.assign(s.pods)
	# A pilot keeps the ship where they fly it.
	var flying: bool = players.has(own_id) and players[own_id].in_ship
	if not flying:
		ship_pos = DVec3.from_array(s.ship)
	packs.clear()
	for d in s.packs:
		packs.append({"pos": DVec3.from_array(d[0]), "inventory": d[1].duplicate()})
	skitters.apply_snapshot(s.skitters)
	hoppers.apply_snapshot(s.get("hoppers", []))
	wildlife.apply_herd(s.get("wildlife", []))
	wreck.apply(s.get("wreck", []))
	combed = {}
	var saved: Dictionary = s.get("combed", {})
	for key in saved:
		combed[int(key)] = saved[key]
	creature.apply_snapshot(s.creature, is_night_at(creature.pos))
