extends Node3D
## Wires the game logic to the views, handles input, the floating origin and
## the sky. Command line (after "--"): --host, --join=ADDRESS, --shots=DIR, --bench, --new,
## --no-menu.

const REBASE_DISTANCE := 500.0
const FOG_DENSITY := 0.00045
## Fog halves about every 170 m of height, so the land shows from the air.
const FOG_HEIGHT_M := 250.0
## Right stick turn speed, in radians per second.
const PAD_LOOK := 2.6

## Set before the scene loads again, so that a new game starts without the menu.
## Why the last co-op game ended. It survives the reload of the scene.
static var lost_message := ""
static var skip_menu := false
## Set during a flight to another world: {"world", "bag"}.
static var arriving: Dictionary = {}
## A client that follows the host to another world: {"address", "world"}.
static var rejoin: Dictionary = {}
## The save file of the home world. `save_path` is the file of this world.
var base_save := ""

var sim: GameSim
var net := NetSession.new()
var planet_view := PlanetView.new()
var creature_view := CreatureView.new()
var fish_view := FishView.new()
var hopper_view := HopperView.new()
var wild_view := WildView.new()
var rain_view := RainView.new()
var village_view := VillageView.new()
var wreck_view := WreckView.new()
var ruin_view := RuinView.new()
var photo := PhotoView.new()
var station_view := StationView.new()
var swimmer_view := SwimmerView.new()
var _finder: Finder
var landmark_view := LandmarkView.new()
var _slow_watch := SlowWatch.new()
var _herd_told := false
var ground_detail := GroundDetail.new()
var player := Player.new()
var ship_view := ShipView.new()
var building_view := BuildingView.new()
## Build mode, and the piece, level and turn chosen in it.
var build_mode := false
var _piece := 0
var _level := 0
var _turn := 0
var _skills_shown: Array = []
var remote_players := RemotePlayers.new()
var hud := Hud.new()
var soundscape := Soundscape.new()
var origin := DVec3.new()
var prompt := ""
## A tool or test can set this to drive the player instead of the keyboard.
var input_override: PlayerInput

var _sun := DirectionalLight3D.new()
var _moon := DirectionalLight3D.new()
## A weak second night light from the other side, so steep walls are not black.
var _fill := DirectionalLight3D.new()
var _env := Environment.new()
var _sky := ShaderMaterial.new()
var _mouse := Vector2.ZERO
var _pressed := {}
var _buildings: Array[Node3D] = []
## Empty when this run must not touch the player's save (tests and tools).
var save_path := ""
var _autosave := 0.0
var _elder := Node3D.new()
var _packs: Array[Node3D] = []
var _surveys: Array[Node3D] = []
var _skitters: Array[Node3D] = []
var _return_held := 0.0
var _loading: Label
var _leaving := false
var _loading_words := "Landing on %s..."
## Frames that the finished world has been drawn behind the loading cover.
var _shown_frames := 0
var settings := Settings.new()
var world_light := WorldLight.new()
var menu := GameMenu.new()
var tutorial := Tutorial.new()
## The last input came from a gamepad, so the screen names its buttons.
var pad := false
## Empty when this run must not change the settings file (tests and tools).
var settings_path := ""
var _was_at: DVec3


func _ready() -> void:
	var args := _user_args()
	Controls.setup()
	var tool_run := input_override != null or args.has("shots") or args.has("bench")
	if not tool_run and DisplayServer.get_name() != "headless":
		settings_path = Settings.DEFAULT_PATH
		settings.read(settings_path)
	var following := rejoin
	rejoin = {}
	if input_override == null and not args.has("shots") and not args.has("bench") \
			and following.is_empty() and not (args.has("join") and lost_message == ""):
		save_path = SaveGame.DEFAULT_PATH
	if save_path != "":
		base_save = save_path
	var world := Travel.HOME
	if base_save != "" and not args.has("new") and not args.has("host") and not args.has("join"):
		world = SaveGame.read_world(base_save)
	elif base_save != "" and args.has("new") and arriving.is_empty():
		SaveGame.forget_worlds(base_save)
	if not arriving.is_empty():
		world = arriving.world
	if not following.is_empty():
		world = following.world
	sim = GameSim.create(world)
	if base_save != "":
		save_path = SaveGame.world_path(base_save, world)
	net.sim = sim
	net.name = "Net"
	add_child(net)
	if DisplayServer.get_name() != "headless":
		net.identity = NetSession.stored_identity()
	if not following.is_empty():
		var err := net.join(following.address)
		if err != OK:
			push_error("Cannot join: %s" % error_string(err))
	elif args.has("host") or arriving.get("host", false):
		var err := net.host()
		if err != OK:
			push_error("Cannot host: %s" % error_string(err))
	elif args.has("join") and lost_message == "":
		var err := net.join(args.join if args.join != "" else "127.0.0.1")
		if err != OK:
			push_error("Cannot join: %s" % error_string(err))
	net.lost.connect(_on_host_lost)
	net.moved.connect(_on_host_moved)
	sim.add_player(net.local_id())
	sim.event.connect(func(id: int, text: String) -> void:
		if id == net.local_id():
			hud.show_message(text))
	_setup_sky()
	origin = sim.start_position()
	planet_view.setup(sim)
	planet_view.origin = origin
	add_child(planet_view)
	ground_detail.setup(sim.planet)
	ground_detail.origin = origin
	ground_detail.clear = [[sim.ship_pos, 5.0]]
	add_child(ground_detail)
	creature_view.setup(sim)
	add_child(creature_view)
	fish_view.setup(sim.planet)
	add_child(fish_view)
	hopper_view.sim = sim
	add_child(hopper_view)
	wild_view.sim = sim
	add_child(wild_view)
	add_child(rain_view)
	village_view.setup(sim.village, origin)
	add_child(village_view)
	wreck_view.setup(sim, origin)
	add_child(wreck_view)
	if sim.world == Galaxy.rare_world():
		ruin_view.setup(sim.planet, sim.story.places[0], origin)
	add_child(ruin_view)
	add_child(photo)
	swimmer_view.setup(sim)
	add_child(swimmer_view)
	station_view.setup(sim.station_pos, origin)
	add_child(station_view)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	creature_view.foot_landed.connect(_on_foot_landed)
	ship_view.setup()
	add_child(ship_view)
	player.origin = origin
	player.setup(sim, net, creature_view)
	player.ground_cells = planet_view.ground_cells()
	add_child(player)
	building_view.building = sim.building
	add_child(building_view)
	remote_players.sim = sim
	remote_players.ground_cells = planet_view.ground_cells()
	add_child(remote_players)
	player.spawn(sim.players[net.local_id()].pos, sim.ship_pos)
	add_child(hud)
	soundscape.setup(sim, net, player, creature_view)
	add_child(soundscape)
	_setup_elder()
	landmark_view.setup(sim, origin)
	add_child(landmark_view)
	_setup_loading(not arriving.is_empty() or not following.is_empty())
	_setup_menu()
	var flew := not arriving.is_empty()
	var loaded := (flew or not args.has("new")) and load_game()
	if flew:
		sim.guests = arriving.get("guests", {})
		_arrive()
	menu.has_save = loaded
	if flew:
		hud.show_message("You are over %s." % sim.planet.config.name)
	elif not following.is_empty():
		hud.show_message("You arrived on %s with the crew." % sim.planet.config.name)
	elif loaded:
		hud.show_message("Game loaded.")
	else:
		hud.show_message("The Lark is down on %s. Three systems are broken." % sim.planet.config.name)
	if lost_message != "":
		hud.show_message(lost_message)
		lost_message = ""
	if args.has("shots"):
		var tour: Node = load("res://tools/tour.gd").new()
		tour.out_dir = args.shots
		add_child(tour)
	elif args.has("bench"):
		add_child(load("res://tools/bench.gd").new())
	elif DisplayServer.get_name() != "headless":
		if skip_menu or not following.is_empty() or args.has("no-menu") or args.has("join") \
				or args.has("host"):
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		else:
			menu.open("start")
		skip_menu = false
		_apply_settings()
	if loaded or flew or not following.is_empty() or settings.values.taught or tool_run:
		tutorial.step = Tutorial.STEPS.size()


