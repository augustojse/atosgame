extends TestCase
## Four players on one computer, and what that costs on the network.

const PORT := 24601


func _peer(name: String) -> NetSession:
	var root := Node.new()
	root.name = name
	tree.root.add_child(root)
	tree.set_multiplayer(MultiplayerAPI.create_default_interface(), root.get_path())
	var net := NetSession.new()
	net.name = "Net"
	net.sim = GameSim.create()
	root.add_child(net)
	return net


func _wait(seconds: float) -> void:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await tree.process_frame
		OS.delay_msec(2)


## Game seconds, which the send timer counts. A test can run faster than a clock.
func _play(seconds: float) -> float:
	var played := 0.0
	while played < seconds:
		await tree.process_frame
		played += tree.root.get_process_delta_time()
		OS.delay_msec(2)
	return played


func _sent(net: NetSession) -> float:
	var peer := net.multiplayer.multiplayer_peer as ENetMultiplayerPeer
	return peer.host.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA)


func test_four_players_see_each_other_and_a_fifth_stays_out() -> void:
	var host := _peer("Coop0")
	check_eq(host.host(PORT), OK, "host")
	host.sim.add_player(1)
	var nets: Array[NetSession] = [host]
	for i in 3:
		var client := _peer("Coop%d" % (i + 1))
		check_eq(client.join("127.0.0.1", PORT), OK, "join")
		client.sim.add_player(client.local_id())
		nets.append(client)
	await _wait(1.5)
	for net in nets:
		check_eq(net.sim.players.size(), 4, "%s sees four players" % net.get_parent().name)
		for other in nets:
			var id := other.local_id()
			check_eq(net.sim.players[id].number, host.sim.players[id].number, "all agree on the number")
	var numbers := host.sim.players.values().map(func(p: Dictionary) -> int: return p.number)
	numbers.sort()
	check_eq(numbers, [1, 2, 3, 4], "each player has their own number")

	for i in range(1, 4):
		var at: DVec3 = host.sim.players[nets[i].local_id()].pos
		check(at.distance_to(host.sim.players[1].pos) > 1.0, "player %d does not start inside the host" % i)

	# Each client walks to its own place and faces its own way.
	for i in range(1, 4):
		var sim := nets[i].sim
		var id := nets[i].local_id()
		var spot := sim.planet.surface_point(
				sim.ship_pos.add(sim.ship_pos.tangent().scaled(20.0 * i)).normalized())
		sim.report_motion(id, spot, false, false, false, Vector3(i, 0, 1).normalized(), i == 2)
	await _wait(0.6)
	for i in range(1, 4):
		var id := nets[i].local_id()
		var own: Dictionary = nets[i].sim.players[id]
		for net in nets:
			var seen: Dictionary = net.sim.players[id]
			check(seen.pos.distance_to(own.pos) < 0.1, "position of player %d" % i)
			check(seen.face.distance_to(own.face) < 0.01, "facing of player %d" % i)
			check_eq(seen.gliding, i == 2, "glider of player %d" % i)

	# A fifth computer cannot get in.
	var extra := _peer("Coop4")
	check_eq(extra.join("127.0.0.1", PORT), OK, "the attempt starts")
	await _wait(1.0)
	check_eq(host.sim.players.size(), 4, "still four players")

	# Measure with a world that was played for a while.
	for i in 400:
		host.sim.harvested["3:9:100:200:%d" % i] = 100.0
	await _wait(0.6)
	for net in nets:
		_sent(net)
	var played: float = await _play(8.0)
	var host_kbs := _sent(host) / played / 1024.0
	var client_kbs := _sent(nets[1]) / played / 1024.0
	var full := var_to_bytes(host.sim.snapshot()).size()
	var motion := var_to_bytes(host.sim.motion_snapshot()).size()
	print("       network: host sends %.1f KiB/s, a client %.1f KiB/s; full state %d B, motion %d B"
			% [host_kbs, client_kbs, full, motion])
	check(motion < 1200, "motion fits one packet: %d B" % motion)
	check(host_kbs > 1.0 and host_kbs < 400.0, "host upload %.1f KiB/s" % host_kbs)
	check(client_kbs < 20.0, "client upload %.1f KiB/s" % client_kbs)

	# A player who leaves is removed for everybody.
	var left := nets[3].local_id()
	nets[3].multiplayer.multiplayer_peer.close()
	await _wait(1.5)
	for i in 3:
		check(not nets[i].sim.players.has(left), "player removed on %d" % i)
	# When the host goes, the others are told and stop using the connection.
	var told: Array[bool] = []
	nets[1].lost.connect(func(reached: bool) -> void: told.append(reached))
	host.close()
	await _wait(1.5)
	check_eq(told, [true] as Array[bool], "told that the host left")
	check(not nets[1].active and nets[1].local_id() == 1, "plays alone")

	nets.append(extra)
	for net in nets:
		net.close()
		net.get_parent().queue_free()
	await frames(2)


