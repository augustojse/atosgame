class_name Soundscape
extends Node
## All sound the player hears: biome ambience, music, the player, the Orrun,
## skitters and the Lark. It only reads the game; it never changes it.

enum Mode { ALL, NO_MUSIC, OFF }

const SILENT_DB := -60.0
const VOICES := 8

var sim: GameSim
var net: NetSession
var player: Player
var creature_view: CreatureView
var config: Dictionary
var mode := Mode.ALL
## How many times each sound played. Tests read this.
var played: Dictionary = {}

var _streams: Dictionary = {}
var _task := -1
var _made: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _voices: Array[AudioStreamPlayer] = []
var _next_voice := 0
var _loops: Dictionary = {}
var _orrun_voice := AudioStreamPlayer3D.new()
var _orrun_feet := AudioStreamPlayer3D.new()
var _before: Dictionary = {}
var _stride := 0
var _was_air := false
var _air_time := 0.0
var _was_swimming := false
var _call_wait := 4.0
var _orrun_wait := 6.0
var _chitter_wait := 0.0
var _warning := false
var _shaking := false


func setup(game: GameSim, session: NetSession, local: Player, orrun: CreatureView) -> void:
	sim = game
	net = session
	player = local
	creature_view = orrun
	config = GameData.load_json("audio")


func _ready() -> void:
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)
	for spatial: AudioStreamPlayer3D in [_orrun_voice, _orrun_feet]:
		spatial.max_polyphony = 4
		spatial.unit_size = 30.0
		spatial.max_distance = float(config.orrun.hear_m)
		add_child(spatial)
	creature_view.foot_landed.connect(_on_foot_landed)
	# Making the sounds takes a moment, so the game does not wait for it.
	_task = WorkerThreadPool.add_task(func() -> void: _made = Synth.make_all())


func _exit_tree() -> void:
	_finish_task()
	for child in get_children():
		child.stop()
		child.stream = null
	# The audio thread lets go of stopped sounds on its next mix. Without this
	# short wait, a quit reports them as leaks.
	OS.delay_msec(60)


func is_ready() -> bool:
	return not _streams.is_empty()


func cycle_mode() -> String:
	mode = (mode + 1) % Mode.size() as Mode
	return ["Sound and music on.", "Music off.", "Sound off."][mode]


func update(dt: float, origin: DVec3) -> void:
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task):
			return
		_finish_task()
		_streams = _made
		_start_loops()
	if not sim.players.has(net.local_id()):
		return
	var after := SoundCues.capture(sim, net.local_id())
	if not _before.is_empty():
		for cue in SoundCues.between(_before, after):
			play(cue)
	_before = after
	_movement(dt)
	_ambience(dt)
	_creatures(dt, origin)


func play(name: String, db: float = 0.0, pitch: float = 1.0) -> void:
	if mode == Mode.OFF or not _streams.has(name):
		return
	var voice := _voices[_next_voice]
	_next_voice = (_next_voice + 1) % VOICES
	voice.stream = _streams[name]
	voice.volume_db = float(config.volume_db.sfx) + db
	voice.pitch_scale = pitch * _rng.randf_range(0.94, 1.06)
	voice.play()
	_note(name)


func _note(name: String) -> void:
	played[name] = int(played.get(name, 0)) + 1


func _finish_task() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func _start_loops() -> void:
	for name: String in Synth.LOOPS:
		var loop := AudioStreamPlayer.new()
		loop.stream = _streams[name]
		loop.volume_db = SILENT_DB
		add_child(loop)
		loop.play()
		_loops[name] = loop


## Move one loop toward a volume, without a click.
func _fade(name: String, db: float, dt: float) -> void:
	var loop: AudioStreamPlayer = _loops[name]
	var goal := SILENT_DB if mode == Mode.OFF else maxf(db, SILENT_DB)
	loop.volume_db = move_toward(loop.volume_db, goal, dt * 30.0)


