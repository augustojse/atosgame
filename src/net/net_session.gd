class_name NetSession
extends Node
## Co-op over ENet with a player host. The host runs GameSim for everyone.
## Clients send actions and positions; the host sends the shared state back.

const PORT := 24565
const MAX_PLAYERS := 4
const SEND_INTERVAL := 0.05
## The full state is larger, so it goes less often and after each action.
const FULL_INTERVAL := 0.5

var sim: GameSim
var active := false

var _timer := 0.0
var _full_timer := FULL_INTERVAL


func host(port: int = PORT) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(port, MAX_PLAYERS - 1)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = peer
	multiplayer.peer_connected.connect(func(id: int) -> void: sim.add_player(id))
	multiplayer.peer_disconnected.connect(func(id: int) -> void: sim.remove_player(id))
	active = true
	return OK


func join(address: String, port: int = PORT) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(address, port)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = peer
	active = true
	return OK


func is_client() -> bool:
	return active and not multiplayer.is_server()


func local_id() -> int:
	return multiplayer.get_unique_id() if active else 1


## The single path for player actions.
func request(action: Dictionary) -> void:
	if is_client():
		if _connected():
			_server_action.rpc_id(1, action)
	else:
		sim.submit(local_id(), action)
		_full_timer = FULL_INTERVAL


func _process(dt: float) -> void:
	if not active or not _connected():
		return
	_timer += dt
	if _timer < SEND_INTERVAL:
		return
	_timer = 0.0
	if multiplayer.is_server():
		if multiplayer.get_peers().size() > 0:
			_full_timer += SEND_INTERVAL
			if _full_timer >= FULL_INTERVAL:
				_full_timer = 0.0
				_client_state.rpc(sim.snapshot())
			else:
				_client_motion.rpc(sim.motion_snapshot())
	elif sim.players.has(local_id()):
		var p: Dictionary = sim.players[local_id()]
		_server_motion.rpc_id(1, p.pos.to_array(), p.sprinting, p.climbing, p.riding)


func _connected() -> bool:
	return multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED


@rpc("any_peer", "call_remote", "reliable")
func _server_action(action: Dictionary) -> void:
	if multiplayer.is_server():
		sim.submit(multiplayer.get_remote_sender_id(), action)
		_full_timer = FULL_INTERVAL


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _server_motion(pos: PackedFloat64Array, sprinting: bool, climbing: bool, riding: bool) -> void:
	if multiplayer.is_server() and pos.size() == 3:
		sim.report_motion(multiplayer.get_remote_sender_id(), DVec3.from_array(pos),
				sprinting, climbing, riding)


@rpc("authority", "call_remote", "unreliable_ordered")
func _client_motion(state: Dictionary) -> void:
	sim.apply_motion(state, local_id())


@rpc("authority", "call_remote", "reliable")
func _client_state(state: Dictionary) -> void:
	sim.apply_snapshot(state, local_id())
