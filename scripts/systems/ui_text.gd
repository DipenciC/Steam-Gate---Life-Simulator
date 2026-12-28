class_name UiText
extends RefCounted

# UI text lives in data/strings.json so it can be translated later.

static var _strings: Dictionary = {}
static var _loaded: bool = false


static func t(key: String) -> String:
	if not _loaded:
		_loaded = true
		var f := FileAccess.open("res://data/strings.json", FileAccess.READ)
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				_strings = SaveSystem._normalize(parsed)
	return String(_strings.get(key, key))
