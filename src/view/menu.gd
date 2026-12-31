class_name GameMenu
extends CanvasLayer
## The start menu and the pause menu. It asks; the game does the work.

signal chosen(command: String, argument: String)
signal setting_changed(key: String, value: Variant)

var settings: Settings
## The game sets these so that the menu shows the right buttons.
var has_save := false
var recipes: Dictionary = {}
var buildings: Dictionary = {}
## Returns the lines of the skills page: {"text"} for a title, and {"text",
## "talent", "open"} for a talent.
var skill_rows := Callable()
## Returns the lines of the creature journal.
var creature_rows := Callable()

var page := ""
var _box: VBoxContainer
var _root := ColorRect.new()


func _ready() -> void:
	layer = 5
	_root.color = Color(0.02, 0.03, 0.07, 0.72)
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	_box = VBoxContainer.new()
	_box.custom_minimum_size.x = 340
	_box.add_theme_constant_override("separation", 8)
	center.add_child(_box)
	visible = false


func is_open() -> bool:
	return visible


## Show "start" or "pause".
func open(name: String) -> void:
	visible = true
	_show(name)


func close() -> void:
	visible = false
	page = ""


## Escape or B: go one level up.
func back() -> void:
	match page:
		"settings", "join":
			_show("start" if _first == "start" else "pause")
		"make", "skills", "creatures":
			_show("pause")
		"pause":
			chosen.emit("resume", "")


var _first := "start"


func _show(name: String) -> void:
	page = name
	if name == "start" or name == "pause":
		_first = name
	for child in _box.get_children():
		_box.remove_child(child)
		child.queue_free()
	match name:
		"start":
			_title("ATOS")
			if has_save:
				_button("Continue", func() -> void: chosen.emit("resume", ""))
				_button("New game (replaces the save)", func() -> void: chosen.emit("new", ""))
			else:
				_button("Start", func() -> void: chosen.emit("resume", ""))
			_button("Host co-op", func() -> void: chosen.emit("host", ""))
			_button("Join co-op", func() -> void: _show("join"))
			_button("Settings", func() -> void: _show("settings"))
			_button("Quit", func() -> void: chosen.emit("quit", ""))
		"pause":
			_title("Paused")
			_button("Resume", func() -> void: chosen.emit("resume", ""))
			_button("Make and build", func() -> void: _show("make"))
			_button("Skills", func() -> void: _show("skills"))
			_button("Creatures", func() -> void: _show("creatures"))
			_button("Return to the ship", func() -> void: chosen.emit("return", ""))
			_button("Settings", func() -> void: _show("settings"))
			_button("Save and quit", func() -> void: chosen.emit("quit", ""))
		"make":
			_title("Make and build")
			for id: String in recipes:
				_button("%s  (%s)" % [recipes[id].name, _cost(recipes[id])],
						func() -> void: chosen.emit("craft", id))
			for id: String in buildings:
				_button("Build %s  (%s)" % [String(buildings[id].name).to_lower(), _cost(buildings[id])],
						func() -> void: chosen.emit("build", id))
			_button("Back", back)
		"creatures":
			_title("Creatures")
			for row: String in creature_rows.call():
				var label := Label.new()
				label.text = row
				_box.add_child(label)
			_button("Back", back)
		"skills":
			_title("Skills")
			# Two columns keep every talent on a small screen.
			var columns := HBoxContainer.new()
			columns.add_theme_constant_override("separation", 16)
			_box.add_child(columns)
			var column: VBoxContainer
			for row: Dictionary in skill_rows.call():
				if not row.has("talent"):
					column = VBoxContainer.new()
					columns.add_child(column)
					var label := Label.new()
					label.text = row.text
					column.add_child(label)
					continue
				var button := Button.new()
				button.text = row.text
				button.disabled = not row.open
				var talent: String = row.talent
				button.pressed.connect(func() -> void: chosen.emit("learn", talent))
				column.add_child(button)
			_button("Learn again (at the ship)", func() -> void: chosen.emit("respec", ""))
			_button("Back", back)
		"join":
			_title("Join co-op")
			var address := LineEdit.new()
			address.text = "127.0.0.1"
			address.text_submitted.connect(func(text: String) -> void: chosen.emit("join", text))
			_box.add_child(address)
			_button("Join", func() -> void: chosen.emit("join", address.text))
			_button("Back", back)
		"settings":
			_title("Settings")
			_slider("Volume", "volume", 0.05)
			_slider("Look speed", "look_speed", 0.1)
			_switch("Look up and down reversed", "invert_y")
			_switch("Full screen", "fullscreen")
			_button("Back", back)
	_focus_first()


## Draw the skills again after a change.
func refresh_skills() -> void:
	if page == "skills":
		_show("skills")


func _cost(entry: Dictionary) -> String:
	var parts: Array[String] = []
	for item: String in entry.cost:
		parts.append("%d %s" % [entry.cost[item], item.replace("_", " ")])
	return ", ".join(parts)


func _title(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 34)
	_box.add_child(label)


func _button(text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	_box.add_child(button)


func _slider(text: String, key: String, step: float) -> void:
	var label := Label.new()
	label.text = text
	_box.add_child(label)
	var slider := HSlider.new()
	slider.min_value = Settings.RULES[key][1]
	slider.max_value = Settings.RULES[key][2]
	slider.step = step
	slider.value = settings.values[key]
	slider.value_changed.connect(func(value: float) -> void: setting_changed.emit(key, value))
	_box.add_child(slider)


func _switch(text: String, key: String) -> void:
	var box := CheckButton.new()
	box.text = text
	box.button_pressed = settings.values[key]
	box.toggled.connect(func(on: bool) -> void: setting_changed.emit(key, on))
	_box.add_child(box)


## A gamepad needs a selected control to start from.
func _focus_first() -> void:
	for child in _box.get_children():
		if child is Button or child is Slider or child is LineEdit:
			child.grab_focus()
			return
