extends TestCase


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


func test_client_actions_run_on_the_host_and_state_returns() -> void:
	var host := _peer("HostSide")
	var client := _peer("ClientSide")
	check_eq(host.host(24599), OK, "host")
	host.sim.add_player(1)
	check_eq(client.join("127.0.0.1", 24599), OK, "join")
	for i in 120:
		await tree.process_frame
		if host.sim.players.size() == 2:
			break
	check_eq(host.sim.players.size(), 2, "host sees two players")
	var id := client.multiplayer.get_unique_id()
	host.sim.players[id].inventory = {"stone": 3, "fiber": 4}
	client.request({"type": "craft", "recipe": "cutter"})
	for i in 200:
		await tree.process_frame
		if client.sim.players.has(id) and client.sim.count(id, "cutter") == 1:
			break
	check_eq(host.sim.count(id, "cutter"), 1, "host crafted for the client")
	check(client.sim.players.has(id) and client.sim.count(id, "cutter") == 1, "client received state")
	for net: NetSession in [host, client]:
		net.multiplayer.multiplayer_peer.close()
		net.get_parent().queue_free()
