class_name NetSession
extends Node
## Co-op over ENet with a player host. The host runs GameSim for everyone.
## Clients send actions and positions; the host sends the shared state back.

const PORT := 24565
const MAX_PLAYERS := 4
const SEND_INTERVAL := 0.05
## The full state is larger, so it goes less often and after each action.
const FULL_INTERVAL := 0.5

## The host is gone, or it was never reached. Only a client gets this.
signal lost(reached: bool)
## The host is on another world. A client must load it and join again.
signal moved(world: String)

var sim: GameSim
var active := false
## Names this computer to a host, so that it gets its things back.
var identity := ""
## The host that this client joined.
var address := ""

var _timer := 0.0
var _full_timer := FULL_INTERVAL


func host(port: int = PORT) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(port, MAX_PLAYERS - 1)
	if err != OK:
		return err
	_compress(peer)
	multiplayer.multiplayer_peer = peer
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	if not sim.event.is_connected(_forward_message):
		sim.event.connect(_forward_message)
	active = true
	return OK


func join(to: String, port: int = PORT) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(to, port)
	if err != OK:
		return err
	address = to
	_compress(peer)
	multiplayer.multiplayer_peer = peer
	multiplayer.server_disconnected.connect(_on_lost.bind(true))
	multiplayer.connection_failed.connect(_on_lost.bind(false))
	multiplayer.connected_to_server.connect(_on_connected)
	active = true
	return OK


## The state is mostly the same text and numbers each time, so it packs well.
## Both ends must use the same method.
func _compress(peer: ENetMultiplayerPeer) -> void:
	peer.host.compress(ENetConnection.COMPRESS_RANGE_CODER)


## The host flies to another world, so every client must go there too.
func fly(world: String) -> void:
	if not active or not multiplayer.is_server():
		return
	# Nobody joins a world that is about to close.
	multiplayer.multiplayer_peer.refuse_new_connections = true
	_client_fly.rpc(world)


## Close the connection, so that the next game starts alone.
func close() -> void:
	if not active:
		return
	active = false
	multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()


func _exit_tree() -> void:
	close()


## The random name of this computer. It is made once and kept.
static func stored_identity(path: String = "user://identity.txt") -> String:
	var saved := FileAccess.get_file_as_string(path).strip_edges()
	if saved.length() == 32:
		return saved
	saved = Crypto.new().generate_random_bytes(16).hex_encode()
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(saved)
	return saved


func _on_connected() -> void:
	_server_hello.rpc_id(1, identity, sim.world)


func _on_peer_connected(id: int) -> void:
	if multiplayer.is_server():
		sim.add_player(id)


func _on_peer_disconnected(id: int) -> void:
	sim.remove_player(id)


func _on_lost(reached: bool) -> void:
	close()
	lost.emit(reached)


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
		_server_motion.rpc_id(1, p.pos.to_array(), p.sprinting, p.climbing, p.riding, p.face,
				p.gliding, p.warps, p.working)


func _connected() -> bool:
	return multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED


@rpc("any_peer", "call_remote", "reliable")
func _server_hello(token: String, world: String) -> void:
	if multiplayer.is_server() and token.length() <= 64:
		if world != sim.world:
			_client_fly.rpc_id(multiplayer.get_remote_sender_id(), sim.world)
			return
		sim.claim(multiplayer.get_remote_sender_id(), token)
		_full_timer = FULL_INTERVAL


@rpc("any_peer", "call_remote", "reliable")
func _server_action(action: Dictionary) -> void:
	if multiplayer.is_server():
		sim.submit(multiplayer.get_remote_sender_id(), action)
		_full_timer = FULL_INTERVAL


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _server_motion(pos: PackedFloat64Array, sprinting: bool, climbing: bool, riding: bool,
		face: Vector3, gliding: bool, warps: int, working: bool) -> void:
	if not multiplayer.is_server() or pos.size() != 3:
		return
	var id := multiplayer.get_remote_sender_id()
	# A place sent before the client heard that it was moved would move it back.
	if sim.players.has(id) and warps == sim.players[id].warps:
		sim.report_motion(id, DVec3.from_array(pos),
				sprinting, climbing, riding, face, gliding, working)


## The host runs the game, so it must send each player their messages.
func _forward_message(id: int, text: String) -> void:
	if active and multiplayer.is_server() and id in multiplayer.get_peers():
		_client_message.rpc_id(id, text)


@rpc("authority", "call_remote", "reliable")
func _client_message(text: String) -> void:
	sim.event.emit(local_id(), text)


@rpc("authority", "call_remote", "unreliable_ordered")
func _client_motion(state: Dictionary) -> void:
	if state.world == sim.world:
		sim.apply_motion(state, local_id())


@rpc("authority", "call_remote", "reliable")
func _client_state(state: Dictionary) -> void:
	if state.world == sim.world:
		sim.apply_snapshot(state, local_id())


@rpc("authority", "call_remote", "reliable")
func _client_fly(world: String) -> void:
	if Galaxy.exists(world):
		moved.emit(world)