## Put the player and the ship over the new world.
func _arrive() -> void:
	var id := net.local_id()
	Travel.arrive(sim, id, arriving.bag)
	arriving = {}
	var p: Dictionary = sim.players[id]
	origin = p.pos.copy()
	player.origin = origin
	planet_view.rebase(origin)
	ground_detail.rebase(origin)
	player.restore(p, {"heading": sim.spawn_dir.tangent().to_v3(), "pitch": -0.6,
			"ride": Vector3.ZERO, "mode": "ship"})
	save_game()


## Fly the ship to another world. The game loads that world. In co-op the
## host flies, and the whole crew goes.
func travel(to: String) -> void:
	if net.is_client():
		hud.show_message("Only the host can choose a world.")
		return
	if _leaving or not sim.pay_flight(net.local_id(), to):
		hud.show_message("You cannot fly there. Another star needs 1 fuel cell.")
		return
	arriving = {"world": to, "bag": Travel.pack(sim, net.local_id()), "host": net.active}
	if net.active:
		arriving.guests = _crew_bags()
	save_game()
	if base_save != "":
		SaveGame.write_world(base_save, to)
	skip_menu = true
	if net.active:
		# The clients must hear it before this world closes.
		_leaving = true
		net.fly(to)
		get_tree().create_timer(0.5).timeout.connect(get_tree().reload_current_scene)
	else:
		get_tree().reload_current_scene.call_deferred()


## What each crew member takes along, by their computer.
func _crew_bags() -> Dictionary:
	var out := {}
	for id: int in sim.players:
		var token: String = sim.players[id].get("token", "")
		if id != net.local_id() and token != "":
			out[token] = Travel.pack(sim, id).player
	return out


## The host is on another world. Load it, then join again.
func _on_host_moved(world: String) -> void:
	rejoin = {"address": net.address, "world": world}
	net.close()
	# The host needs a moment to close its old world.
	get_tree().create_timer(1.5).timeout.connect(get_tree().reload_current_scene)


## Go back to the own game. A client never saves the world of the host.
func _on_host_lost(reached: bool) -> void:
	lost_message = "The host left. This is your own game." if reached \
			else "Could not reach the host. This is your own game."
	get_tree().reload_current_scene.call_deferred()


func _setup_menu() -> void:
	menu.settings = settings
	menu.skill_rows = _skill_rows
	menu.creature_rows = _creature_rows
	menu.buildings = sim.items.buildings
	menu.pieces = sim.building.data.pieces
	menu.inventory_rows = _inventory_rows
	menu.task_rows = _task_rows
	menu.map_rows = _map_rows
	menu.station_rows = _station_rows
	menu.chosen.connect(_on_menu)
	menu.setting_changed.connect(func(key: String, value: Variant) -> void:
		settings.put(key, value)
		_apply_settings()
		if settings_path != "":
			settings.write(settings_path))
	add_child(menu)


## What the companion found, for the screen.
func _update_companion() -> void:
	if not sim.players.has(net.local_id()):
		return
	var p: Dictionary = sim.players[net.local_id()]
	wild_view.found = null
	hud.companion = ""
	if int(p.companion) < 0 or p.in_ship:
		return
	if _finder == null:
		_finder = Finder.new(sim.planet)
	var at: Variant = _finder.nearest(player.upos, p.seek, sim.is_harvested)
	var title: String = sim.wildlife.species[int(p.companion)].name
	if at == null:
		hud.companion = "Your %s smells no %s near." % [title, p.seek]
	else:
		wild_view.found = at
		hud.companion = "Your %s smells %s %s." % [title, p.seek, place_from_here(at)]


## The offers of the trade station, one button each.
func _station_rows() -> Array:
	var id := net.local_id()
	var rows: Array = [{"text": "You give the first things and get the second."}]
	for i in sim.station_data.offers.size():
		var offer: Dictionary = sim.station_data.offers[i]
		var why := sim.trade_problem(id, i)
		rows.append({"text": "%s  for  %s%s" % [Village.list(offer.give), Village.list(offer.get),
				"" if why == "" else " - " + why], "argument": str(i), "open": why == ""})
	return rows


## The star map: {"text"} for a system, and a button for each world.
func _map_rows() -> Array:
	var rows: Array = []
	var p: Dictionary = sim.players[net.local_id()]
	rows.append({"text": "You have %d fuel cells. A flight to another star uses 1." \
			% sim.count(net.local_id(), "fuel_cell")})
	if sim.modules.has("coil"):
		rows[0] = {"text": "The jump coil is fitted. A flight to another star is free."}
	for system: Dictionary in Galaxy.systems():
		if system.has("rare") and not Galaxy.rare_open(p.garden) and sim.world != Galaxy.rare_world():
			continue
		rows.append({"text": system.name if system.has("rare") else "The %s system" % system.name})
		for world: Dictionary in system.worlds:
			var price := sim.flight_price(world.id)
			var here: bool = world.id == sim.world
			var shape: String = Galaxy.config(world.id).get("shape", "")
			rows.append({"text": "%s%s%s" % [world.name, "" if shape == "" else ", " + shape,
					" (you are here)" if here
					else " (1 fuel cell)" if not price.is_empty() else ""],
					"argument": world.id, "open": not here \
							and (price.is_empty() or p.inventory.get("fuel_cell", 0) > 0)})
	return rows


## The lines of the skills page of the menu.
func _skill_rows() -> Array:
	var p: Dictionary = sim.players[net.local_id()]
	var rows: Array = []
	for discipline: String in sim.skills.data.disciplines:
		var level := sim.skills.level(p, discipline)
		rows.append({"text": "%s: level %d, %d of %d XP. Points: %d" % [
				sim.skills.data.disciplines[discipline], level, p.xp.get(discipline, 0),
				sim.skills.xp_total(level + 1), sim.skills.points(p, discipline)]})
		for talent: String in sim.skills.data.talents:
			var info: Dictionary = sim.skills.data.talents[talent]
			if info.of != discipline:
				continue
			var known: bool = talent in p.talents
			rows.append({"talent": talent, "open": sim.skills.problem(p, talent) == "",
					"text": "%s%s: %s" % ["[learned] " if known else "", info.name, info.text]})
	return rows


## Where the herd is from here, such as "90 m to your left". Empty without one.
func herd_place() -> String:
	if sim.hoppers.herd.is_empty():
		return ""
	return place_from_here(sim.hoppers.herd[0].pos)


## A distance and a side, such as "90 m to your left".
func place_from_here(at: DVec3) -> String:
	var to: Vector3 = at.sub(player.upos).to_v3()
	var up := player.up_vector()
	var flat := (to - up * to.dot(up)).normalized()
	var ahead := flat.dot(player.heading)
	var side := flat.dot(player.heading.cross(up))
	var where := "to your right" if side > 0.0 else "to your left"
	if absf(ahead) > absf(side):
		where = "ahead of you" if ahead > 0.0 else "behind you"
	return "%d m %s" % [int(to.length() / 5.0) * 5, where]


## Tell a new player once where the herd is.
func _point_to_herd() -> void:
	if _herd_told or menu.is_open() or player.mode != "walk" or Engine.get_physics_frames() < 600 \
			or not sim.players.has(net.local_id()) or Study.seen(sim.players[net.local_id()], "hopper") \
			or sim.distance_to_species("hopper", player.upos) > 140.0:
		return
	_herd_told = true
	hud.show_message("A herd grazes on the yellow ground, %s." % herd_place())


