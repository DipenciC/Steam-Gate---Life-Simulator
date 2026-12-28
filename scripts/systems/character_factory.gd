class_name CharacterFactory
extends RefCounted

# Rolls everything about a new character that the player does not choose:
# species, stat caps, traits, childhood growth, money, job, family, origin text.

const CAP_VALUES := [20, 40, 60, 80, 100]
const FAMILY_NAMES := ["Vell", "Harrow", "Bracken", "Tanner", "Mott", "Crane"]
const MOTHER_NAMES := ["Mara", "Elsa", "Tilda", "Nora", "Greta", "Anya"]
const FATHER_NAMES := ["Tobias", "Henrik", "Oswin", "Bram", "Kaspar", "Emil"]
const FRIEND_NAMES := ["Jory", "Lina", "Pell", "Edda", "Rook", "Mira", "Tobin", "Sela"]
const CHILD_NAMES_F := ["Wren", "Ada", "Ivy", "June", "Lark", "Pia"]
const CHILD_NAMES_M := ["Fenn", "Kit", "Otto", "Rex", "Toby", "Wynn"]
const START_YEAR := 600
# Starting reputation for contacts the player makes during life.
const FRIEND_REP := 30
const PARTNER_REP := 60
const CHILD_REP := 60


static func create(opts: Dictionary, db: ContentDB, rng: GameRNG) -> Dictionary:
	var age: int = clampi(int(opts.get("age", 0)), 0, 18)
	var name: String = String(opts.get("name", "")).strip_edges()
	if name == "":
		name = "Rowan"
	var species: String = "half_demon" if rng.next_float() < 0.5 else "human"
	var caps := _roll_caps(rng)

	# 1 to 3 random traits
	var trait_ids: Array = []
	var pool: Array = []
	for t in db.traits:
		pool.append(t["id"])
	var trait_count: int = rng.next_int(1, 3)
	for i in trait_count:
		var idx: int = rng.next_int(0, pool.size() - 1)
		trait_ids.append(pool[idx])
		pool.remove_at(idx)

	# Stats start at 0. Each year of chosen age adds a little childhood growth.
	var stats: Dictionary = {}
	for sid in db.STAT_IDS:
		stats[sid] = 0
	for y in age:
		for k in 2:
			var sid: String = db.STAT_IDS[rng.next_int(0, 4)]
			if int(stats[sid]) < int(caps[sid]):
				stats[sid] = int(stats[sid]) + 1

	var origin: Dictionary = db.origins[0]
	var origin_text: String = _origin_text(origin, age).replace("{parent}", "mother")

	var ch := {
		"name": name,
		"gender": String(opts.get("gender", "female")),
		"appearance": {
			"skin": String(opts.get("skin", "fair")),
			"hair_style": String(opts.get("hair_style", "short")),
			"hair_color": String(opts.get("hair_color", "brown")),
			"accessory": String(opts.get("accessory", "none")),
		},
		"species": species,
		"age": age,
		"birth_year": START_YEAR - age,
		"birth_month": 1,
		"origin_id": origin.id,
		"origin_text": origin_text,
		"stats": stats,
		"caps": caps,
		"essence": {"current": 100, "max": 100},
		"money_cogs": age * int(origin.get("starting_cogs_per_year", 15)),
		"traits": trait_ids,
		"skills": {},
		"job": _job_for_age(age),
		"months_in_job": 0,
		"inventory": {},
		"flags": {},
		"decisions": [],
		"contacts": _make_contacts(rng),
		"groups": {},
		"activity_actions_left": 2,
		"alive": true,
		"death": {},
	}
	return ch


static func _roll_caps(rng: GameRNG) -> Dictionary:
	# Balanced roll: total caps stay in a fair band, and at most one stat may be
	# very bad (cap 20).
	var fallback: Dictionary = {}
	for attempt in 300:
		var caps: Dictionary = {}
		var total: int = 0
		var low_count: int = 0
		for sid in ContentDB.STAT_IDS:
			var v: int = CAP_VALUES[rng.next_int(0, CAP_VALUES.size() - 1)]
			caps[sid] = v
			total += v
			if v <= 20:
				low_count += 1
		fallback = caps
		if total >= 230 and total <= 370 and low_count <= 1:
			return caps
	return fallback


