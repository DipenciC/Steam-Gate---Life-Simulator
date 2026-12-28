class_name Game
extends RefCounted

# All game rules for the thin slice. The UI calls this class; it never holds rules.
# State is one Dictionary, so it saves and loads as JSON.

const START_YEAR := 600
const START_MONTH := 1
const WIDE_STEP_MONTHS := 3
const STORY_START_YEAR := 604
const ACTIONS_PER_MONTH := 3
const LIVING_COST_COGS := 100
const MAX_TRAITS := 6

var db: ContentDB
var state: Dictionary = {}
var rng: GameRNG


func _init(database: ContentDB) -> void:
	db = database
	rng = GameRNG.new()


# ---------------------------------------------------------------- new game --

func new_game(opts: Dictionary, seed_value: int = -1) -> void:
	if seed_value < 0:
		seed_value = int(Time.get_unix_time_from_system()) ^ ((Time.get_ticks_msec() & 0xFFFF) << 8)
	rng.set_seed(seed_value)
	var ch := CharacterFactory.create(opts, db, rng)
	state = {
		"version": 1,
		"rng_state": rng.state,
		"world": {"year": START_YEAR, "month": START_MONTH, "news": [], "fired_world_events": []},
		"character": ch,
		"event_last_used": {},
		"pending_events": [],
		"event_index": 0,
		"outcome": {},
		"ending_id": "",
		"last_recap": [],
		"month_recap": [],
	}
	var origin: Dictionary = db.origin_by_id(ch.origin_id)
	state.last_recap = [
		ch.origin_text,
		"You are %s, age %d, living in %s of Steam Gate. The year is %d." % [ch.name, int(ch.age), origin.get("name", "the city"), START_YEAR],
	]
	_check_goal(state.last_recap)
	_sync_rng()


# ----------------------------------------------------------------- helpers --

func get_char() -> Dictionary:
	return state.character


func world() -> Dictionary:
	return state.world


func abs_month() -> int:
	return (int(state.world.year) - START_YEAR) * 12 + (int(state.world.month) - 1)


func date_text() -> String:
	return "%s %d" % [db.month_name(int(state.world.month)), int(state.world.year)]


func is_alive() -> bool:
	return bool(get_char().get("alive", false))


func occupation_name() -> String:
	return String(db.jobs_by_id.get(get_char().get("job", ""), {}).get("name", "No work"))


func _sync_rng() -> void:
	if not state.is_empty():
		state["rng_state"] = rng.state


# --------------------------------------------------------------- advancing --

# Time step. Before the story years, one advance is 3 months. From year 604
# (the 6th District Incident and the story that follows), one advance is 1
# month.
func step_months() -> int:
	if int(state.world.year) >= STORY_START_YEAR:
		return 1
	return WIDE_STEP_MONTHS


func advance_label() -> String:
	var n: int = step_months()
	if n <= 1:
		return UiText.t("life.advance_one")
	return UiText.t("life.advance_many") % n


# One full player step (3 months in the quiet years, 1 month in story years).
func advance_step() -> Dictionary:
	return _advance_months(step_months())


# One calendar month.
func advance_month() -> Dictionary:
	return _advance_months(1)


func _advance_months(n: int) -> Dictionary:
	if not is_alive():
		return {"ok": false, "reason": "dead"}
	if has_pending_event():
		return {"ok": false, "reason": "pending_event"}
	state.month_recap = []
	state.outcome = {}
	state.pending_events = []
	state.event_index = 0
	var recap: Array = []
	var pay_total: int = 0
	var cost_total: int = 0
	var unpaid: int = 0
	var done: int = 0
	for i in n:
		var tick: Dictionary = _tick_month(recap)
		done += 1
		pay_total += int(tick.pay)
		cost_total += int(tick.cost)
		unpaid += int(tick.unpaid)
		if not is_alive():
			break
		# A world event stops the step at its month.
		_queue_world_events()
		if not state.pending_events.is_empty():
			break
	if done > 1:
		recap.insert(0, "%d months pass." % done)
	if pay_total > 0:
		recap.append("Work pay: +%d Cogs." % pay_total)
	if cost_total > 0:
		recap.append("Food and rent: -%d Cogs." % cost_total)
	if unpaid > 0:
		if unpaid == 1:
			recap.append("Money is short. Food and rent go unpaid this month.")
		else:
			recap.append("Money is short. Food and rent go unpaid for %d months." % unpaid)
	_check_goal(recap)
	state.last_recap = recap
	if not is_alive():
		_sync_rng()
		return {"ok": true, "months": done, "died": true}
	# A new step: the activity pool refills.
	var ch := get_char()
	ch.activity_actions_left = ACTIONS_PER_MONTH
	# Random events fill the step. A world-event month gets 2 more (3 total).
	for i in 2:
		_queue_random_event()
	if state.pending_events.is_empty():
		if done == 1:
			recap.append("A quiet month. Nothing important happens.")
		else:
			recap.append("A quiet stretch. Nothing important happens.")
	_sync_rng()
	return {"ok": true, "months": done, "died": false}