func _movement(dt: float) -> void:
	var walking := player.mode == "walk"
	var up := player.up_vector()
	var height := player.upos.length() - sim.planet.radius
	var swimming := walking and height < -0.9 and sim.planet.height(player.upos.normalized()) < -1.2
	if swimming and not _was_swimming:
		play("splash")
	_was_swimming = swimming
	var air := walking and not swimming and not player.is_grounded()
	if air:
		if not _was_air and player.velocity.dot(up) > 2.0:
			play("jump")
		_air_time += dt
	else:
		if _was_air and walking and _air_time > 0.35:
			play("land")
		_air_time = 0.0
	_was_air = air
	# One step for each half turn of the walk cycle.
	var stride := int(player.walk_phase() / PI)
	if stride != _stride and not air:
		if player.mode == "climb":
			play("grip", -4.0)
		elif swimming:
			play("splash", -14.0)
		elif walking or player.mode == "ride":
			play("step", -8.0)
	_stride = stride
	var speed := player.ship_velocity.length()
	var flying := player.mode == "ship"
	_fade("engine", float(config.volume_db.sfx) - 10.0 + minf(speed / 30.0, 6.0) if flying else SILENT_DB, dt)
	_loops.engine.pitch_scale = 0.8 + minf(speed / 200.0, 1.0)
	_fade("glide", float(config.volume_db.sfx) - 6.0 if player.gliding else SILENT_DB, dt)


func _ambience(dt: float) -> void:
	var space := clampf(sim.planet.altitude(player.upos) / float(sim.planet.config.atmosphere_m), 0.0, 1.0)
	var here: Dictionary = config.biomes[sim.planet.biome(player.upos.normalized())]
	var night := sim.is_night_at(player.upos)
	var air_db := linear_to_db(maxf(0.001, 1.0 - space))
	for name: String in ["wind_soft", "wind_open", "wind_high", "water"]:
		var on: bool = name == here.bed
		_fade(name, float(config.volume_db.ambience) + float(here.bed_db) + air_db if on else SILENT_DB, dt)
	var music_db := float(config.volume_db.music) if mode == Mode.ALL else SILENT_DB
	_fade("music_day", SILENT_DB if night else music_db, dt * 0.2)
	_fade("music_night", music_db if night else SILENT_DB, dt * 0.2)
	_call_wait -= dt
	if _call_wait <= 0.0 and space < 0.2:
		_call_wait = _rng.randf_range(here.call_gap_s[0], here.call_gap_s[1])
		var calls: Array = here.calls
		var name: String = config.night_call if night and _rng.randf() < 0.6 \
				else calls[_rng.randi_range(0, calls.size() - 1)]
		play(name, -12.0)


func _creatures(dt: float, origin: DVec3) -> void:
	var creature := sim.creature
	var at := creature.body_origin().sub(origin).to_v3()
	_orrun_voice.position = at
	var warning := creature.warning_left > 0.0
	var shaking := creature.shake_left > 0.0
	_orrun_wait -= dt
	if warning and not _warning:
		_orrun_say("warn")
	elif shaking and not _shaking:
		_orrun_say("bellow")
	elif _orrun_wait <= 0.0 and not warning and not shaking:
		_orrun_say("call")
	_warning = warning
	_shaking = shaking
	_chitter_wait -= dt
	if _chitter_wait <= 0.0:
		for s in sim.skitters.pack:
			var distance: float = s.pos.distance_to(player.upos)
			if distance < float(config.skitter_hear_m):
				play("chitter", -distance * 0.5)
				_chitter_wait = _rng.randf_range(0.5, 1.4)
				break


func _orrun_say(name: String) -> void:
	_orrun_wait = _rng.randf_range(config.orrun.call_gap_s[0], config.orrun.call_gap_s[1])
	_speak(_orrun_voice, name)


func _speak(voice: AudioStreamPlayer3D, name: String) -> void:
	if mode == Mode.OFF or not _streams.has(name):
		return
	voice.stream = _streams[name]
	voice.volume_db = float(config.volume_db.creature)
	voice.pitch_scale = _rng.randf_range(0.92, 1.08)
	voice.play()
	_note(name)


func _on_foot_landed(pos: DVec3) -> void:
	if pos.distance_to(player.upos) < float(config.orrun.hear_m):
		_orrun_feet.position = pos.sub(player.origin).to_v3()
		_speak(_orrun_feet, "thud")
