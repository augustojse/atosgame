class_name GameData
extends RefCounted
## Loads tuning values from res://data/*.json.


static func load_json(file: String) -> Dictionary:
	var text := FileAccess.get_file_as_string("res://data/%s.json" % file)
	var parsed: Variant = JSON.parse_string(text)
	assert(parsed is Dictionary, "data/%s.json is missing or not a JSON object" % file)
	return parsed