# One calendar month inside an advance: date, birthday, work, pay, growth.
func _tick_month(recap: Array) -> Dictionary:
	var out := {"pay": 0, "cost": 0, "unpaid": 0}
	# 1. Date moves one month.
	state.world.month = int(state.world.month) + 1
	if int(state.world.month) > 12:
		state.world.month = 1
		state.world.year = int(state.world.year) + 1

	# 2. Birthday and old age.
	var ch := get_char()
	if int(state.world.month) == int(ch.birth_month):
		ch.age = int(ch.age) + 1
		recap.append("You turn %d years old." % int(ch.age))
		if int(ch.age) <= 18:
			_grow_for_age(ch, recap)
		_check_old_age()
		if not is_alive():
			return out

	# 3. Path changes by age (child -> student -> apprentice).
	_auto_path_for_age()
	var job: Dictionary = db.jobs_by_id.get(ch.job, {})

	# 4. Income and living cost.
	if int(ch.money_cogs) < 0:
		ch.money_cogs = 0
	if int(job.get("income_cogs", 0)) > 0:
		ch.money_cogs = int(ch.money_cogs) + int(job.income_cogs)
		out.pay = int(job.income_cogs)
	if int(ch.age) >= 16:
		if int(ch.money_cogs) >= LIVING_COST_COGS:
			ch.money_cogs = int(ch.money_cogs) - LIVING_COST_COGS
			out.cost = LIVING_COST_COGS
		else:
			ch.money_cogs = 0
			out.unpaid = 1
	ch.months_in_job = int(ch.months_in_job) + 1

	# 5. Job teaches its skills slowly.
	for sid in job.get("skills", []):
		var silent: Array = []
		_apply_effects({"skills_xp": {sid: 1}}, silent)

	# 6. Essence slowly returns. Half-Demons regenerate faster.
	var regen: int = 3 if ch.species == "half_demon" else 1
	if int(ch.essence.current) < int(ch.essence.max):
		ch.essence.current = mini(int(ch.essence.max), int(ch.essence.current) + regen)

	# 7. Promotion check.
	_check_promotion(recap)
	return out


# Children gain a little each year. This matches the growth at creation.
func _grow_for_age(ch: Dictionary, recap: Array) -> void:
	var gains: Dictionary = {}
	for k in 2:
		var sid: String = ContentDB.STAT_IDS[rng.next_int(0, ContentDB.STAT_IDS.size() - 1)]
		if int(ch.stats[sid]) < int(ch.caps[sid]):
			ch.stats[sid] = int(ch.stats[sid]) + 1
			gains[sid] = int(gains.get(sid, 0)) + 1
	var parts: Array = []
	for sid in ContentDB.STAT_IDS:
		if gains.has(sid):
			parts.append("%s +%d" % [db.stat_name(String(sid)), int(gains[sid])])
	if not parts.is_empty():
		recap.append("You grew: %s." % ", ".join(parts))


func _auto_path_for_age() -> void:
	var ch := get_char()
	if ch.job == "child" and int(ch.age) >= 6:
		ch.job = "school"
		ch.months_in_job = 0
	elif ch.job == "school" and int(ch.age) >= 16:
		ch.job = "apprentice"
		ch.months_in_job = 0