## The lines of the creature journal in the menu.
func _creature_rows() -> Array:
	var p: Dictionary = sim.players[net.local_id()]
	var rows: Array = []
	var home: DVec3 = sim.regions.landmarks[0]
	if not p.found.has(0.0):
		rows.append("Landmark: %s stands %d m from here." % [
				sim.regions.data.regions[0].landmark, int(home.distance_to(player.upos) / 10.0) * 10])
	rows.append("Landmarks found: %d of %d." % [p.found.size(), sim.regions.landmarks.size()])
	var unknown := 0
	var hints: Array = []
	for species: String in sim.study.data.species:
		var info: Dictionary = sim.study.data.species[species]
		if not Study.seen(p, species):
			# One line for all of them, below.
			# A world with no deep water has no swimmer to look for.
			if not species.contains("wild") and (species != "swimmer" or sim.swimmer.lives()):
				unknown += 1
				if species == "hopper" and herd_place() != "":
					hints.append("   A herd grazes on the yellow ground, %s." % herd_place())
				if species == "swimmer":
					hints.append("   Something large swims in deep water, %s." % place_from_here(sim.swimmer.pos(sim.clock)))
			continue
		rows.append("%s. %s" % [info.name, info.about])
		if species == "swimmer" and sim.swimmer.lives():
			rows.append("   It is %s." % place_from_here(sim.swimmer.pos(sim.clock)))
		if not sim.study.watched(p, species):
			rows.append("   Watch it: %d of %d s. Stay near and do not run." % [
					int(Study.entry(p, species).watch), int(sim.study.data.watch_s)])
			continue
		rows.append("   Known. %s" % info.watched)
		if Study.friend(p, species):
			rows.append("   Friend. %s" % info.friend)
		else:
			rows.append("   To help it: bring %d %s%s." % [info.amount, info.food,
					" to its head" if species == "orrun" else ""])
	if unknown > 0:
		rows.append("Unknown creatures: %d. Aim at one and press %s." % [
				unknown, Controls.label("study", pad)])
		rows.append_array(hints)
	var scanned := 0
	for i in sim.wildlife.species.size():
		scanned += 1 if Study.seen(p, sim.wildlife.id_of(i)) else 0
	rows.append("Wild animals scanned: %d of %d. Each region has its own kind." % [
			scanned, sim.wildlife.species.size()])
	return rows


## The lines of the inventory page: {"text"} for a line, and {"text",
## "command", "argument", "open"} for a button.
func _inventory_rows() -> Array:
	var id := net.local_id()
	var p: Dictionary = sim.players[id]
	var rows: Array = [{"text": "You carry:"}]
	for item: String in p.inventory:
		rows.append({"text": "   %s  %d" % [item.replace("_", " ").capitalize(), p.inventory[item]]})
	if p.inventory.is_empty():
		rows.append({"text": "   Nothing yet."})
	if GameSim.FOODS.any(func(food: Array) -> bool: return sim.count(id, food[0]) > 0):
		rows.append({"text": "Eat", "command": "eat", "argument": "",
				"open": p.food < float(sim.rules.max_food)})
	if p.flask > 0:
		rows.append({"text": "Drink from the flask (%d left)" % p.flask, "command": "drink",
				"argument": "", "open": p.water < float(sim.rules.max_water)})
	rows.append({"text": "Make:"})
	for recipe: String in sim.items.recipes:
		var info: Dictionary = sim.items.recipes[recipe]
		if info.cost.has("fish") and sim.count(id, "rod") == 0 and sim.count(id, "fish") == 0:
			continue
		var why := ""
		if recipe in ["cutter", "flask", "glider", "rod"] and sim.count(id, recipe) > 0:
			why = "you have one"
		elif not sim.has_station(info.station, p.pos):
			why = "stand near a %s" % info.station
		else:
			for item: String in info.cost:
				if sim.count(id, item) < int(info.cost[item]):
					why = "not enough materials"
		rows.append({"text": "%s  (%s)%s" % [info.name, GameMenu.cost_text(info),
				"" if why == "" else " - " + why],
				"command": "craft", "argument": recipe, "open": why == ""})
	if int(p.companion) >= 0:
		rows.append({"text": "Your companion, a young %s, searches for %s." % [
				sim.wildlife.species[int(p.companion)].name, p.seek]})
		for kind: String in GameSim.SEEK_KINDS:
			rows.append({"text": "Search for %s" % kind, "command": "seek", "argument": kind,
					"open": p.seek != kind})
		rows.append({"text": "Send it home", "command": "release", "argument": "", "open": true})
	rows.append({"text": "The Lark:"})
	for part: String in sim.items.repairs:
		var info: Dictionary = sim.items.repairs[part]
		rows.append({"text": "   %s: %s" % [info.name,
				"repaired" if sim.repaired.has(part) else "needs " + GameMenu.cost_text(info)]})
	var near_ship: bool = p.pos.distance_to(sim.ship_pos) <= float(sim.rules.ship_range_m)
	var show_modules: bool = sim.repaired.size() == sim.items.repairs.size() \
			or sim.count(id, "ship_part") > 0 or not sim.modules.is_empty()
	for module: String in sim.items.modules if show_modules else {}:
		var info: Dictionary = sim.items.modules[module]
		if sim.modules.has(module):
			rows.append({"text": "   %s: fitted" % info.name})
			continue
		var why := "" if near_ship else "stand near the Lark"
		for item: String in info.cost:
			if sim.count(id, item) < int(info.cost[item]):
				why = "not enough materials"
		rows.append({"text": "Fit %s  (%s)%s" % [info.name, GameMenu.cost_text(info),
				"" if why == "" else " - " + why], "command": "fit", "argument": module,
				"open": why == ""})
	return rows


## A client hears about its items a moment later, so watch for the change.
func _update_inventory_page() -> void:
	if menu.page != "inventory" or not sim.players.has(net.local_id()):
		return
	var rows := _inventory_rows()
	if rows != menu.shown_rows:
		menu.refresh_inventory()


## The lines of the task page. They come from the state of the game, so there is
## nothing more to save.
func _task_rows() -> Array:
	var id := net.local_id()
	var p: Dictionary = sim.players[id]
	var rows: Array = ["Now: %s" % Controls.fill(sim.objective(id), pad), ""]
	# A new player sees one goal and the beacons. The rest comes with the cutter.
	var started: bool = sim.count(id, "cutter") > 0 or not sim.repaired.is_empty() \
			or sim.world != Travel.HOME
	var next := sim.story.next_unread(p)
	if not started:
		rows.append("Make the cutter to see more tasks here.")
		rows.append("")
	if started and sim.village.centre != null:
		rows.append("The village %s: an orange light, %s." % [
				sim.village.data.name, place_from_here(sim.village.centre)])
		for i in sim.village.places.size():
			var who: Dictionary = sim.village.data.people[i]
			var task := sim.village.task(p, i)
			rows.append("   %s, the %s: %s" % [who.name, who.job,
					"nothing more" if task.is_empty() else "wants " + Village.list(task.want)])
		rows.append("")
	if started and sim.wreck.centre != null:
		rows.append("A wrecked cargo ship: a red light, %s. %d of %d crates opened." % [
				place_from_here(sim.wreck.centre), p.looted.size(), sim.wreck.crates.size()])
		rows.append("")
	if started:
		rows.append("Goals of this week:")
		for goal: Dictionary in sim.weekly.goals(sim.week):
			rows.append("   %s: %d of %d. Reward: %s." % [goal.text,
					Weekly.progress(p, sim.week, goal.key), goal.need, Village.list(goal.reward)])
		rows.append("")
	if sim.world != Travel.HOME or p.reached_orbit or not p.garden.is_empty():
		var stars := Galaxy.stars_read(p.garden)
		rows.append("The Long Garden: stones read under %d of %d stars." % [stars,
				int(GameData.load_json("galaxy").systems)])
		if p.garden.has(Galaxy.rare_world()):
			rows.append("   You are a Warden of the Long Garden.")
		elif Galaxy.rare_open(p.garden):
			rows.append("   The dead star is on your star map. Find the garden heart.")
	rows.append("%s: %d of %d read." % ["The survey beacons" if sim.world == Travel.HOME
			else "The stones of this world", p.logs.size(), sim.story.places.size()])
	if next >= 0:
		rows.append("   Next: a gold light, %s." % place_from_here(sim.story.places[next]))
	for i in sim.story.places.size():
		if p.logs.has(i) or p.logs.has(float(i)):
			var beacon: Dictionary = sim.story.data.beacons[i]
			rows.append("")
			rows.append(beacon.title)
			# Only the newest log in full, so that the page stays short.
			if i == p.logs.size() - 1:
				rows.append(beacon.text)
	if not started:
		return rows
	rows.append("")
	rows.append("Landmarks found: %d of %d." % [p.found.size(), sim.regions.landmarks.size()])
	var friends := 0
	for species: String in sim.study.data.species:
		friends += 1 if Study.friend(p, species) else 0
	rows.append("Creature friends: %d of %d." % [friends, sim.study.data.species.size()])
	return rows


