class_name Settings
extends RefCounted
## The player's choices, kept in one file on this computer.

const DEFAULT_PATH := "user://settings.cfg"
## name -> [default, lowest, highest]. Switches have no range.
const RULES := {
	"volume": [1.0, 0.0, 1.0],
	"look_speed": [1.0, 0.2, 3.0],
	"invert_y": [false],
	"fullscreen": [false],
	"taught": [false],
}

var values := {}


func _init() -> void:
	for key: String in RULES:
		values[key] = RULES[key][0]


## Set a value. A wrong type is ignored and a number stays inside its range.
func put(key: String, value: Variant) -> void:
	if not RULES.has(key):
		return
	var rule: Array = RULES[key]
	if rule[0] is bool:
		if value is bool:
			values[key] = value
	elif value is float or value is int:
		values[key] = clampf(float(value), rule[1], rule[2])


## A missing or broken file leaves the defaults.
func read(path: String = DEFAULT_PATH) -> void:
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return
	for key: String in RULES:
		put(key, file.get_value("settings", key, values[key]))


func write(path: String = DEFAULT_PATH) -> Error:
	var file := ConfigFile.new()
	for key: String in values:
		file.set_value("settings", key, values[key])
	return file.save(path)