func _check_old_age() -> void:
	var ch := get_char()
	var age: int = int(ch.age)
	var chance := clampf(float(age - 65) * 0.02, 0.0, 0.92)
	if rng.next_float() < chance:
		_die("old_age")


func _check_promotion(recap: Array) -> void:
	var ch := get_char()
	var job: Dictionary = db.jobs_by_id.get(ch.job, {})
	var after: int = int(job.get("promote_after_months", 0))
	if after <= 0:
		return
	if int(ch.months_in_job) < after:
		return
	for sid in job.get("requires_skill", {}):
		if skill_rank(sid) < int(job.requires_skill[sid]):
			return
	var next_list: Array = job.get("next", [])
	if next_list.is_empty():
		return
	var next_job: Dictionary = db.jobs_by_id.get(next_list[0], {})
	if next_job.is_empty():
		return
	if int(ch.age) < int(next_job.get("min_age", 0)):
		return
	ch.job = next_job.id
	ch.months_in_job = 0
	var lines: Array = []
	var bonus: Dictionary = {}
	for sid in next_job.get("raises", []):
		bonus[sid] = 2
	if not bonus.is_empty():
		_apply_effects({"stats": bonus}, lines)
	recap.append("Promotion: you are now %s." % next_job.name)
	ch.decisions.append({"year": int(state.world.year), "month": int(state.world.month), "text": "Promoted to %s." % next_job.name})


# ------------------------------------------------------------------- death --

func _die(cause: String) -> void:
	var ch := get_char()
	if not is_alive():
		return
	ch.alive = false
	ch.death = {"cause": cause, "year": int(state.world.year), "month": int(state.world.month)}
	state.ending_id = _pick_ending(cause)


func _pick_ending(cause: String) -> String:
	for e in db.endings:
		if e.cause == cause:
			return e.id
	for e in db.endings:
		if e.cause == "any":
			return e.id
	return ""


func ending() -> Dictionary:
	for e in db.endings:
		if e.id == state.ending_id:
			return e
	return {}


func ending_text() -> String:
	var e := ending()
	if e.is_empty():
		return ""
	var ch := get_char()
	return String(e.text).replace("{name}", String(ch.name)).replace("{age}", str(int(ch.age))).replace("{job}", occupation_name())


# ------------------------------------------------------------------ events --

func _fill(text: String, parent_word: String) -> String:
	var ch := get_char()
	var mother_name := parent_word
	var father_name := "father"
	for c in ch.contacts:
		if String(c.get("word", "")) == "mother":
			mother_name = String(c.name)
		elif String(c.get("word", "")) == "father":
			father_name = String(c.name)
	return text.replace("{name}", String(ch.name)).replace("{parent}", parent_word).replace("{mother}", mother_name).replace("{father}", father_name).replace("{age}", str(int(ch.age)))


func _fill_event(ev: Dictionary) -> void:
	var pw := "mother"
	ev["title"] = _fill(String(ev.get("title", "")), pw)
	ev["text"] = _fill(String(ev.get("text", "")), pw)
	for c in ev.get("choices", []):
		c["label"] = _fill(String(c.get("label", "")), pw)
		for key in ["success", "failure"]:
			if c.has(key) and c[key] is Dictionary:
				c[key]["text"] = _fill(String(c[key].get("text", "")), pw)
	if ev.has("news_text"):
		ev["news_text"] = _fill(String(ev.news_text), pw)


func _condition_ok(cond: Dictionary) -> bool:
	var ch := get_char()
	var year: int = int(state.world.year)
	var month: int = int(state.world.month)
	if cond.has("min_age") and int(ch.age) < int(cond.min_age):
		return false
	if cond.has("max_age") and int(ch.age) > int(cond.max_age):
		return false
	if cond.has("min_year") and year < int(cond.min_year):
		return false
	if cond.has("max_year") and year > int(cond.max_year):
		return false
	if cond.has("month") and month != int(cond.month):
		return false
	if cond.has("months") and not cond.months.has(month):
		return false
	if cond.has("species") and ch.species != cond.species:
		return false
	if cond.has("job"):
		if cond.job is String:
			if ch.job != cond.job:
				return false
		elif not cond.job.has(ch.job):
			return false
	if cond.has("not_job"):
		if cond.not_job is String:
			if ch.job == cond.not_job:
				return false
		elif cond.not_job.has(ch.job):
			return false
	if cond.has("trait") and not ch.traits.has(cond.trait):
		return false
	if cond.has("flag") and not bool(ch.flags.get(cond.flag, false)):
		return false
	if cond.has("not_flag") and bool(ch.flags.get(cond.not_flag, false)):
		return false
	return true