## The unknown species that the camera looks at, or "".
func _scan_target() -> String:
	var p: Dictionary = sim.players[net.local_id()]
	var look := -player.camera.global_basis.z
	var best := ""
	var aim := 0.9
	for species: String in sim.study.data.species:
		if Study.seen(p, species) or sim.distance_to_species(species, player.upos) > float(sim.study.data.scan_m):
			continue
		for at: DVec3 in sim.positions(species):
			# The Orrun fills the view, so a wider look finds it.
			var height := 12.0 if species == "orrun" else 0.8
			if species == "orrun" and sim.creature.floats():
				height = sim.creature.body_origin().length() - at.length()
			var lift := at.normalized().to_v3() * height
			var to := at.sub(origin).to_v3() + lift - player.camera.global_position
			var dot := look.dot(to.normalized()) + (0.2 if species == "orrun" else 0.0)
			if dot > aim:
				aim = dot
				best = species
	return best


func _apply_settings() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.0001, settings.values.volume)))
	if DisplayServer.get_name() == "headless":
		return
	var want := DisplayServer.WINDOW_MODE_FULLSCREEN if settings.values.fullscreen \
			else DisplayServer.WINDOW_MODE_WINDOWED
	var mode := DisplayServer.window_get_mode()
	# A window that the player made large stays large.
	if mode == DisplayServer.WINDOW_MODE_MAXIMIZED and not settings.values.fullscreen:
		return
	if mode != want:
		DisplayServer.window_set_mode(want)
	if want == DisplayServer.WINDOW_MODE_WINDOWED:
		_keep_window_on_screen()


## A window that is larger than the screen hides the text at its right and
## bottom edges.
func _keep_window_on_screen() -> void:
	var screen := DisplayServer.window_get_current_screen()
	var usable := DisplayServer.screen_get_usable_rect(screen)
	var size := DisplayServer.window_get_size()
	var frame := DisplayServer.window_get_size_with_decorations() - size
	print("Window %s, frame %s, usable screen %s, scale %.2f" % [size, frame, usable,
			DisplayServer.screen_get_scale(screen)])
	var room := usable.size - frame
	if room.x <= 0 or room.y <= 0 or (size.x <= room.x and size.y <= room.y):
		return
	var fit := fitted(size, room)
	DisplayServer.window_set_size(fit)
	DisplayServer.window_set_position(usable.position + (room - fit) / 2
			+ Vector2i(0, maxi(0, frame.y)))


## The largest size with the shape of `size` that fits in `room`.
static func fitted(size: Vector2i, room: Vector2i) -> Vector2i:
	var factor := minf(1.0, minf(float(room.x) / size.x, float(room.y) / size.y))
	return Vector2i(floori(size.x * factor), floori(size.y * factor))


func _open_menu() -> void:
	menu.open("pause")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _close_menu() -> void:
	menu.close()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_menu(command: String, argument: String) -> void:
	match command:
		"resume":
			_close_menu()
		"new":
			if base_save != "":
				SaveGame.forget_worlds(base_save)
				DirAccess.remove_absolute(base_save)
			save_path = ""
			skip_menu = true
			get_tree().reload_current_scene()
		"host":
			var err := net.host()
			if err != OK:
				hud.show_message("Cannot host: %s" % error_string(err))
			else:
				hud.show_message("Co-op is open. Others can join your computer.")
			_close_menu()
		"join":
			var err := net.join(argument.strip_edges())
			if err != OK:
				hud.show_message("Cannot join: %s" % error_string(err))
			else:
				# The host's world is not this computer's save.
				save_path = ""
				tutorial.step = Tutorial.STEPS.size()
				# The screen reads this player before the next physics step.
				sim.players.clear()
				sim.add_player(net.local_id())
				player.spawn(sim.players[net.local_id()].pos, sim.ship_pos)
			_close_menu()
		"trade":
			net.request({"type": "trade", "offer": int(argument)})
		"fit":
			net.request({"type": "fit", "module": argument})
		"photo":
			_close_menu()
			build_mode = false
			hud.visible = false
			photo.start(sim.planet, player.camera, origin)
		"learn":
			net.request({"type": "learn", "talent": argument})
		"respec":
			net.request({"type": "respec"})
		"travel":
			_close_menu()
			travel(argument)
		"craft":
			net.request({"type": "craft", "recipe": argument})
		"eat", "drink", "release":
			net.request({"type": command})
		"seek":
			net.request({"type": "seek", "kind": argument})
		"piece":
			_piece = sim.building.data.pieces.keys().find(argument)
			_level = 0
			build_mode = player.mode == "walk"
			_close_menu()
		"pick_up":
			net.request({"type": "remove"})
			_close_menu()
		"build":
			net.request({"type": "build", "kind": argument})
			_close_menu()
		"return":
			net.request({"type": "return_to_ship"})
			_close_menu()
		"quit":
			save_game()
			get_tree().quit()


func save_game() -> void:
	if save_path == "":
		return
	var view := {"mode": player.mode, "ride": player.ride_local, "heading": player.heading,
		"pitch": player.pitch}
	var err := SaveGame.write(sim, view, save_path)
	if err != OK:
		hud.show_message("Save failed: %s" % error_string(err))


func load_game() -> bool:
	if save_path == "":
		return false
	var data := SaveGame.read(sim, save_path)
	if data.is_empty():
		return false
	SaveGame.apply(sim, data)
	var id := net.local_id()
	if not sim.players.has(id):
		return false
	var p: Dictionary = sim.players[id]
	origin = p.pos.copy()
	player.origin = origin
	planet_view.rebase(origin)
	ground_detail.rebase(origin)
	player.restore(p, data.view)
	return true


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()


func _user_args() -> Dictionary:
	var out := {}
	for arg in OS.get_cmdline_user_args():
		var parts := arg.trim_prefix("--").split("=", true, 1)
		out[parts[0]] = parts[1] if parts.size() > 1 else ""
	return out


func _setup_sky() -> void:
	_sky.shader = preload("res://src/view/shaders/sky.gdshader")
	var tint: Array = sim.planet.config.get("sky_tint", [1, 1, 1])
	_sky.set_shader_parameter("tint", Vector3(tint[0], tint[1], tint[2]))
	var sky := Sky.new()
	sky.sky_material = _sky
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_env.glow_enabled = true
	_env.glow_intensity = 0.5
	_env.glow_hdr_threshold = 0.9
	# Stops single very bright pixels from blooming into discs.
	_env.glow_hdr_luminance_cap = 4.0
	_env.fog_enabled = true
	_env.fog_sky_affect = 0.0
	var world := WorldEnvironment.new()
	world.environment = _env
	add_child(world)
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 220.0
	add_child(_sun)
	_moon.light_color = Color(0.80, 0.84, 0.92)
	add_child(_moon)
	_fill.light_color = Color(0.45, 0.55, 0.80)
	add_child(_fill)
	add_child(world_light)
	world_light.setup(_env, _sun)


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		pad = false
	if _page_key(event):
		get_viewport().set_input_as_handled()


