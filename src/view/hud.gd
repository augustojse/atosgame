class_name Hud
extends CanvasLayer
## Bars, inventory, goal, prompt and messages.

var _bars := {}
var _info := Label.new()
var _goal := Label.new()
var _inventory := Label.new()
var _prompt := Label.new()
var _message := Label.new()
var _help := Label.new()
var _lesson := Label.new()
var _pad := false
var _message_time := 0.0


func _ready() -> void:
	var left := VBoxContainer.new()
	left.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	left.grow_vertical = Control.GROW_DIRECTION_BEGIN
	left.position = Vector2(20, -20)
	add_child(left)
	for spec in [["health", Color(0.90, 0.30, 0.35)], ["stamina", Color(0.95, 0.80, 0.30)],
			["water", Color(0.30, 0.65, 0.95)], ["food", Color(0.55, 0.80, 0.35)]]:
		var row := HBoxContainer.new()
		var name_label := _styled(Label.new(), 15)
		name_label.text = spec[0].capitalize()
		name_label.custom_minimum_size.x = 72
		row.add_child(name_label)
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(220, 14)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.show_percentage = false
		var fill := StyleBoxFlat.new()
		fill.bg_color = spec[1]
		var back := StyleBoxFlat.new()
		back.bg_color = Color(0, 0, 0, 0.45)
		bar.add_theme_stylebox_override("fill", fill)
		bar.add_theme_stylebox_override("background", back)
		row.add_child(bar)
		left.add_child(row)
		_bars[spec[0]] = bar
	_place(_goal, Control.PRESET_TOP_LEFT, Vector2(20, 14), 18)
	_place(_info, Control.PRESET_TOP_LEFT, Vector2(20, 44), 14)
	_place(_inventory, Control.PRESET_TOP_RIGHT, Vector2(-250, 14), 15)
	_place(_help, Control.PRESET_BOTTOM_RIGHT, Vector2(-390, -150), 12)
	_help.text = Controls.help_text(false)
	for label: Label in [_prompt, _message]:
		_styled(label, 20)
		label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.custom_minimum_size.x = 800
		add_child(label)
		label.position += Vector2(-400, -110 if label == _prompt else -170)
	_styled(_lesson, 22)
	_lesson.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_lesson.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lesson.custom_minimum_size.x = 800
	_lesson.modulate = Color(1.0, 0.92, 0.65)
	add_child(_lesson)
	_lesson.position += Vector2(-400, 90)


func _styled(label: Label, size: int) -> Label:
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("outline_size", 5)
	return label


func _place(label: Label, preset: Control.LayoutPreset, offset: Vector2, size: int) -> void:
	_styled(label, size)
	label.set_anchors_preset(preset)
	add_child(label)
	label.position += offset


## Build mode needs the room for its own keys.
func hide_help(hidden: bool) -> void:
	_help.modulate.a = 0.0 if hidden else 1.0


func toggle_help() -> void:
	_help.visible = not _help.visible


func show_message(text: String) -> void:
	_message.text = text
	_message_time = 4.0


func update(dt: float, sim: GameSim, id: int, prompt: String, speed: float, pad: bool = false,
		lesson: String = "") -> void:
	if pad != _pad:
		_pad = pad
		_help.text = Controls.help_text(pad)
	_lesson.text = lesson
	var p: Dictionary = sim.players[id]
	for key in _bars:
		_bars[key].value = p[key]
	_goal.text = sim.objective(id)
	if pad:
		# The goals name keys. A gamepad makes and repairs through other buttons.
		for key: String in ["(1)", "(3)", "(4)", "(F1)", "(F2)", "(F3)"]:
			_goal.text = _goal.text.replace(key, "(Start menu)")
		_goal.text = _goal.text.replace("(R)", "(Y)").replace("(E)", "(X)") \
				.replace("hold E", "hold X")
	var alt := sim.planet.altitude(p.pos)
	var lines := "%s, %s   %s   altitude %d m" % [sim.planet.config.name,
			sim.regions.data.regions[int(p.region)].name,
			"night" if sim.is_night_at(p.pos) else "day", roundi(alt)]
	if p.cold:
		lines += "   cold"
	if p.in_ship:
		lines += "   speed %d m/s" % roundi(speed)
	if sim.creature.warning_left > 0.0:
		lines += "\nThe %s is going to shake. Hold %s." % [sim.creature_config.name, Controls.label("use", pad)]
	_info.text = lines
	var bag := ""
	for item in p.inventory:
		bag += "%s  %d\n" % [String(item).capitalize(), p.inventory[item]]
	if p.flask > 0:
		bag += "Flask drinks  %d\n" % p.flask
	var fixed: Array = sim.repaired.keys()
	bag += "Repairs %d/%d" % [fixed.size(), sim.items.repairs.size()]
	_inventory.text = bag
	_prompt.text = prompt
	_message_time -= dt
	_message.visible = _message_time > 0.0