func _cooldown_ok(ev: Dictionary) -> bool:
	var last: int = int(state.event_last_used.get(ev.id, -99999))
	var cd: int = int(ev.get("cooldown_months", 12))
	return abs_month() - last >= cd


func _in_pending(id: String) -> bool:
	for ev in state.pending_events:
		if ev.id == id:
			return true
	return false


func _queue_world_events() -> void:
	var w: Dictionary = state.world
	for we in db.world_events:
		if int(we.year) != int(w.year) or int(we.month) != int(w.month):
			continue
		if w.fired_world_events.has(we.id):
			continue
		w.fired_world_events.append(we.id)
		var ev_copy: Dictionary = we.duplicate(true)
		_fill_event(ev_copy)
		state.pending_events.append(ev_copy)
		w.news.append({
			"year": int(w.year),
			"month": int(w.month),
			"title": String(we.title),
			"text": String(we.get("news_text", "")),
		})


func _queue_random_event() -> bool:
	var pool: Array = []
	var any_pool: Array = []
	for ev in db.events:
		if not _condition_ok(ev.get("conditions", {})):
			continue
		if _in_pending(String(ev.id)):
			continue
		any_pool.append(ev)
		if _cooldown_ok(ev):
			pool.append(ev)
	# If every fitting event is still on cooldown, reuse one anyway. This
	# avoids long quiet stretches that stop the story.
	if pool.is_empty():
		pool = any_pool
	if pool.is_empty():
		return false
	var chosen: Dictionary = rng.weighted_pick(pool)
	var copy: Dictionary = chosen.duplicate(true)
	copy["weight"] = int(chosen.get("weight", 1))
	_fill_event(copy)
	state.pending_events.append(copy)
	return true


func has_pending_event() -> bool:
	return is_alive() and int(state.event_index) < state.pending_events.size()


func current_event() -> Dictionary:
	if not has_pending_event():
		return {}
	return state.pending_events[int(state.event_index)]


func has_outcome() -> bool:
	return not state.outcome.is_empty()


func choice_visible(choice: Dictionary) -> bool:
	var ch := get_char()
	var req: Dictionary = choice.get("requires", {})
	if req.has("min_money") and int(ch.money_cogs) < int(req.min_money):
		return false
	if req.has("trait") and not ch.traits.has(req.trait):
		return false
	if req.has("skill"):
		for sid in req.skill:
			if skill_rank(String(sid)) < int(req.skill[sid]):
				return false
	if req.has("job"):
		if req.job is String:
			if ch.job != req.job:
				return false
		elif not req.job.has(ch.job):
			return false
	return true


func visible_choices() -> Array:
	var out: Array = []
	var ev := current_event()
	if ev.is_empty():
		return out
	var choices: Array = ev.get("choices", [])
	for i in choices.size():
		if choice_visible(choices[i]):
			out.append(i)
	return out


# A choice with a stat is a skill check, not a roll. The stat must reach
# the choice's difficulty. The player sees both numbers before choosing.
func stat_check(choice: Dictionary) -> Dictionary:
	var ch := get_char()
	var stat: String = String(choice.get("stat", ""))
	if stat == "":
		return {"has_stat": false, "pass": true, "value": 0, "need": 0}
	var value: int = int(ch.stats.get(stat, 0))
	var need: int = int(choice.get("difficulty", 5))
	return {"has_stat": true, "pass": value >= need, "value": value, "need": need}