func leave_photo() -> void:
	photo.stop(player.camera)
	hud.visible = true


## Tab and B open and close their pages. The menu would use Tab for itself, so
## this comes before it.
func _page_key(event: InputEvent) -> bool:
	if photo.active:
		return false
	for pair: Array in [["inventory", "inventory"], ["build", "build"]]:
		if not event.is_action_pressed(pair[0]):
			continue
		if menu.is_open():
			if menu.page != pair[1]:
				return false
			_close_menu()
		elif pair[0] == "build" and build_mode:
			build_mode = false
		elif pair[0] == "build" and player.mode != "walk":
			return false
		elif pair[0] == "inventory" and build_mode:
			return false
		else:
			menu.open(pair[1])
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	if photo.active and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		leave_photo()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause") or (menu.is_open() and event.is_action_pressed("ui_cancel")):
		if not menu.is_open():
			_open_menu()
		elif event.is_action_pressed("pause") and menu.page == "pause":
			_close_menu()
		else:
			menu.back()
		get_viewport().set_input_as_handled()
		return
	if menu.is_open():
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_mouse += event.relative * 0.0025
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _read_input() -> PlayerInput:
	var input := PlayerInput.new()
	if menu.is_open():
		_mouse = Vector2.ZERO
		return input
	input.move = Input.get_vector("left", "right", "back", "forward")
	var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	input.look = (_mouse + stick * PAD_LOOK * get_physics_process_delta_time()) \
			* float(settings.values.look_speed)
	if settings.values.invert_y:
		input.look.y = -input.look.y
	_mouse = Vector2.ZERO
	input.jump = Input.is_action_pressed("jump")
	input.jump_pressed = Input.is_action_just_pressed("jump")
	input.down = Input.is_action_pressed("down")
	input.sprint = Input.is_action_pressed("sprint")
	input.hold = Input.is_action_pressed("use")
	input.use_pressed = Input.is_action_just_pressed("use")
	return input


func _physics_process(dt: float) -> void:
	var mark := Time.get_ticks_usec()
	FrameLog.add("physics ticks", 1)
	var id := net.local_id()
	if not sim.players.has(id):
		sim.add_player(id)
	var input := input_override if input_override != null else _read_input()
	# The menu stops a game for one player. A co-op world goes on.
	if photo.active:
		photo.step(dt, input, origin)
		if input.use_pressed:
			photo.take()
		if net.active and not net.is_client():
			sim.tick(dt)
	elif not menu.is_open() or net.active:
		player.step(dt, input)
		if not net.is_client():
			sim.week = Weekly.week_of(Time.get_unix_time_from_system())
			sim.tick(dt)
		_context(input)
		_hotkeys()
		_hold_to_return(dt)
		_teach(input)
	_autosave += dt
	if _autosave > 30.0:
		_autosave = 0.0
		var before_save := Time.get_ticks_usec()
		save_game()
		FrameLog.time("save ms", before_save)
	if player.position.length() > REBASE_DISTANCE:
		_rebase(player.upos.copy())
	creature_view.update(dt, origin, player.upos)
	fish_view.update(origin, player.upos, sim.clock)
	hopper_view.update(dt, origin)
	wild_view.update(dt, origin)
	village_view.update(origin)
	ruin_view.rebase(origin)
	station_view.update(dt, origin)
	swimmer_view.update(origin)
	wreck_view.update(dt, origin, net.local_id())
	_point_to_herd()
	FrameLog.time("physics ms", mark)


func _teach(input: PlayerInput) -> void:
	if tutorial.is_done():
		return
	var p := player.state()
	var walked := 0.0 if _was_at == null or input.move == Vector2.ZERO else player.upos.distance_to(_was_at)
	_was_at = player.upos.copy()
	tutorial.watch(minf(walked, 1.0), input.look.length(), input.jump_pressed,
			not p.inventory.is_empty(), p.inventory.get("cutter", 0) > 0)
	if tutorial.is_done() and settings_path != "":
		settings.put("taught", true)
		settings.write(settings_path)


func _process(dt: float) -> void:
	var mark := Time.get_ticks_usec()
	var frame_mark := mark
	var view := origin.add_v3(get_viewport().get_camera_3d().global_position)
	mark = Time.get_ticks_usec()
	planet_view.update(view, player.upos)
	FrameLog.time("terrain ms", mark)
	mark = Time.get_ticks_usec()
	ground_detail.update(player.upos)
	FrameLog.time("grass ms", mark)
	player.update_camera()
	remote_players.update(dt, net.local_id(), origin)
	building_view.update(origin)
	_update_build_mode()
	_update_skills_page()
	_update_inventory_page()
	if menu.page == "station" and _station_rows() != menu.shown_rows:
		menu.refresh_station()
	_update_ship()
	_update_sky()
	_update_buildings()
	_update_landmarks()
	_update_loading()
	soundscape.update(dt, origin)
	_update_companion()
	var beacon := sim.nearest_beacon(player.upos, 30.0)
	hud.beacon = "" if beacon == null else "Beacon %s" % place_from_here(beacon)
	if player.mode == "ship" and sim.planet.altitude(player.upos) > 1200.0:
		hud.beacon = "Trade station: %d m" % int(player.upos.distance_to(sim.station_pos))
	hud.update(dt, sim, net.local_id(), prompt, player.ship_velocity.length(), pad,
			"" if menu.is_open() else tutorial.text(pad))
	FrameLog.time("process ms", frame_mark)
	FrameLog.end_frame()
	var slow := _slow_watch.update(dt)
	if slow:
		print(SlowWatch.report(get_viewport()))


func _rebase(new_origin: DVec3) -> void:
	FrameLog.add("origin moves", 1)
	origin = new_origin
	player.rebase(origin)
	planet_view.rebase(origin)
	ground_detail.rebase(origin)
	# The elder and the ship are solid, so they must move in the same step as
	# the player.
	_update_ship()
	_update_landmarks()
	_elder.get_child(1).force_update_transform()


