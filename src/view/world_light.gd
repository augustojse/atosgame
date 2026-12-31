class_name WorldLight
extends Node3D
## Light that changes around the player: cloud shadows, contact shadows, lamps
## on glowing plants and a suit lamp at night. The sun and sky stay in main.gd.

const GLOW_LAMPS := 8
const GLOW_REACH_M := 45.0
const LAMP_REFRESH_S := 0.4
## Shadow of a full cloud, as a share of the light that it removes.
const CLOUD_DARK := 0.38
## Metres per second that the cloud shadows move.
const CLOUD_DRIFT := Vector3(6.0, 0.0, 3.0)

var _lamps: Array[OmniLight3D] = []
var _spots: Array = []
var _suit := OmniLight3D.new()
var _next := 0.0


## Command line switches (after "--") that turn a part off, to measure its cost.
func setup(env: Environment, sun: DirectionalLight3D) -> void:
	var off := OS.get_cmdline_user_args()
	env.ssao_enabled = not off.has("--no-ssao")
	env.ssao_radius = 1.5
	env.ssao_intensity = 2.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_blend_splits = not off.has("--no-shadow-blend")
	sun.directional_shadow_max_distance = 320.0
	for i in GLOW_LAMPS:
		var lamp := OmniLight3D.new()
		lamp.omni_range = 9.0
		lamp.visible = false
		add_child(lamp)
		_lamps.append(lamp)
	_suit.light_color = Color(1.0, 0.92, 0.80)
	_suit.omni_range = 12.0
	_suit.visible = false
	add_child(_suit)


## `daylight` is 0 at night and 1 in the day.
func update(daylight: float, view: PlanetView, player: DVec3, origin: DVec3, clock: float) -> void:
	var altitude := view.planet.altitude(player)
	var low := 1.0 - smoothstep(400.0, 900.0, altitude)
	RenderingServer.global_shader_parameter_set("cloud_origin",
			origin.to_v3() + CLOUD_DRIFT * clock)
	RenderingServer.global_shader_parameter_set("cloud_strength", CLOUD_DARK * daylight * low)

	var dark := 1.0 - daylight
	var up := player.normalized().to_v3()
	_suit.visible = dark > 0.05
	_suit.position = player.sub(origin).to_v3() + up * 2.6
	_suit.light_energy = 0.9 * dark

	if clock >= _next or clock < _next - LAMP_REFRESH_S:
		_next = clock + LAMP_REFRESH_S
		_spots = view.glow_spots(player, GLOW_REACH_M, GLOW_LAMPS) if dark > 0.05 else []
	for i in _lamps.size():
		var lamp := _lamps[i]
		lamp.visible = i < _spots.size() and dark > 0.05
		if not lamp.visible:
			continue
		var pos: DVec3 = _spots[i][0]
		lamp.position = pos.sub(origin).to_v3() + pos.normalized().to_v3() * 1.2
		lamp.light_color = _spots[i][1]
		lamp.light_energy = dark * (1.4 + 0.3 * sin(clock * 2.0 + pos.x))