func resolve_choice(choice_index: int) -> Dictionary:
	if not has_pending_event() or has_outcome():
		return {"ok": false}
	var ev := current_event()
	var choices: Array = ev.get("choices", [])
	if choice_index < 0 or choice_index >= choices.size():
		return {"ok": false}
	var choice: Dictionary = choices[choice_index]
	if not choice_visible(choice):
		return {"ok": false}
	var ch := get_char()
	var lines: Array = []
	var success: bool = true
	var checked: bool = false
	var had: int = 0
	var need: int = 0
	if choice.has("stat"):
		checked = true
		var ck: Dictionary = stat_check(choice)
		success = bool(ck.pass)
		had = int(ck.value)
		need = int(ck.need)
	if int(choice.get("cost_cogs", 0)) > 0:
		var cost := int(choice.cost_cogs)
		ch.money_cogs = maxi(0, int(ch.money_cogs) - cost)
		lines.append("Cogs -%d" % cost)
	var outcome: Dictionary = choice.get("success", {}) if success else choice.get("failure", {})
	_apply_effects(outcome.get("effects", {}), lines)
	ch.decisions.append({
		"year": int(state.world.year),
		"month": int(state.world.month),
		"text": "%s: %s" % [ev.title, choice.label],
	})
	state.event_last_used[ev.id] = abs_month()
	_check_goal(lines)
	state.outcome = {
		"success": success,
		"checked": checked,
		"stat": String(choice.get("stat", "")),
		"had": had,
		"need": need,
		"image": String(ev.get("image", "street")),
		"title": ev.title,
		"text": String(outcome.get("text", "")),
		"lines": lines,
		"died": not is_alive(),
		"choice_label": String(choice.label),
	}
	_sync_rng()
	return {"ok": true, "success": success, "had": had, "need": need}


func continue_after_outcome() -> void:
	if state.outcome.is_empty():
		return
	state.outcome = {}
	state.event_index = int(state.event_index) + 1
	if int(state.event_index) >= state.pending_events.size():
		state.pending_events = []
		state.event_index = 0


# ----------------------------------------------------------------- effects --

func _apply_effects(effects: Dictionary, lines: Array) -> void:
	if effects.is_empty():
		return
	var ch := get_char()
	if effects.has("stats"):
		for sid in effects.stats:
			var amt := int(effects.stats[sid])
			var before: int = int(ch.stats.get(sid, 0))
			var cap: int = int(ch.caps.get(sid, 100))
			var after: int = clampi(before + amt, 0, cap)
			ch.stats[sid] = after
			if after > before:
				lines.append("%s +%d" % [db.stat_name(sid), after - before])
			elif amt > 0 and before >= cap:
				lines.append("%s is at its cap (%d)" % [db.stat_name(sid), cap])
	if effects.has("skills_xp"):
		for sid in effects.skills_xp:
			var amt := int(effects.skills_xp[sid])
			var before_rank := skill_rank(String(sid))
			ch.skills[sid] = int(ch.skills.get(sid, 0)) + amt
			var after_rank := skill_rank(String(sid))
			if after_rank > before_rank:
				lines.append("%s: %s" % [db.skill_name(String(sid)), db.rank_name(after_rank)])
	if effects.has("essence"):
		var amt := int(effects.essence)
		var before: int = int(ch.essence.current)
		ch.essence.current = clampi(before + amt, 0, int(ch.essence.max))
		var diff: int = int(ch.essence.current) - before
		if diff != 0:
			lines.append("Essence %s%d" % ["+" if diff > 0 else "", diff])
	if effects.has("money"):
		var amt := int(effects.money)
		var before: int = int(ch.money_cogs)
		var after: int = maxi(0, before + amt)
		ch.money_cogs = after
		var diff: int = after - before
		if diff != 0:
			lines.append("Cogs %s%d" % ["+" if diff > 0 else "", diff])
	if effects.has("flags"):
		for k in effects.flags:
			ch.flags[k] = effects.flags[k]
	if effects.has("clear_flags"):
		for k in effects.clear_flags:
			ch.flags.erase(String(k))
	if effects.has("add_traits"):
		for tid in effects.add_traits:
			if not ch.traits.has(tid) and ch.traits.size() < MAX_TRAITS:
				ch.traits.append(tid)
				lines.append("New trait: %s" % db.trait_name(String(tid)))
	if effects.has("remove_traits"):
		for tid in effects.remove_traits:
			if ch.traits.has(tid):
				ch.traits.erase(tid)
				lines.append("Trait lost: %s" % db.trait_name(String(tid)))
	if effects.has("job"):
		ch.job = String(effects.job)
		ch.months_in_job = 0
		var jn: String = String(db.jobs_by_id.get(ch.job, {}).get("name", ch.job))
		lines.append("New work: %s" % jn)
	if not is_alive():
		return
	var cause := ""
	if effects.has("death_cause"):
		cause = String(effects.death_cause)
	if bool(effects.get("death", false)) and cause == "":
		cause = "violent"
	if cause != "":
		_die(cause)
	elif int(ch.essence.current) <= 0:
		_die("essence")