## Choose what the E key does here, show it, and do it on a press.
func _context(input: PlayerInput) -> void:
	var p := player.state()
	var reach := float(sim.rules.reach_m)
	var gather_reach: float = sim.rule_for(net.local_id(), "gather_reach", "reach_m")
	var action := {}
	var use := Controls.label("use", pad)
	prompt = ""
	if build_mode:
		return
	if player.mode == "ship":
		if sim.planet.altitude(player.upos) <= float(sim.flight_config.exit_max_height_m):
			prompt = "%s: leave the Lark" % use
			action = {"type": "leave"}
		elif sim.at_station(net.local_id()):
			prompt = "%s: trade at the station" % use
			action = {"type": "station"}
		elif sim.can_travel(net.local_id()) and not net.is_client():
			prompt = "%s: open the star map" % use
			action = {"type": "travel"}
	elif player.mode == "ride":
		var spot := sim.burr_spot(net.local_id())
		var p_study := sim.study.watched(p, "orrun")
		if sim.helpable(net.local_id()) == "orrun":
			prompt = "%s: give glowsap to the Orrun" % use
			action = {"type": "help", "species": "orrun"}
		elif spot != "":
			var done := int(100.0 * sim.burr_progress / float(sim.creature_config.task.seconds))
			if spot == "cut" and p.inventory.get("cutter", 0) == 0:
				prompt = "A thorn burr. You need a cutter."
			elif spot == "cut":
				prompt = "Hold %s: cut the burr. A friend calms the head. %d%%" % [use, done]
			else:
				prompt = "Hold %s: calm the head. A friend cuts the burr. %d%%" % [use, done]
		elif sim.ripe_pods() > 0 and p.inventory.get("skyseed", 0) < 3:
			prompt = "%s: pick a skyseed pod" % use
			action = {"type": "pick_pod"}
		elif p_study:
			prompt = "The %s: stress %d%%" % [sim.creature_config.name, int(sim.creature.stress)]
	elif player.mode == "walk":
		var node := planet_view.nearest_node(player.upos, gather_reach)
		var near_ship := player.upos.distance_to(sim.ship_pos) <= float(sim.rules.ship_range_m)
		var help := sim.helpable(net.local_id())
		var push_range := float(sim.skitters.config.push_range_m) \
				* (2.0 if sim.study.watched(p, "skitter") else 1.0)
		var survey := sim.story.near(player.upos)
		var person := sim.village.near(player.upos)
		var crate := sim.wreck.near(player.upos)
		if survey >= 0 and not p.mounted:
			prompt = "%s: read the %s" % [use,
					"survey beacon" if sim.world == Travel.HOME else "garden stone"]
			action = {"type": "read", "beacon": survey}
		elif p.mounted:
			prompt = "%s: get off" % use
			action = {"type": "dismount"}
		elif sim.wreck.in_strike(player.upos, sim.clock):
			prompt = "%s: strike the guard" % use
			action = {"type": "strike"}
		elif crate >= 0 and not sim.has_looted(p, crate):
			prompt = "%s: open the crate" % use
			action = {"type": "loot", "crate": crate}
		elif person >= 0:
			prompt = "%s: talk to %s" % [use, sim.village.data.people[person].name]
			action = {"type": "talk", "person": person}
		elif creature_view.nearest_leg(player.upos)[0] <= float(sim.creature_config.climb_range_m):
			prompt = "Hold %s: climb the %s" % [use, sim.creature_config.name]
			if sim.creature.floats():
				prompt = "Hold %s: climb a tendril of the %s" % [use, sim.creature_config.name]
		elif sim.pack_near(player.upos) >= 0:
			prompt = "%s: take your pack" % use
			action = {"type": "take_pack"}
		elif help != "":
			var info: Dictionary = sim.study.data.species[help]
			prompt = "%s: give %s to the %s" % [use, info.food, info.name]
			action = {"type": "help", "species": help}
		elif sim.can_adopt(net.local_id()):
			prompt = "%s: take a young %s with you" % [use, sim.wildlife.species[sim.wildlife.kind].name]
			action = {"type": "adopt"}
		elif sim.can_comb(net.local_id()):
			prompt = "%s: comb the ridgehopper" % use
			action = {"type": "comb"}
		elif sim.can_mount(net.local_id()):
			prompt = "%s: ride the ridgehopper" % use
			action = {"type": "mount"}
		elif sim.skitters.pack.any(func(s: Dictionary) -> bool:
				return s.pos.distance_to(player.upos) <= push_range) \
				and p.inventory.get("cutter", 0) > 0:
			prompt = "%s: push the skitters away" % use
			action = {"type": "push"}
		elif not node.is_empty():
			prompt = "%s: gather %s" % [use, node.kind]
			action = {"type": "harvest", "id": node.id}
		elif near_ship and sim.repaired.size() == sim.items.repairs.size():
			prompt = "%s: board the Lark" % use
			action = {"type": "board"}
		elif near_ship:
			var ready: bool = sim.items.repairs.keys().any(func(part: String) -> bool:
					if sim.repaired.has(part):
						return false
					var cost: Dictionary = sim.items.repairs[part].cost
					return cost.keys().all(func(item: String) -> bool:
							return sim.count(net.local_id(), item) >= int(cost[item])))
			prompt = "%s: repair the Lark" % use if ready else "%s: check the damage" % use
			action = {"type": "repair"}
		elif sim.can_fish(net.local_id()) and (p.bite_at > 0.0 or p.water > float(sim.rules.max_water) * 0.7):
			# A thirsty player drinks first.
			prompt = "%s: pull the line" % use if p.bite_at > 0.0 else "%s: fish" % use
			action = {"type": "fish"}
		elif not sim.is_diving(p) and sim.planet.near_water(player.upos.normalized(), reach):
			prompt = "%s: drink" % use if sim.count(net.local_id(), "flask") == 0 \
					else "%s: drink and fill the flask" % use
			action = {"type": "water"}
	var unknown := _scan_target() if player.mode != "ship" else ""
	if unknown != "":
		var line := "%s: scan the creature" % Controls.label("study", pad)
		prompt = line if prompt == "" else prompt + "\n" + line
		if _just("study"):
			net.request({"type": "scan", "species": unknown})
	if input.use_pressed and not action.is_empty():
		_interact(action)
		if action.type == "leave" and not player.state().in_ship:
			player.leave_ship()
	# A client hears from the host later that it left the ship.
	if player.mode == "ship" and not player.state().in_ship:
		player.leave_ship()


## Some things that E does are more than one request.
func _interact(action: Dictionary) -> void:
	match String(action.type):
		"repair":
			for part in sim.items.repairs:
				net.request({"type": "repair", "part": part})
			if sim.repaired.size() < sim.items.repairs.size():
				hud.show_message("The inventory shows what the Lark needs.")
		"read":
			net.request(action)
			var beacon: Dictionary = sim.story.data.beacons[action.beacon]
			menu.log_words = [beacon.title, beacon.text]
			menu.open("log")
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		"station":
			menu.open("station")
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		"travel":
			menu.open("map")
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		"water":
			net.request({"type": "fill"})
			net.request({"type": "drink"})
		_:
			net.request(action)


## A client hears about a new talent a moment later, so watch for the change.
func _update_skills_page() -> void:
	if menu.page != "skills" or not sim.players.has(net.local_id()):
		return
	var p: Dictionary = sim.players[net.local_id()]
	var now := [p.xp.duplicate(), p.talents.duplicate()]
	if now != _skills_shown:
		_skills_shown = now
		menu.refresh_skills()


func piece_kind() -> String:
	var kinds: Array = sim.building.data.pieces.keys()
	return kinds[posmod(_piece, kinds.size())]


func _build_spot() -> Dictionary:
	return sim.building.aim(piece_kind(), player.upos, player.heading, _level, _turn)


## The preview and the words that go with it.
func _update_build_mode() -> void:
	if player.mode != "walk":
		build_mode = false
	hud.hide_help(build_mode)
	if not build_mode:
		building_view.hide_ghost()
		return
	var kind := piece_kind()
	var info: Dictionary = sim.building.data.pieces[kind]
	var spot := _build_spot()
	var have: Dictionary = player.state().inventory
	var cost: PackedStringArray = []
	var rich := true
	for item: String in info.cost:
		cost.append("%s %d/%d" % [item.replace("_", " "), have.get(item, 0), info.cost[item]])
		rich = rich and have.get(item, 0) >= info.cost[item]
	var why := sim.building.problem(kind, spot)
	building_view.show_ghost(kind, spot, why == "" and rich, origin)
	var keys := "LB, RB: piece. X: place. D-pad left: remove. Y: turn. D-pad up: level. D-pad down: stop" if pad \
			else "[ ]: piece. E: place. X: remove. R: turn. PgUp, PgDn: level. B: stop"
	prompt = "%s (%s)%s\n%s" % [info.name, ", ".join(cost), "" if why == "" else " - " + why, keys]


## The buttons of build mode. It takes over some keys of the other actions.
func _build_keys() -> void:
	if _just("piece_next"):
		_piece += 1
	if _just("piece_back"):
		_piece -= 1
	if _just("level_up"):
		_level = mini(_level + 1, 3)
	if _just("level_down"):
		_level = maxi(_level - 1, -1)
	# The gamepad has one button for the level, so it goes around.
	if _just("level_cycle"):
		_level = posmod(_level + 2, 5) - 1
	if _just("turn"):
		_turn += 1
	if _just("use"):
		net.request({"type": "place", "kind": piece_kind(), "spot": _build_spot()})
	if _just("remove"):
		net.request({"type": "unplace", "spot": _build_spot()})


