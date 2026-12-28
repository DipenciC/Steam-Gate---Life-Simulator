class_name ContentDB
extends RefCounted

# Loads all content from JSON text files in res://data/.

const DATA_ROOT := "res://data/"
const STAT_IDS := ["strength", "agility", "intelligence", "attunement", "charisma"]
const SKIN_TONES := ["pale", "fair", "olive", "brown", "dark"]
const HAIR_COLORS := ["black", "brown", "blond", "red", "grey"]
const HAIR_STYLES := ["short", "long", "braided", "curly"]
const ACCESSORIES := ["none", "glasses", "scarf", "goggles"]
const MONTH_NAMES := [
	"January", "February", "March", "April", "May", "June",
	"July", "August", "September", "October", "November", "December"
]
const STAT_NAMES := {
	"strength": "Strength",
	"agility": "Agility",
	"intelligence": "Intelligence",
	"attunement": "Attunement",
	"charisma": "Charisma",
}
const SPECIES_NAMES := {"human": "Human", "half_demon": "Half-Demon"}
const LOOK_NAMES := {
	"pale": "Pale", "fair": "Fair", "olive": "Olive", "brown": "Brown", "dark": "Dark",
	"black": "Black", "blond": "Blond", "red": "Red", "grey": "Grey",
	"short": "Short", "long": "Long", "braided": "Braided", "curly": "Curly",
	"none": "None", "glasses": "Glasses", "scarf": "Scarf", "goggles": "Brass goggles",
}

var events: Array = []
var world_events: Array = []
var activities: Array = []
var contact_actions: Array = []
var items: Array = []
var traits: Array = []
var traits_by_id: Dictionary = {}
var jobs: Array = []
var jobs_by_id: Dictionary = {}
var endings: Array = []
var origins: Array = []
var groups: Array = []
var groups_by_id: Dictionary = {}
var skills: Array = []
var skill_ranks: Array = []
var skill_thresholds: Array = []
var skill_names: Dictionary = {}


func load_all() -> void:
	events = []
	for path in _event_files():
		for ev in _load_json(path).get("events", []):
			events.append(ev)
	world_events = _load_json("world/world_events.json").get("events", [])
	activities = _load_json("activities/activities.json").get("activities", [])
	contact_actions = _load_json("contacts/actions.json").get("actions", [])
	items = _load_json("market/items.json").get("items", [])
	traits = _load_json("traits/traits.json").get("traits", [])
	for t in traits:
		traits_by_id[t["id"]] = t
	jobs = _load_json("jobs/jobs.json").get("paths", [])
	for j in jobs:
		jobs_by_id[j["id"]] = j
	endings = _load_json("endings/endings.json").get("endings", [])
	origins = _load_json("origins/origins.json").get("origins", [])
	groups = _load_json("groups/groups.json").get("groups", [])
	for g in groups:
		groups_by_id[g["id"]] = g
	var sk = _load_json("skills.json")
	skills = sk.get("skills", [])
	skill_ranks = sk.get("ranks", [])
	skill_thresholds = sk.get("thresholds", [])
	for s in skills:
		skill_names[s["id"]] = s["name"]


# Every JSON file in data/events/ is an event file.
func _event_files() -> Array:
	var out: Array = []
	var dir := DirAccess.open(DATA_ROOT + "events")
	if dir == null:
		return out
	for f in dir.get_files():
		if f.ends_with(".json"):
			out.append("events/" + f)
	out.sort()
	return out


func _load_json(rel_path: String):
	var f := FileAccess.open(DATA_ROOT + rel_path, FileAccess.READ)
	if f == null:
		push_error("Missing data file: " + rel_path)
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	if parsed == null:
		push_error("Bad JSON in data file: " + rel_path)
		return {}
	# JSON gives back floats. Turn whole numbers into ints so data behaves the
	# same as saved and loaded game state.
	return SaveSystem._normalize(parsed)


func stat_name(id: String) -> String:
	return String(STAT_NAMES.get(id, id))


func month_name(m: int) -> String:
	return String(MONTH_NAMES[clampi(m - 1, 0, 11)])


func skill_name(id: String) -> String:
	return String(skill_names.get(id, id))


func rank_name(rank_index: int) -> String:
	if rank_index <= 0:
		return "Not learned"
	return String(skill_ranks[clampi(rank_index - 1, 0, skill_ranks.size() - 1)])


func trait_name(id: String) -> String:
	if traits_by_id.has(id):
		return String(traits_by_id[id]["name"])
	return id


func activity_by_id(id: String) -> Dictionary:
	for a in activities:
		if a.id == id:
			return a
	return {}


func contact_action_by_id(id: String) -> Dictionary:
	for a in contact_actions:
		if a.id == id:
			return a
	return {}


func item_by_id(id: String) -> Dictionary:
	for it in items:
		if it.id == id:
			return it
	return {}


func event_by_id(id: String) -> Dictionary:
	for e in events:
		if e.id == id:
			return e
	for e in world_events:
		if e.id == id:
			return e
	return {}


func origin_by_id(id: String) -> Dictionary:
	for o in origins:
		if o.id == id:
			return o
	return {}


func look_name(id: String) -> String:
	return String(LOOK_NAMES.get(id, id))