# ----------------------------------------------------------------- actions --

func activity_unlocked(act: Dictionary) -> bool:
	return int(get_char().age) >= int(act.get("min_age", 0))


func activity_lock_age(act: Dictionary) -> int:
	return int(act.get("min_age", 0))


func activities_for_age() -> Array:
	var out: Array = []
	for act in db.activities:
		if activity_unlocked(act):
			out.append(act)
	return out


func do_activity(activity_id: String) -> Dictionary:
	var ch := get_char()
	if not is_alive():
		return {"ok": false, "message": "Your story has ended."}
	if int(ch.activity_actions_left) <= 0:
		return {"ok": false, "message": "No activity actions left. Advance to get more."}
	var act: Dictionary = db.activity_by_id(activity_id)
	if act.is_empty():
		return {"ok": false, "message": "Unknown activity."}
	if int(ch.age) < int(act.get("min_age", 0)):
		return {"ok": false, "message": "You are too young for that."}
	var cost := int(act.get("cost_cogs", 0))
	if int(ch.money_cogs) < cost:
		return {"ok": false, "message": "Not enough Cogs."}
	if cost > 0:
		ch.money_cogs = int(ch.money_cogs) - cost
	var lines: Array = []
	_apply_effects(act.get("effects", {}), lines)
	_check_goal(lines)
	ch.activity_actions_left = int(ch.activity_actions_left) - 1
	var text: String = ", ".join(lines) if not lines.is_empty() else "nothing changes"
	state.month_recap.append("%s: %s." % [act.name, text])
	_sync_rng()
	return {"ok": true, "lines": lines, "message": text}


func buy_item(item_id: String) -> Dictionary:
	var ch := get_char()
	if not is_alive():
		return {"ok": false, "message": "Your story has ended."}
	var item: Dictionary = db.item_by_id(item_id)
	if item.is_empty():
		return {"ok": false, "message": "Unknown item."}
	var price := int(item.price_cogs)
	if int(ch.money_cogs) < price:
		return {"ok": false, "message": "Not enough Cogs."}
	ch.money_cogs = int(ch.money_cogs) - price
	ch.inventory[item_id] = int(ch.inventory.get(item_id, 0)) + 1
	state.month_recap.append("Bought %s (-%d Cogs)." % [item.name, price])
	var lines: Array = []
	_check_goal(lines)
	for l in lines:
		state.month_recap.append(String(l))
	_sync_rng()
	return {"ok": true, "lines": lines}


# ------------------------------------------------------- character actions --

# Actions a character (contact) can offer at the current age.
func contact_actions_for_age() -> Array:
	var out: Array = []
	var age: int = int(get_char().age)
	for act in db.contact_actions:
		if age >= int(act.get("min_age", 0)) and age <= int(act.get("max_age", 99)):
			out.append(act)
	return out


