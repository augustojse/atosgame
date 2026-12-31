extends TestCase
## Sound synthesis and the rules that pick a sound.


func _state() -> Dictionary:
	return {"inventory": {"stone": 3}, "health": 100.0, "water": 50.0, "food": 50.0,
		"deaths": 0, "buildings": 0, "repaired": 0}


func test_every_sound_has_samples_and_loops_repeat() -> void:
	var streams := Synth.make_all()
	for name: String in Synth.ONE_SHOTS + Synth.LOOPS:
		var stream: AudioStreamWAV = streams[name]
		var peak := 0
		for i in range(0, stream.data.size(), 2):
			peak = maxi(peak, absi(stream.data.decode_s16(i)))
		check(peak > 1000, "%s is audible, peak %d" % [name, peak])
		check(peak < 32767, "%s does not clip" % name)
		var loops := stream.loop_mode == AudioStreamWAV.LOOP_FORWARD
		check_eq(loops, name in Synth.LOOPS, "%s loop setting" % name)


func test_every_sound_in_the_data_exists() -> void:
	var config: Dictionary = GameData.load_json("audio")
	for biome: String in ["forest", "steppe", "fen", "highlands"]:
		var here: Dictionary = config.biomes[biome]
		check(here.bed in Synth.LOOPS, "%s bed" % biome)
		for call_name: String in here.calls:
			check(call_name in Synth.ONE_SHOTS, "%s call %s" % [biome, call_name])
	check(config.night_call in Synth.ONE_SHOTS, "night call")


func test_state_changes_pick_the_sound() -> void:
	var before := _state()
	check_eq(SoundCues.between(before, _state()).size(), 0, "no change, no sound")
	var after := _state()
	after.inventory = {"stone": 5}
	check_eq(SoundCues.between(before, after), ["pickup"] as Array[String], "pickup")
	after.inventory = {"cutter": 1}
	check_eq(SoundCues.between(before, after), ["craft"] as Array[String], "craft")
	after = _state()
	after.water = 80.0
	check_eq(SoundCues.between(before, after), ["drink"] as Array[String], "drink")
	after = _state()
	after.health = 99.9
	check_eq(SoundCues.between(before, after).size(), 0, "slow damage is quiet")
	after.health = 70.0
	check_eq(SoundCues.between(before, after), ["hurt"] as Array[String], "a fall hurts")


func test_the_game_plays_sounds_and_can_be_muted() -> void:
	var game: Node3D = load("res://src/main.tscn").instantiate()
	game.input_override = PlayerInput.new()
	tree.root.add_child(game)
	var sound: Soundscape = game.soundscape
	var start := Time.get_ticks_msec()
	await frames(5)
	while not (sound.is_ready() and game.planet_view.is_settled()) \
			and Time.get_ticks_msec() - start < 90000:
		await tree.process_frame
	check(sound.is_ready(), "sounds were made")
	game.input_override.move = Vector2(0, 1)
	await frames(120)
	await tree.process_frame
	print("DBG ", game.player.mode, " ", game.player.walk_phase(), " ", game.player.is_on_floor(), " ", game.player.velocity.length(), " ", game.player.upos.distance_to(game.sim.ship_pos))
	check(sound.played.has("step"), "footsteps: %s" % [sound.played])
	sound.cycle_mode()
	check_eq(sound.cycle_mode(), "Sound off.", "second press")
	sound.played.clear()
	await frames(120)
	await tree.process_frame
	check_eq(sound.played.size(), 0, "nothing plays when off")
	game.queue_free()
	await frames(2)