func test_the_other_players_are_drawn_and_move() -> void:
	var sim := GameSim.create()
	sim.add_player(1)
	sim.add_player(7)
	var others := RemotePlayers.new()
	others.sim = sim
	others.ground_cells = (1 << Scatter.level_for(sim.planet, 50.0)) * 24
	tree.root.add_child(others)
	var origin := sim.start_position()
	others.update(0.016, 1, origin)
	check_eq(others.count(), 1, "one other player, not the own one")
	var from: DVec3 = sim.players[7].pos.copy()
	var side := from.tangent()
	for i in 60:
		sim.players[7].pos = from.add(side.scaled(i * 4.0 / 60.0))
		others.update(1.0 / 60.0, 1, origin)
	var drawn: DVec3 = others.drawn_position(7)
	check(drawn.distance_to(sim.players[7].pos) < 0.5, "follows closely: %.2f m" % drawn.distance_to(sim.players[7].pos))
	sim.players[7].in_ship = true
	others.update(0.016, 1, origin)
	check_eq(others.count(), 0, "not drawn inside the ship")
	sim.players[7].in_ship = false
	others.update(0.016, 1, origin)
	sim.remove_player(7)
	others.update(0.016, 1, origin)
	check_eq(others.count(), 0, "gone when the player leaves")
	others.queue_free()
	await frames(1)


func test_a_player_who_joins_again_gets_their_things_back() -> void:
	var host := _peer("Back0")
	check_eq(host.host(PORT + 1), OK, "host")
	host.sim.add_player(1)
	var first := _peer("Back1")
	first.identity = "computer-a"
	first.join("127.0.0.1", PORT + 1)
	first.sim.add_player(first.local_id())
	await _wait(1.0)
	var id := first.local_id()
	var sim := host.sim
	sim.players[id].inventory = {"stone": 7}
	var spot := sim.planet.surface_point(
			sim.ship_pos.add(sim.ship_pos.tangent().scaled(60.0)).normalized())
	first.sim.report_motion(id, spot, false, false, false)
	await _wait(0.6)
	first.close()
	await _wait(1.5)
	check(sim.absent.has("computer-a"), "the host keeps them")

	# The host saves, stops, and loads the world again.
	var path := "user://test_coop_save.dat"
	check_eq(SaveGame.write(sim, {}, path), OK, "save")
	var later := GameSim.create()
	SaveGame.apply(later, SaveGame.read(later, path))
	DirAccess.remove_absolute(path)
	check_eq(later.players.size(), 1, "only the host is in the loaded world")
	check_eq(later.absent["computer-a"].inventory, {"stone": 7}, "things are in the save")
	host.sim = later

	var again := _peer("Back2")
	again.identity = "computer-a"
	again.join("127.0.0.1", PORT + 1)
	again.sim.add_player(again.local_id())
	await _wait(1.5)
	var mine: Dictionary = again.sim.players[again.local_id()]
	check_eq(mine.inventory, {"stone": 7}, "the things are back")
	check(mine.pos.distance_to(spot) < 1.0, "the place is back")
	check(mine.warps > 0, "the player is moved there")
	check(not later.absent.has("computer-a"), "no longer away")
	for net: NetSession in [again, first, host]:
		net.close()
		net.get_parent().queue_free()
	await frames(2)