# Do an action with a contact. Costs 1 activity action.
func do_contact_action(contact_index: int, action_id: String) -> Dictionary:
	var ch := get_char()
	if not is_alive():
		return {"ok": false, "message": "Your story has ended."}
	if int(ch.activity_actions_left) <= 0:
		return {"ok": false, "message": "No activity actions left. Advance to get more."}
	if contact_index < 0 or contact_index >= ch.contacts.size():
		return {"ok": false, "message": "Unknown character."}
	var act: Dictionary = db.contact_action_by_id(action_id)
	if act.is_empty():
		return {"ok": false, "message": "Unknown action."}
	var age: int = int(ch.age)
	if age < int(act.get("min_age", 0)) or age > int(act.get("max_age", 99)):
		return {"ok": false, "message": "That action does not fit your age."}
	var cost := int(act.get("cost_cogs", 0))
	if int(ch.money_cogs) < cost:
		return {"ok": false, "message": "Not enough Cogs."}
	if cost > 0:
		ch.money_cogs = int(ch.money_cogs) - cost
	var contact: Dictionary = ch.contacts[contact_index]
	var lines: Array = []
	_apply_effects(act.get("effects", {}), lines)
	_check_goal(lines)
	ch.activity_actions_left = int(ch.activity_actions_left) - 1
	var msg: String = String(act.get("result", ""))
	if not lines.is_empty():
		msg = (msg + " " if msg != "" else "") + "(" + ", ".join(lines) + ")"
	state.month_recap.append("%s with %s: %s" % [String(act.name), String(contact.name), msg])
	_sync_rng()
	return {"ok": true, "lines": lines, "message": msg, "contact": String(contact.name), "action": String(act.name)}


func can_enroll_explorer() -> bool:
	var ch := get_char()
	if not is_alive():
		return false
	if int(ch.age) < 16:
		return false
	return not (ch.job == "explorer_recruit" or ch.job == "explorer_officer")


func enroll_explorer() -> Dictionary:
	if not can_enroll_explorer():
		return {"ok": false, "message": "You cannot join the Explorers now."}
	var ch := get_char()
	ch.job = "explorer_recruit"
	ch.months_in_job = 0
	ch.decisions.append({
		"year": int(state.world.year),
		"month": int(state.world.month),
		"text": "Joined the Explorers as a recruit.",
	})
	state.month_recap.append("You enrolled in the Explorers. Welcome, recruit.")
	return {"ok": true}


# ------------------------------------------------------------------- goals --

# Dreams: one active goal at a time. A met dream gives its reward and a
# short line, then a new dream is picked for the character's age.

func _goal_by_id(id: String) -> Dictionary:
	for g in db.goals:
		if String(g.id) == id:
			return g
	return {}


func current_goal() -> Dictionary:
	return _goal_by_id(String(get_char().get("goal_id", "")))


func goal_met(g: Dictionary) -> bool:
	var ch := get_char()
	var c: Dictionary = g.get("check", {})
	if c.has("stat"):
		for sid in c.stat:
			if int(ch.stats.get(String(sid), 0)) < int(c.stat[sid]):
				return false
	if c.has("skill"):
		for sid in c.skill:
			if skill_rank(String(sid)) < int(c.skill[sid]):
				return false
	if c.has("money"):
		if int(ch.money_cogs) < int(c.money):
			return false
	if c.has("job"):
		if c.job is String:
			if String(ch.job) != String(c.job):
				return false
		elif not c.job.has(ch.job):
			return false
	if c.has("item"):
		for iid in c.item:
			if int(ch.inventory.get(String(iid), 0)) < int(c.item[iid]):
				return false
	if c.has("flag"):
		if not bool(ch.flags.get(String(c.flag), false)):
			return false
	return true


func goal_progress(g: Dictionary) -> String:
	var ch := get_char()
	var c: Dictionary = g.get("check", {})
	var parts: Array = []
	if c.has("stat"):
		for sid in c.stat:
			parts.append("%s %d/%d" % [db.stat_name(String(sid)), int(ch.stats.get(String(sid), 0)), int(c.stat[sid])])
	if c.has("skill"):
		for sid in c.skill:
			var have: String = db.rank_name(skill_rank(String(sid)))
			if skill_rank(String(sid)) <= 0:
				have = "none"
			parts.append("%s: need %s (now: %s)" % [db.skill_name(String(sid)), db.rank_name(int(c.skill[sid])), have])
	if c.has("money"):
		parts.append("Cogs %d/%d" % [int(ch.money_cogs), int(c.money)])
	if c.has("job"):
		var want: String = ""
		if c.job is String:
			want = String(db.jobs_by_id.get(String(c.job), {}).get("name", c.job))
		else:
			for j in c.job:
				if want == "":
					want = String(db.jobs_by_id.get(String(j), {}).get("name", j))
		parts.append("%s (now: %s)" % [want, occupation_name()])
	if c.has("item"):
		for iid in c.item:
			var it: Dictionary = db.item_by_id(String(iid))
			parts.append("%s %d/%d" % [String(it.get("name", iid)), int(ch.inventory.get(String(iid), 0)), int(c.item[iid])])
	if c.has("flag"):
		parts.append("Done" if bool(ch.flags.get(String(c.flag), false)) else "Not done yet")
	return ", ".join(parts)