func _just(action: String) -> bool:
	return input_override == null and Input.is_action_just_pressed(action)


func _hotkeys() -> void:
	if _just("save"):
		save_game()
		hud.show_message("Saved.")
	if _just("camera"):
		player.first_person = not player.first_person
	if _just("help"):
		hud.toggle_help()
	if _just("sound"):
		hud.show_message(soundscape.cycle_mode())
	if build_mode:
		_build_keys()
	elif _just("debug_repair"):
		net.request({"type": "debug_repair"})


## Hold Backspace when stuck. The wait stops it from being a shortcut.
func _hold_to_return(dt: float) -> void:
	if input_override != null or not Input.is_action_pressed("return"):
		_return_held = 0.0
		return
	_return_held += dt
	var need := float(sim.rules.return_hold_s)
	prompt = "Returning in %d s" % ceili(need - _return_held)
	if _return_held >= need:
		_return_held = 0.0
		net.request({"type": "return_to_ship"})


## Covers the first terrain build, so the player does not see it arrive.
func _setup_loading(flying: bool) -> void:
	if input_override != null or DisplayServer.get_name() == "headless":
		return
	_loading = Label.new()
	var cover := ColorRect.new()
	cover.color = Color(0.02, 0.03, 0.07)
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	_loading.set_anchors_preset(Control.PRESET_FULL_RECT)
	_loading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_loading.add_theme_font_size_override("font_size", 28)
	# A flight shows the warp instead of a still screen.
	if flying:
		var warp := WarpCover.new()
		warp.set_anchors_preset(Control.PRESET_FULL_RECT)
		cover.add_child(warp)
		_loading_words = "Flying to %s..."
	cover.add_child(_loading)
	var layer := CanvasLayer.new()
	layer.layer = 10
	layer.add_child(cover)
	add_child(layer)
	# The cover hides the world, so do not draw it. The build takes a number
	# of frames, and short frames finish it sooner.
	get_viewport().disable_3d = true


## True until the loading cover is gone.
func is_loading() -> bool:
	return _loading != null


func _update_loading() -> void:
	if _loading == null:
		return
	_loading.text = _loading_words % sim.planet.config.name
	if get_viewport().disable_3d:
		if Engine.get_process_frames() > 5 and planet_view.is_ready_to_show():
			get_viewport().disable_3d = false
		return
	# The first drawn frames compile shaders. Keep them behind the cover.
	_shown_frames += 1
	if _shown_frames >= 3:
		_loading.get_parent().get_parent().queue_free()
		_loading = null


func _setup_elder() -> void:
	var mesh := MeshInstance3D.new()
	mesh.mesh = FloraMeshes.elder()
	_elder.add_child(mesh)
	var body := StaticBody3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 13.0
	shape.height = 80.0
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position.y = 35.0
	body.add_child(col)
	_elder.add_child(body)
	# Placed before it enters the tree. At the origin, where the player stands,
	# its collider would throw the player out on the first physics step.
	_elder.transform = _standing(sim.planet.surface_point(sim.elder_dir))
	add_child(_elder)


## A transform that stands an object on the ground at a universe position.
func _standing(pos: DVec3) -> Transform3D:
	var up := pos.normalized().to_v3()
	var side := pos.tangent().to_v3()
	return Transform3D(Basis(up.cross(side), up, -side).orthonormalized(), pos.sub(origin).to_v3())


func _update_landmarks() -> void:
	_match_count(_surveys, sim.story.places.size(), _make_survey)
	for i in _surveys.size():
		_surveys[i].transform = _standing(sim.story.places[i])
	_elder.transform = _standing(sim.planet.surface_point(sim.elder_dir))
	landmark_view.update(origin, player.upos)
	_match_count(_packs, sim.packs.size(), _make_pack)
	for i in _packs.size():
		_packs[i].transform = _standing(sim.packs[i].pos)
	_match_count(_skitters, sim.skitters.pack.size(), _make_skitter)
	for i in _skitters.size():
		_skitters[i].transform = _standing(sim.skitters.pack[i].pos)
		var to := player.upos.sub(sim.skitters.pack[i].pos).to_v3()
		var up := _skitters[i].basis.y
		to -= up * to.dot(up)
		if to.length() > 0.5:
			_skitters[i].basis = Basis(to.normalized().cross(up), up, -to.normalized()).orthonormalized()


func _match_count(nodes: Array[Node3D], wanted: int, make: Callable) -> void:
	while nodes.size() < wanted:
		var node: Node3D = make.call()
		add_child(node)
		nodes.append(node)
	while nodes.size() > wanted:
		nodes.pop_back().queue_free()


func _make_pack() -> Node3D:
	var node := Node3D.new()
	var m := LowPoly.new()
	m.blob(Vector3(0, 0.35, 0), Vector3(0.4, 0.35, 0.3), Color(0.92, 0.60, 0.24), 6, 4)
	m.blob(Vector3(0, 0.8, 0), Vector3(0.12, 0.12, 0.12), Color(1.0, 0.9, 0.5, 0.0), 5, 3)
	m.instance(LowPoly.material(2.0), node)
	return node


func _make_skitter() -> Node3D:
	var node := Node3D.new()
	var m := LowPoly.new()
	var shell := Color(0.30, 0.18, 0.28)
	m.blob(Vector3(0, 0.6, 0.1), Vector3(0.45, 0.3, 0.7), shell, 7, 4)
	m.blob(Vector3(0, 0.65, -0.65), Vector3(0.25, 0.2, 0.3), shell.lightened(0.1), 6, 3)
	for side: float in [-1.0, 1.0]:
		m.blob(Vector3(side * 0.14, 0.72, -0.9), Vector3(0.06, 0.06, 0.06), Color(1.0, 0.4, 0.3, 0.0), 5, 3)
		for z: float in [-0.35, 0.1, 0.55]:
			m.tube(Vector3(side * 0.3, 0.6, z), Vector3(side * 0.85, 0.0, z), 0.08, 0.03, 4, shell)
	m.instance(LowPoly.material(2.0), node)
	return node


func _on_foot_landed(pos: DVec3) -> void:
	if player.mode == "walk" and pos.distance_to(player.upos) < float(sim.creature_config.foot_push_radius_m):
		var away := player.upos.sub(pos).to_v3()
		away = (away - player.up_vector() * away.dot(player.up_vector())).normalized()
		player.velocity += away * 9.0 + player.up_vector() * 4.0
		net.request({"type": "stomp"})


func _update_ship() -> void:
	var flying := player.mode == "ship"
	var pos := player.upos if flying else sim.ship_pos
	var up := pos.normalized().to_v3()
	var basis: Basis
	if flying:
		basis = player.ship_basis()
	else:
		var side := pos.tangent().to_v3()
		basis = Basis(up.cross(side), up, -side).orthonormalized()
	ship_view.transform = Transform3D(basis, pos.sub(origin).to_v3())
	ship_view.visible = not (flying and player.first_person)
	ship_view.show_repairs(sim.repaired)
	ship_view.set_solid(not flying)