static func _origin_text(origin: Dictionary, age: int) -> String:
	for band in origin.get("age_texts", []):
		if age >= int(band.get("min_age", 0)) and age <= int(band.get("max_age", 99)):
			return String(band.get("text", ""))
	return String(origin.get("description", ""))


static func _job_for_age(age: int) -> String:
	if age < 6:
		return "child"
	if age < 16:
		return "school"
	return "apprentice"


static func _make_contacts(rng: GameRNG) -> Array:
	var fam: String = FAMILY_NAMES[rng.next_int(0, FAMILY_NAMES.size() - 1)]
	var mother: String = MOTHER_NAMES[rng.next_int(0, MOTHER_NAMES.size() - 1)]
	var father: String = FATHER_NAMES[rng.next_int(0, FATHER_NAMES.size() - 1)]
	# Family starts with a little reputation (trust) built in.
	return [
		{"name": mother + " " + fam, "relation": "Mother", "word": "mother", "kind": "parent", "gender": "female", "look": make_look(rng, "female"), "rep": 20},
		{"name": father + " " + fam, "relation": "Father", "word": "father", "kind": "parent", "gender": "male", "look": make_look(rng, "male"), "rep": 20},
	]


# A contact the character meets or starts during life: friend, partner or child.
static func make_contact(kind: String, rng: GameRNG, year: int) -> Dictionary:
	var fam: String = FAMILY_NAMES[rng.next_int(0, FAMILY_NAMES.size() - 1)]
	if kind == "friend":
		var gender: String = "female" if rng.next_float() < 0.5 else "male"
		var nm: String = FRIEND_NAMES[rng.next_int(0, FRIEND_NAMES.size() - 1)]
		return {"name": nm + " " + fam, "relation": "Friend", "word": "friend", "kind": "friend", "gender": gender, "look": make_look(rng, gender), "rep": FRIEND_REP}
	if kind == "partner":
		var pg: String = "female" if rng.next_float() < 0.5 else "male"
		var pn: String = MOTHER_NAMES[rng.next_int(0, MOTHER_NAMES.size() - 1)] if pg == "female" else FATHER_NAMES[rng.next_int(0, FATHER_NAMES.size() - 1)]
		return {"name": pn + " " + fam, "relation": "Partner", "word": "partner", "kind": "partner", "gender": pg, "look": make_look(rng, pg), "rep": PARTNER_REP}
	var cg: String = "female" if rng.next_float() < 0.5 else "male"
	var cn: String = CHILD_NAMES_F[rng.next_int(0, CHILD_NAMES_F.size() - 1)] if cg == "female" else CHILD_NAMES_M[rng.next_int(0, CHILD_NAMES_M.size() - 1)]
	return {
		"name": cn + " " + fam,
		"relation": "Daughter" if cg == "female" else "Son",
		"word": "child", "kind": "child", "gender": cg, "look": make_look(rng, cg),
		"rep": CHILD_REP, "born_year": year,
	}


static func make_look(rng: GameRNG, gender: String) -> Dictionary:
	var styles: Array = ["long", "braided", "curly"] if gender == "female" else ["short"]
	var acc := "none"
	var roll: int = rng.next_int(0, 3)
	if gender == "female":
		if roll == 0:
			acc = "scarf"
		elif roll == 1:
			acc = "glasses"
	else:
		if roll == 0:
			acc = "goggles"
	return {
		"skin": String(ContentDB.SKIN_TONES[rng.next_int(0, ContentDB.SKIN_TONES.size() - 1)]),
		"hair_style": String(styles[rng.next_int(0, styles.size() - 1)]),
		"hair_color": String(ContentDB.HAIR_COLORS[rng.next_int(0, ContentDB.HAIR_COLORS.size() - 1)]),
		"accessory": acc,
	}