func _assign_goal(recap: Array) -> void:
	var ch := get_char()
	if not ch.has("goals_done"):
		ch.goals_done = []
	var age: int = int(ch.age)
	var pool: Array = []
	for g in db.goals:
		if ch.goals_done.has(g.id):
			continue
		if age < int(g.get("min_age", 0)) or age > int(g.get("max_age", 99)):
			continue
		# Never hand out a dream that is already met.
		if goal_met(g):
			continue
		pool.append(g)
	if pool.is_empty():
		ch.goal_id = ""
		return
	var chosen: Dictionary = pool[rng.next_int(0, pool.size() - 1)]
	ch.goal_id = String(chosen.id)
	recap.append("New dream: %s." % String(chosen.text))


func _complete_goal(g: Dictionary, recap: Array) -> void:
	var ch := get_char()
	ch.goals_done.append(String(g.id))
	ch.goal_id = ""
	var lines: Array = []
	_apply_effects(g.get("reward", {}), lines)
	var text: String = String(g.text)
	recap.append("Dream fulfilled: %s." % text)
	if not lines.is_empty():
		recap.append("Reward: %s." % ", ".join(lines))
	ch.decisions.append({
		"year": int(state.world.year),
		"month": int(state.world.month),
		"text": "Dream fulfilled: %s." % text,
	})
	_assign_goal(recap)


func _check_goal(recap: Array) -> void:
	if not is_alive():
		return
	var ch := get_char()
	if not ch.has("goals_done"):
		ch.goals_done = []
	if not ch.has("goal_id"):
		ch.goal_id = ""
	var guard := 0
	while guard < 40:
		guard += 1
		var g := current_goal()
		if g.is_empty():
			_assign_goal(recap)
			g = current_goal()
			if g.is_empty():
				return
		if int(ch.age) > int(g.get("max_age", 99)):
			ch.goal_id = ""
			continue
		if not goal_met(g):
			return
		_complete_goal(g, recap)


# ------------------------------------------------------------------ skills --

func skill_rank(skill_id: String) -> int:
	var ch := get_char()
	var xp: int = int(ch.skills.get(skill_id, 0))
	var r: int = 0
	for i in db.skill_thresholds.size():
		if xp >= int(db.skill_thresholds[i]):
			r = i + 1
	return r


func skill_next_threshold(skill_id: String) -> int:
	var ch := get_char()
	var xp: int = int(ch.skills.get(skill_id, 0))
	for t in db.skill_thresholds:
		if xp < int(t):
			return int(t)
	return -1


# -------------------------------------------------------------------- save --

func save_slot(slot: int, dir: String = SaveSystem.DEFAULT_DIR) -> bool:
	_sync_rng()
	return SaveSystem.write_state(state, SaveSystem.slot_path(slot, dir))


func save_autosave(dir: String = SaveSystem.DEFAULT_DIR) -> bool:
	_sync_rng()
	return SaveSystem.write_state(state, SaveSystem.autosave_path(dir))


func load_slot(slot: int, dir: String = SaveSystem.DEFAULT_DIR) -> bool:
	return _load_path(SaveSystem.slot_path(slot, dir))


func load_autosave(dir: String = SaveSystem.DEFAULT_DIR) -> bool:
	return _load_path(SaveSystem.autosave_path(dir))


func _load_path(path: String) -> bool:
	var data := SaveSystem.read_state(path)
	if data.is_empty() or not data.has("character"):
		return false
	state = data
	rng = GameRNG.new()
	rng.set_state(int(data.get("rng_state", 1)))
	return true