func _update_sky() -> void:
	var up := player.up_vector()
	var zenith := sim.spawn_dir.to_v3()
	var east := sim.spawn_dir.tangent().to_v3()
	var sun := sim.sun_direction()
	var space := clampf(sim.planet.altitude(player.upos) / float(sim.planet.config.atmosphere_m), 0.0, 1.0)
	var daylight := smoothstep(-0.1, 0.25, sun.dot(up))
	_sun.look_at_from_position(Vector3.ZERO, -sun, zenith.cross(east).normalized())
	_sun.light_color = Color(1.0, 0.55, 0.35).lerp(Color(1.0, 0.96, 0.90), smoothstep(0.0, 0.35, sun.dot(up)))
	_sun.light_energy = maxf(1.1 * daylight, space)
	_sun.visible = _sun.light_energy > 0.01
	# The neighbour world reflects a little light at night, from a low angle.
	var moon := (up + up.cross(zenith.cross(east)).normalized() * 0.9).normalized()
	_moon.look_at_from_position(Vector3.ZERO, -moon, zenith.cross(east).normalized())
	_moon.light_energy = 0.7 * (1.0 - daylight) * (1.0 - space)
	_moon.visible = _moon.light_energy > 0.01
	var fill := (up * 0.25 - up.cross(zenith.cross(east)).normalized()).normalized()
	_fill.look_at_from_position(Vector3.ZERO, -fill, up)
	_fill.light_energy = 0.3 * (1.0 - daylight) * (1.0 - space)
	_fill.visible = _fill.light_energy > 0.01
	# Glow is stronger in the dark.
	_env.glow_intensity = lerpf(0.8, 0.5, daylight)
	_env.ambient_light_color = Color(0.34, 0.38, 0.52).lerp(Color(0.55, 0.65, 0.80), daylight)
	_env.ambient_light_energy = lerpf(1.15, 0.75, daylight)
	_env.fog_density = fog_density(sim.planet.altitude(player.upos), space)
	_env.fog_light_color = Color(0.03, 0.04, 0.10).lerp(Color(0.48, 0.66, 0.76), daylight)
	var under := origin.add_v3(player.camera.global_position).length() < sim.planet.radius
	var mine: Dictionary = player.state()
	var wet := 0.0 if player.mode == "ship" else sim.weather.strength(int(mine.region), sim.clock)
	var storm := sim.weather_of(mine) == "storm"
	# A dead star is dim at all times.
	var gloom := maxf(wet * (1.0 if storm else 0.5), float(sim.planet.config.get("gloom", 0.0)))
	_sun.light_energy *= 1.0 - 0.7 * gloom
	_env.fog_density *= 1.0 + 3.0 * gloom
	_env.fog_light_color = _env.fog_light_color.lerp(Color(0.22, 0.27, 0.33) * maxf(daylight, 0.2), gloom)
	_env.fog_sky_affect = 0.6 * gloom
	rain_view.update(get_process_delta_time(), player.camera.global_position, up, 0.0 if under else wet, storm)
	if under:
		_env.fog_sky_affect = 1.0
		_env.fog_density = UNDERWATER_FOG
		_env.fog_light_color = Color(0.01, 0.05, 0.08).lerp(Color(0.05, 0.30, 0.38), daylight)
	world_light.update(daylight, planet_view, player.upos, origin, sim.clock)
	_sky.set_shader_parameter("up_dir", up)
	_sky.set_shader_parameter("sun_dir", sun)
	_sky.set_shader_parameter("drift", sim.clock)
	_sky.set_shader_parameter("space", smoothstep(0.25, 1.0, space))


const UNDERWATER_FOG := 0.07


## `space` is 0 on the ground and 1 above the atmosphere.
static func fog_density(altitude: float, space: float) -> float:
	return FOG_DENSITY * exp(-maxf(altitude, 0.0) / FOG_HEIGHT_M) * (1.0 - space) * (1.0 - space)


func _update_buildings() -> void:
	var kinds := sim.buildings.map(func(b: Dictionary) -> String: return b.kind)
	if kinds != _buildings.map(func(n: Node3D) -> String: return n.get_meta("kind")):
		for node in _buildings:
			node.queue_free()
		_buildings.clear()
		for kind: String in kinds:
			var node := _make_building(kind)
			node.set_meta("kind", kind)
			add_child(node)
			_buildings.append(node)
	for i in _buildings.size():
		_buildings[i].transform = _standing(sim.buildings[i].pos)


## An old stone with a gold light above it.
func _make_survey() -> Node3D:
	var node := Node3D.new()
	var m := LowPoly.new()
	var stone := Color(0.36, 0.34, 0.42)
	m.tube(Vector3(0, -0.3, 0), Vector3(0, 3.2, 0), 0.7, 0.25, 4, stone)
	m.blob(Vector3(0, 3.8, 0), Vector3(0.4, 0.55, 0.4), Color(1.0, 0.82, 0.35, 0.0), 6, 3)
	m.tube(Vector3(0, 4.3, 0), Vector3(0, 60.0, 0), 0.18, 0.04, 5, Color(0.95, 0.72, 0.25, 0.0))
	m.instance(LowPoly.material(2.0), node)
	return node


func _make_building(kind: String) -> Node3D:
	var mat := LowPoly.material(2.0)
	var node := Node3D.new()
	var m := LowPoly.new()
	var wood := Color(0.55, 0.36, 0.24)
	var rock := Color(0.52, 0.50, 0.55)
	match kind:
		"campfire":
			for i in 7:
				m.blob(Vector3(cos(TAU * i / 7.0), 0.1, sin(TAU * i / 7.0)) * Vector3(0.7, 1, 0.7),
						Vector3(0.22, 0.18, 0.22), rock, 5, 3)
			m.tube(Vector3(0, 0.1, 0), Vector3(0.1, 1.1, 0), 0.35, 0.02, 6, Color(1.0, 0.55, 0.15, 0.0))
			var light := OmniLight3D.new()
			light.light_color = Color(1.0, 0.6, 0.25)
			light.omni_range = 14.0
			light.light_energy = 2.0
			light.position.y = 1.2
			node.add_child(light)
		"workbench":
			m.tube(Vector3(-0.9, 0.9, 0), Vector3(0.9, 0.9, 0), 0.25, 0.25, 4, wood)
			for x: float in [-0.7, 0.7]:
				m.tube(Vector3(x, -0.1, 0), Vector3(x, 0.8, 0), 0.14, 0.14, 4, wood.darkened(0.2))
			m.blob(Vector3(0.3, 1.25, 0), Vector3(0.25, 0.14, 0.2), rock, 5, 3)
		"smelter":
			m.tube(Vector3(0, -0.2, 0), Vector3(0, 1.8, 0), 1.0, 0.55, 7, rock)
			m.tube(Vector3(0, 1.8, 0), Vector3(0, 2.3, 0), 0.3, 0.3, 6, rock.darkened(0.3))
			m.blob(Vector3(0, 0.5, -0.85), Vector3(0.35, 0.3, 0.2), Color(1.0, 0.45, 0.1, 0.0), 6, 3)
		"tent":
			var cloth := Color(0.75, 0.40, 0.28)
			for side: float in [-1.0, 1.0]:
				m.tri(Vector3(0, 1.9, -1.1), Vector3(side * 1.4, 0, -1.1), Vector3(side * 1.4, 0, 1.1),
						cloth, Vector3(0, 0.5, 0))
				m.tri(Vector3(0, 1.9, -1.1), Vector3(side * 1.4, 0, 1.1), Vector3(0, 1.9, 1.1),
						cloth, Vector3(0, 0.5, 0))
			# The back is closed.
			m.tri(Vector3(0, 1.9, 1.1), Vector3(-1.4, 0, 1.1), Vector3(1.4, 0, 1.1),
					cloth.darkened(0.25), Vector3(0, 0.8, 0))
		"beacon":
			m.tube(Vector3(0, -0.2, 0), Vector3(0, 2.0, 0), 0.2, 0.12, 6, wood.darkened(0.2))
			m.blob(Vector3(0, 2.3, 0), Vector3(0.35, 0.45, 0.35), Color(0.45, 0.95, 1.0, 0.0), 6, 3)
			# A thin beam that stands above the trees, to find the way back.
			m.tube(Vector3(0, 2.6, 0), Vector3(0, 90.0, 0), 0.22, 0.05, 5, Color(0.35, 0.80, 0.95, 0.0))
		_:
			m.tube(Vector3(0, 0.25, -0.9), Vector3(0, 0.25, 0.9), 0.55, 0.55, 4, wood)
			m.blob(Vector3(0, 0.75, 0), Vector3(0.5, 0.2, 0.9), Color(0.75, 0.68, 0.35), 6, 3)
	m.instance(mat, node)
	return node