func test_an_old_place_from_a_client_does_not_undo_a_move() -> void:
	var host := _peer("Old0")
	check_eq(host.host(PORT + 2), OK, "host")
	host.sim.add_player(1)
	var client := _peer("Old1")
	client.join("127.0.0.1", PORT + 2)
	client.sim.add_player(client.local_id())
	await _wait(1.0)
	var id := client.local_id()
	var sim := host.sim
	var there := sim.planet.surface_point(
			sim.ship_pos.add(sim.ship_pos.tangent().scaled(80.0)).normalized())
	# The host moves the player, as a respawn or a rejoin does.
	sim.players[id].pos = there.copy()
	sim.players[id].warps += 1
	# The client has not heard yet and still sends its old place.
	var p: Dictionary = client.sim.players[id]
	client._server_motion.rpc_id(1, p.pos.to_array(), false, false, false, p.face, false, p.warps, false)
	await _wait(0.2)
	check(sim.players[id].pos.distance_to(there) < 1.0, "the move stays")
	await _wait(1.0)
	check(client.sim.players[id].pos.distance_to(there) < 1.0, "the client goes there")
	for net: NetSession in [client, host]:
		net.close()
		net.get_parent().queue_free()
	await frames(2)


func test_a_joined_player_sees_the_messages_of_the_host() -> void:
	var host := _peer("Msg0")
	check_eq(host.host(PORT + 3), OK, "host")
	host.sim.add_player(1)
	var client := _peer("Msg1")
	client.join("127.0.0.1", PORT + 3)
	client.sim.add_player(client.local_id())
	var got: Array = []
	client.sim.event.connect(func(id: int, text: String) -> void:
		if id == client.local_id():
			got.append(text))
	await _wait(1.0)
	host.sim.event.emit(client.local_id(), "for the joiner")
	host.sim.event.emit(1, "for the host")
	await _wait(0.5)
	check(got.has("for the joiner"), "got %s" % [got])
	check(not got.has("for the host"), "only their own")
	for net: NetSession in [client, host]:
		net.close()
		net.get_parent().queue_free()
	await frames(2)


func test_the_crew_follows_the_host_to_another_world() -> void:
	var host := _peer("FlyHost")
	var client := _peer("FlyClient")
	host.sim = GameSim.create("vesh")
	check_eq(host.host(PORT + 1), OK, "host")
	host.sim.add_player(1)
	var heard := []
	client.moved.connect(func(world: String) -> void: heard.append(world))
	client.identity = "b".repeat(32)
	check_eq(client.join("127.0.0.1", PORT + 1), OK, "join")
	client.sim.add_player(client.local_id())
	await _wait(1.5)
	check_eq(heard, ["vesh"], "a client on another world is told where the host is")
	client.close()
	# The same computer joins again, on the right world, with its things.
	host.sim.guests = {"b".repeat(32): {"inventory": {"stone": 7}}}
	var again := _peer("FlyClient2")
	again.sim = GameSim.create("vesh")
	again.identity = "b".repeat(32)
	check_eq(again.join("127.0.0.1", PORT + 1), OK, "join again")
	var id := again.local_id()
	again.sim.add_player(id)
	await _wait(1.5)
	check(host.sim.players.has(id), "in")
	check_eq(host.sim.players[id].inventory, {"stone": 7}, "the pack came along")
	check(host.sim.guests.is_empty(), "given once")
	for net: NetSession in [host, again]:
		net.close()
