class_name SaveSystem
extends RefCounted

# Saves and loads game state as JSON text files in the user data folder.

const DEFAULT_DIR := "user://saves"


static func slot_path(slot: int, dir: String = DEFAULT_DIR) -> String:
	return "%s/slot_%d.json" % [dir, slot]


static func autosave_path(dir: String = DEFAULT_DIR) -> String:
	return "%s/autosave.json" % dir


static func _ensure_dir(dir: String) -> void:
	if dir == "":
		return
	DirAccess.make_dir_recursive_absolute(dir)


static func write_state(state: Dictionary, path: String) -> bool:
	_ensure_dir(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(state, " "))
	f.close()
	return true


static func read_state(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var txt := FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(txt)
	if not (parsed is Dictionary):
		return {}
	return _normalize(parsed)


static func _normalize(value):
	# JSON numbers come back as floats. Whole numbers become ints again.
	match typeof(value):
		TYPE_FLOAT:
			if is_finite(value) and value == floor(value) and absf(value) < 9.0e15:
				return int(value)
			return value
		TYPE_DICTIONARY:
			var out: Dictionary = {}
			for k in value:
				out[k] = _normalize(value[k])
			return out
		TYPE_ARRAY:
			var arr: Array = []
			for item in value:
				arr.append(_normalize(item))
			return arr
		_:
			return value


static func summary(path: String) -> Dictionary:
	# Small description of a save file, for slot buttons.
	var data := read_state(path)
	if data.is_empty() or not data.has("character"):
		return {"exists": false}
	var ch: Dictionary = data.character
	var w: Dictionary = data.get("world", {})
	return {
		"exists": true,
		"name": String(ch.get("name", "?")),
		"age": int(ch.get("age", 0)),
		"year": int(w.get("year", 600)),
		"month": int(w.get("month", 1)),
		"alive": bool(ch.get("alive", true)),
	}
