class_name GameMenu
extends CanvasLayer
## The start menu and the pause menu. It asks; the game does the work.

signal chosen(command: String, argument: String)
signal setting_changed(key: String, value: Variant)

var settings: Settings
## The game sets these so that the menu shows the right buttons.
var has_save := false
var buildings: Dictionary = {}
var pieces: Dictionary = {}
## Returns the lines of the inventory page.
var inventory_rows := Callable()
## Returns the lines of the task page: {"text"}.
var task_rows := Callable()
## The lines of the star map.
var map_rows: Callable
## The offers of the trade station.
var station_rows: Callable
## The words on the survey log page: [title, text].
var log_words: Array = ["", ""]
## The rows that the inventory page shows now.
var shown_rows: Array = []
## Returns the lines of the skills page: {"text"} for a title, and {"text",
## "talent", "open"} for a talent.
var skill_rows := Callable()
## Returns the lines of the creature journal.
var creature_rows := Callable()

var page := ""
var _box: VBoxContainer
## A page that is taller than the screen scrolls.
var _scroll := ScrollContainer.new()
var _root := ColorRect.new()


func _ready() -> void:
	layer = 5
	_root.color = Color(0.02, 0.03, 0.07, 0.72)
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_root.add_child(_scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.add_child(center)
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
	_from_pause = false
	_show(name)


func close() -> void:
	visible = false
	page = ""


## Escape or B: go one level up.
func back() -> void:
	match page:
		"settings", "join":
			_show("start" if _first == "start" else "pause")
		"skills", "creatures", "tasks":
			_show("pause")
		"log", "map", "station":
			chosen.emit("resume", "")
		"inventory", "build":
			if _first == "pause" and _from_pause:
				_show("pause")
			else:
				chosen.emit("resume", "")
		"pause":
			chosen.emit("resume", "")


var _first := "start"
## The inventory and build pages go back to where they came from.
var _from_pause := false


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
			_button("Inventory", func() -> void: _open_from_pause("inventory"))
			_button("Build", func() -> void: _open_from_pause("build"))
			_button("Tasks", func() -> void: _show("tasks"))
			_button("Skills", func() -> void: _show("skills"))
			_button("Creatures", func() -> void: _show("creatures"))
			_button("Photo view", func() -> void: chosen.emit("photo", ""))
			_button("Return to the ship", func() -> void: chosen.emit("return", ""))
			_button("Settings", func() -> void: _show("settings"))
			_button("Save and quit", func() -> void: chosen.emit("quit", ""))
		"inventory":
			_title("Inventory")
			shown_rows = inventory_rows.call()
			# Two columns keep every line on a small screen.
			var sides := HBoxContainer.new()
			sides.add_theme_constant_override("separation", 32)
			_box.add_child(sides)
			var side := VBoxContainer.new()
			sides.add_child(side)
			for row: Dictionary in shown_rows:
				if row.text == "Make:":
					side = VBoxContainer.new()
					sides.add_child(side)
				if not row.has("command"):
					var label := Label.new()
					label.text = row.text
					side.add_child(label)
					continue
				var button := Button.new()
				button.text = row.text
				button.disabled = not row.open
				var command: String = row.command
				var argument: String = row.argument
				button.pressed.connect(func() -> void: chosen.emit(command, argument))
				side.add_child(button)
			_button("Close", back)
		"build":
			_title("Build")
			var sides := HBoxContainer.new()
			sides.add_theme_constant_override("separation", 32)
			_box.add_child(sides)
			var camp := _column(sides, "Camp")
			for id: String in buildings:
				_entry(camp, "%s  (%s)" % [buildings[id].name, cost_text(buildings[id])], "build", id)
			_entry(camp, "Pick up the camp item near you", "pick_up", "")
			# One column for each material, so that all pieces fit on the screen.
			var by_material := {}
			for id: String in pieces:
				# A single thing, such as a table, goes to the camp column.
				var material := id.get_slice("_", 0)
				if material == id:
					_entry(camp, "%s  (%s)" % [pieces[id].name, cost_text(pieces[id])], "piece", id)
					continue
				if not by_material.has(material):
					by_material[material] = _column(sides, "%s pieces" % material.capitalize())
				# The column names the material, so the button does not.
				var short := String(pieces[id].name).substr(String(pieces[id].name).find(" ") + 1)
				_entry(by_material[material], "%s  (%s)" % [short.capitalize(), cost_text(pieces[id])],
						"piece", id)
			_button("Close", back)
		"tasks":
			_title("Tasks")
			for row: String in task_rows.call():
				var label := Label.new()
				label.text = row
				_box.add_child(label)
			_button("Back", back)
		"station":
			_title("Trade station")
			shown_rows = station_rows.call()
			for row: Dictionary in shown_rows:
				if not row.has("argument"):
					var label := Label.new()
					label.text = row.text
					_box.add_child(label)
					continue
				var button := Button.new()
				button.text = row.text
				button.disabled = not row.open
				var offer: String = row.argument
				button.pressed.connect(func() -> void: chosen.emit("trade", offer))
				_box.add_child(button)
			_button("Close", back)
		"map":
			_title("Star map")
			for row: Dictionary in map_rows.call():
				if not row.has("argument"):
					var label := Label.new()
					label.text = row.text
					_box.add_child(label)
					continue
				var button := Button.new()
				button.text = row.text
				button.disabled = not row.open
				var to: String = row.argument
				button.pressed.connect(func() -> void: chosen.emit("travel", to))
				_box.add_child(button)
			_button("Close", back)
		"log":
			_title(log_words[0])
			var words := Label.new()
			words.text = log_words[1]
			words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_box.add_child(words)
			_button("Close", back)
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
	# Start at the top, also when the first button is at the bottom.
	_scroll.set_deferred("scroll_vertical", 0)


## Draw the skills again after a change.
func refresh_skills() -> void:
	if page == "skills":
		_show("skills")


func _open_from_pause(name: String) -> void:
	_from_pause = true
	_show(name)


func _column(parent: Control, title: String) -> VBoxContainer:
	var column := VBoxContainer.new()
	parent.add_child(column)
	var label := Label.new()
	label.text = title
	column.add_child(label)
	return column


func _entry(column: VBoxContainer, text: String, command: String, argument: String) -> void:
	var button := Button.new()
	button.text = text
	button.pressed.connect(func() -> void: chosen.emit(command, argument))
	column.add_child(button)


## Draw the inventory again after a change.
func refresh_station() -> void:
	_show("station")


func refresh_inventory() -> void:
	if page == "inventory":
		_show("inventory")


static func cost_text(entry: Dictionary) -> String:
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
	var first := _first_control(_box)
	if first != null:
		first.grab_focus()


func _first_control(node: Node) -> Control:
	for child in node.get_children():
		if (child is Button and not child.disabled) or child is Slider or child is LineEdit:
			return child
		var inner := _first_control(child)
		if inner != null:
			return inner
	return null
