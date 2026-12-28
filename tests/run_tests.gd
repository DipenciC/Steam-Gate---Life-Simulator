extends SceneTree

# Headless test runner for the thin slice core rules.
# Run: Godot --headless --path . -s tests/run_tests.gd

var failures: int = 0
var checks: int = 0
var db: ContentDB


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		print("  FAIL: " + msg)


func _initialize() -> void:
	db = ContentDB.new()
	db.load_all()
	_check(db.events.size() >= 10, "event library loaded (%d)" % db.events.size())
	_check(db.jobs.size() >= 5, "jobs loaded")
	_check(db.activities.size() >= 5, "activities loaded")
	_check(db.endings.size() >= 3, "endings loaded")
	test_creation()
	test_checks()
	test_growth()
	test_goals()
	test_advance_and_actions()
	test_action_pools_and_money()
	test_event_conditions_and_gating()
	test_world_event()
	test_death_and_endings()
	test_old_age()
	test_save_load()
	test_explorer_path()
	test_step_length()
	test_age_events()
	test_event_data()
	print("")
	if failures == 0:
		print("ALL TESTS PASSED (%d checks)" % checks)
	else:
		print("TESTS FAILED: %d of %d checks" % [failures, checks])
	quit(1 if failures > 0 else 0)


func _make_game(seed_value: int, age: int = 0) -> Game:
	var g := Game.new(db)
	g.new_game({
		"name": "Test Hero", "gender": "female", "skin": "fair",
		"hair_style": "short", "hair_color": "brown", "accessory": "none", "age": age,
	}, seed_value)
	return g


# Mark every dream as done so a test can check exact numbers.
func _clear_goals(g: Game) -> void:
	var ch := g.get_char()
	if not ch.has("goals_done"):
		ch.goals_done = []
	for goal in db.goals:
		if not ch.goals_done.has(goal.id):
			ch.goals_done.append(String(goal.id))
	ch.goal_id = ""


func _recap_has(lines: Array, part: String) -> bool:
	for l in lines:
		if String(l).contains(part):
			return true
	return false


func _resolve_all(g: Game) -> void:
	while g.has_pending_event():
		var vis := g.visible_choices()
		_check(vis.size() > 0, "event has a visible choice")
		if vis.is_empty():
			g.continue_after_outcome()
			continue
		g.resolve_choice(vis[0])
		g.continue_after_outcome()


func test_creation() -> void:
	print("creation")
	for s in range(1, 31):
		var age: int = s % 19
		var g := _make_game(1000 + s, age)
		var ch := g.get_char()
		_check(String(ch.name) == "Test Hero", "name kept")
		_check(int(ch.age) == age, "age kept")
		_check(int(ch.birth_year) == 600 - age, "birth year")
		_check(ch.species == "human" or ch.species == "half_demon", "species valid")
		_check(ch.traits.size() >= 1 and ch.traits.size() <= 3, "1-3 traits")
		var uniq := {}
		for t in ch.traits:
			uniq[t] = true
		_check(uniq.size() == ch.traits.size(), "traits unique")
		var total := 0
		for sid in ContentDB.STAT_IDS:
			var c := int(ch.caps[sid])
			_check(c in [20, 40, 60, 80, 100], "cap value in set")
			_check(int(ch.stats[sid]) >= 0 and int(ch.stats[sid]) <= c, "stat <= cap")
			total += c
		_check(total >= 230 and total <= 370, "caps balanced total=%d" % total)
		_check(int(ch.money_cogs) == age * 15, "starting money")
		_check(ch.contacts.size() == 2, "two contacts")
		_check(ch.contacts[0].has("look") and ch.contacts[1].has("look"), "contacts have a look")
		_check(int(ch.essence.current) == 100 and int(ch.essence.max) == 100, "essence 100")
		_check(int(ch.activity_actions_left) == 3, "3 activity actions")
		_check(not g.current_goal().is_empty(), "a dream is picked at the start")
		_check(ch.goals_done.is_empty(), "no dreams done at the start")
		var expect_job := "child" if age < 6 else ("school" if age < 16 else "apprentice")
		_check(ch.job == expect_job, "job by age (%d -> %s got %s)" % [age, expect_job, ch.job])


func test_checks() -> void:
	print("skill checks")
	var g := _make_game(5, 18)
	var ch := g.get_char()
	_clear_goals(g)
	var choice := {"label": "test", "stat": "strength", "difficulty": 6}
	ch.stats.strength = 4
	var ck := g.stat_check(choice)
	_check(bool(ck.has_stat) and not bool(ck.pass) and int(ck.value) == 4 and int(ck.need) == 6, "stat 4 under 6 fails")
	ch.stats.strength = 6
	_check(bool(g.stat_check(choice).pass), "stat 6 meets 6 and passes")
	ch.stats.strength = 9
	_check(bool(g.stat_check(choice).pass), "stat 9 over 6 passes")
	ch.stats.strength = 1001
	_check(bool(g.stat_check(choice).pass), "huge stat passes")
	ch.stats.strength = 0
	choice.difficulty = 200
	_check(not bool(g.stat_check(choice).pass), "stat 0 never passes a very high check")
	var auto_ck := g.stat_check({"label": "auto"})
	_check(bool(auto_ck.pass) and not bool(auto_ck.has_stat), "no stat = auto pass")
	# The same state always gives the same result: a check is not a roll.
	var thugs: Dictionary = db.event_by_id("street_thugs")
	var run_choice: Dictionary = thugs.choices[1]
	_check(String(run_choice.stat) == "agility" and int(run_choice.difficulty) == 7, "thugs run check is agility 7")
	ch.age = 18
	ch.stats.agility = 3
	g.state.pending_events = [thugs.duplicate(true)]
	g._fill_event(g.state.pending_events[0])
	g.state.event_index = 0
	g.state.outcome = {}
	var res := g.resolve_choice(1)
	_check(bool(res.ok) and not bool(res.success), "agility 3 fails the run check")
	_check(g.has_outcome() and bool(g.state.outcome.checked) and int(g.state.outcome.had) == 3 and int(g.state.outcome.need) == 7, "outcome records the check numbers")
	g.continue_after_outcome()
	g.state.pending_events = [thugs.duplicate(true)]
	g._fill_event(g.state.pending_events[0])
	g.state.event_index = 0
	g.state.outcome = {}
	ch.stats.agility = 7
	var rng_before: int = g.rng.state
	res = g.resolve_choice(1)
	_check(bool(res.ok) and bool(res.success), "agility 7 passes the run check")
	_check(g.rng.state == rng_before, "a skill check uses no random roll")
	g.continue_after_outcome()
	# Species roll is 50/50.
	var half := 0
	for s in range(1, 501):
		var gx := _make_game(5000 + s, 0)
		var sp: String = String(gx.get_char().species)
		_check(sp == "human" or sp == "half_demon", "species is human or half-demon")
		if sp == "half_demon":
			half += 1
	_check(half >= 200 and half <= 300, "species is about 50/50 (half-demons %d of 500)" % half)


func test_advance_and_actions() -> void:
	print("advance and actions")
	var g := _make_game(7, 18)
	var ch := g.get_char()
	_clear_goals(g)
	_check(int(g.world().year) == 600 and int(g.world().month) == 1, "start date 600-01")
	var res := g.advance_month()
	_check(bool(res.ok), "advance ok")
	_check(int(g.world().month) == 2, "month is 2")
	_check(g.state.pending_events.size() >= 1 and g.state.pending_events.size() <= 3, "1-3 events queued")
	_check(int(ch.activity_actions_left) == 3, "actions reset to 3")
	var before_actions := int(ch.activity_actions_left)
	var agility_before := int(ch.stats.agility)
	var r := g.do_activity("walk")
	_check(bool(r.ok), "walk ok")
	_check(int(ch.activity_actions_left) == before_actions - 1, "action spent")
	if agility_before < int(ch.caps.agility):
		_check(int(ch.stats.agility) == agility_before + 1, "walk raised agility")
	_check(g.state.month_recap.size() >= 1, "recap recorded")
	g.do_activity("walk")
	g.do_activity("walk")
	var r4 := g.do_activity("walk")
	_check(not bool(r4.ok), "4th activity refused")


func test_action_pools_and_money() -> void:
	print("pools, money, market")
	var g := _make_game(9, 18)
	var ch := g.get_char()
	_clear_goals(g)
	ch.activity_actions_left = 3
	var t1 := g.do_contact_action(0, "cuddle")
	_check(bool(t1.ok), "contact action ok")
	_check(int(ch.activity_actions_left) == 2, "contact action uses 1 activity action")
	_check(String(t1.get("action", "")) == "Cuddle", "contact action name returned")
	ch.money_cogs = 0
	ch.activity_actions_left = 3
	_check(not bool(g.do_contact_action(0, "snack").ok), "snack refused without cogs")
	ch.age = 0
	ch.activity_actions_left = 3
	_check(not bool(g.do_contact_action(0, "advice").ok), "advice refused at age 0")
	var ids: Array = []
	for a in g.contact_actions_for_age():
		ids.append(String(a.id))
	_check(ids.has("lullaby") and ids.has("cuddle") and ids.has("play"), "baby actions listed")
	_check(not ids.has("advice") and not ids.has("work_help") and not ids.has("chores"), "older actions hidden for a baby")
	ch.age = 18
	ids = []
	for a in g.contact_actions_for_age():
		ids.append(String(a.id))
	_check(ids.has("advice") and ids.has("work_help") and ids.has("heart_talk"), "adult actions listed")
	_check(not ids.has("lullaby") and not ids.has("pocket_money"), "child actions hidden for an adult")
	_check(not bool(g.do_contact_action(9, "cuddle").ok), "unknown contact refused")
	_check(not bool(g.do_contact_action(0, "no_such_action").ok), "unknown contact action refused")
	ch.activity_actions_left = 3
	ch.money_cogs = 100
	g.do_contact_action(0, "cuddle")
	g.do_contact_action(0, "cuddle")
	g.do_contact_action(0, "cuddle")
	_check(not bool(g.do_contact_action(0, "cuddle").ok), "4th contact action refused")
	ch.activity_actions_left = 3
	ch.money_cogs = 5
	_check(not bool(g.do_activity("restaurant").ok), "restaurant refused with 5 cogs")
	ch.money_cogs = 100
	ch.activity_actions_left = 3
	_check(bool(g.do_activity("restaurant").ok), "restaurant ok with 100 cogs")
	_check(int(ch.money_cogs) == 60, "restaurant costs 40")
	ch.stats.strength = int(ch.caps.strength)
	ch.money_cogs = 100
	g.do_activity("yard")
	_check(int(ch.stats.strength) == int(ch.caps.strength), "stat stays at cap")
	_check(int(ch.money_cogs) == 90, "yard still costs 10")
	ch.skills = {}
	ch.activity_actions_left = 3
	g.do_activity("sword")
	_check(g.skill_rank("swordsmanship") == 1, "swordsmanship novice after one practice")
	ch.skills.swordsmanship = 4
	_check(g.skill_rank("swordsmanship") == 2, "apprentice at 4 xp")
	ch.skills.swordsmanship = 55
	_check(g.skill_rank("swordsmanship") == 6, "grandmaster at 55 xp")
	ch.money_cogs = 100
	ch.inventory = {}
	var actions_before_buy := int(ch.activity_actions_left)
	var b := g.buy_item("bread")
	_check(bool(b.ok), "buy bread ok")
	_check(int(ch.money_cogs) == 95, "bread costs 5")
	_check(int(ch.inventory.get("bread", 0)) == 1, "bread in inventory")
	_check(int(ch.activity_actions_left) == actions_before_buy, "buying costs no action")
	ch.money_cogs = 4
	_check(not bool(g.buy_item("bread").ok), "cannot buy without money")


func test_event_conditions_and_gating() -> void:
	print("conditions and gating")
	var g := _make_game(11, 5)
	var ch := g.get_char()
	_clear_goals(g)
	var thugs := db.event_by_id("street_thugs")
	_check(not thugs.is_empty(), "thugs event exists")
	_check(not g._condition_ok(thugs.conditions), "thugs blocked at age 5")
	ch.age = 12
	_check(g._condition_ok(thugs.conditions), "thugs allowed at age 12")
	var defend: Dictionary = thugs.choices[2]
	ch.skills = {}
	_check(not g.choice_visible(defend), "defend hidden without swordsmanship")
	ch.skills.swordsmanship = 1
	_check(g.choice_visible(defend), "defend shown with Novice swordsmanship")
	var med: Dictionary = {}
	for c in db.event_by_id("fever").choices:
		if String(c.label) == "Buy medicine from the apothecary":
			med = c
	ch.money_cogs = 10
	_check(not g.choice_visible(med), "medicine hidden with 10 cogs")
	ch.money_cogs = 25
	_check(g.choice_visible(med), "medicine shown with 25 cogs")
	# Resolve one event through the normal queue.
	ch.age = 18
	g.state.pending_events = [thugs.duplicate(true)]
	g.state.event_index = 0
	g.state.outcome = {}
	g._fill_event(g.state.pending_events[0])
	ch.skills.swordsmanship = 1
	ch.money_cogs = 100
	var vis := g.visible_choices()
	_check(vis.size() == 3, "all 3 choices visible for skilled adult")
	var res := g.resolve_choice(0)
	_check(bool(res.ok), "resolve ok")
	_check(g.has_outcome(), "outcome present")
	_check(int(ch.money_cogs) == 80, "hand over purse costs 20")
	_check(ch.decisions.size() == 1, "decision recorded")
	_check(int(g.state.event_last_used.get("street_thugs", -1)) == g.abs_month(), "cooldown recorded")
	g.continue_after_outcome()
	_check(not g.has_outcome(), "outcome cleared")
	_check(g.state.pending_events.is_empty(), "queue finished")


func test_world_event() -> void:
	print("world event 604")
	var g := _make_game(13, 0)
	var guard := 0
	while guard < 200:
		if int(g.world().year) == 604 and int(g.world().month) == 4 and g.has_pending_event():
			break
		if not g.has_pending_event():
			g.advance_step()
		else:
			var vis := g.visible_choices()
			_check(vis.size() > 0, "event has a visible choice")
			if vis.is_empty():
				g.continue_after_outcome()
			else:
				g.resolve_choice(vis[0])
				g.continue_after_outcome()
		guard += 1
	_check(g.is_alive(), "character alive at April 604")
	_check(int(g.world().year) == 604 and int(g.world().month) == 4, "reached April 604")
	var found := false
	var count := 0
	for ev in g.state.pending_events:
		if ev.id == "sixth_district_incident":
			found = true
			count += 1
	_check(found, "Incident event fires in April 604")
	_check(count == 1, "Incident fires once")
	_check(g.world().news.size() == 1, "one world news entry")
	_check(g.world().fired_world_events.has("sixth_district_incident"), "marked fired")


func test_death_and_endings() -> void:
	print("death and endings")
	var g := _make_game(17, 18)
	var ch := g.get_char()
	ch.essence.current = 3
	var lines: Array = []
	g._apply_effects({"essence": -5}, lines)
	_check(not g.is_alive(), "essence 0 kills")
	_check(String(g.state.ending_id) == "worn_out", "essence death ending")
	_check(String(ch.death.cause) == "essence", "death cause essence")
	_check(g.ending_text().contains("Test Hero"), "ending text filled with name")
	_check(g.ending_text().contains("18"), "ending text has age")
	_check(not bool(g.do_activity("walk").ok), "no actions when dead")
	_check(not bool(g.advance_month().ok), "cannot advance when dead")
	var g2 := _make_game(18, 18)
	var lines2: Array = []
	g2._apply_effects({"death": true, "death_cause": "violent"}, lines2)
	_check(not g2.is_alive() and String(g2.state.ending_id) == "violent", "violent death ending")
	_check(g2._pick_ending("unknown_cause") == "general", "fallback general ending")
	_check(g2._pick_ending("old_age") == "old_age", "old age ending picked")


func test_old_age() -> void:
	print("old age")
	var g := _make_game(21, 18)
	var ch := g.get_char()
	ch.age = 200
	for i in 60:
		g._check_old_age()
		if not g.is_alive():
			break
	_check(not g.is_alive(), "very old character dies")
	_check(String(ch.death.cause) == "old_age", "old age cause")
	_check(String(g.state.ending_id) == "old_age", "old age ending")


func test_save_load() -> void:
	print("save and load")
	var dir := "user://test_saves"
	for slot in [1, 2, 3]:
		var p := SaveSystem.slot_path(slot, dir)
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	var g := _make_game(23, 14)
	g.advance_month()
	g.do_activity("walk")
	var c := g.get_char()
	var before := {
		"name": String(c.name), "age": int(c.age), "money": int(c.money_cogs),
		"strength": int(c.stats.strength), "agility": int(c.stats.agility),
		"pending": g.state.pending_events.size(), "rng": g.rng.state,
	}
	_check(g.save_slot(1, dir), "save slot")
	_check(g.save_autosave(dir), "save autosave")
	var sum := SaveSystem.summary(SaveSystem.slot_path(1, dir))
	_check(bool(sum.get("exists", false)) and String(sum.get("name", "")) == "Test Hero", "slot summary")
	var g2 := Game.new(db)
	_check(g2.load_slot(1, dir), "load slot")
	var c2 := g2.get_char()
	_check(String(c2.name) == String(before.name), "name")
	_check(int(c2.age) == int(before.age), "age")
	_check(int(c2.money_cogs) == int(before.money), "money")
	_check(int(c2.stats.strength) == int(before.strength), "strength")
	_check(int(c2.stats.agility) == int(before.agility), "agility")
	_check(g2.state.pending_events.size() == int(before.pending), "pending events")
	_check(g2.rng.state == int(before.rng), "rng state")
	_check(int(g2.world().year) == 600 and int(g2.world().month) == 2, "date")
	var raw := FileAccess.get_file_as_string(SaveSystem.slot_path(1, dir))
	_check(raw.contains("Test Hero"), "save is readable json")
	# Both games must advance the same way after the load.
	var guard := 0
	while guard < 12:
		if g.has_pending_event():
			var vis := g.visible_choices()
			var vis2 := g2.visible_choices()
			_check(vis == vis2, "same visible choices after load")
			if vis.is_empty():
				g.continue_after_outcome()
				g2.continue_after_outcome()
			else:
				g.resolve_choice(vis[0])
				g.continue_after_outcome()
				g2.resolve_choice(vis2[0])
				g2.continue_after_outcome()
				_check(String(g.get_char().decisions.back().text) == String(g2.get_char().decisions.back().text), "same decision outcome")
		else:
			g.advance_month()
			g2.advance_month()
			_check(g.state.pending_events.size() == g2.state.pending_events.size(), "same event count")
		guard += 1
	_check(int(g.get_char().money_cogs) == int(g2.get_char().money_cogs), "same money after load")
	for slot in [1, 2, 3]:
		var p := SaveSystem.slot_path(slot, dir)
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	var ap := SaveSystem.autosave_path(dir)
	if FileAccess.file_exists(ap):
		DirAccess.remove_absolute(ap)
	var g3 := Game.new(db)
	_check(not g3.load_slot(3, dir), "loading empty slot fails")


func test_explorer_path() -> void:
	print("explorer path")
	var g := _make_game(29, 15)
	var ch := g.get_char()
	_clear_goals(g)
	_check(not g.can_enroll_explorer(), "cannot enroll at 15")
	ch.age = 16
	ch.job = "apprentice"
	ch.months_in_job = 0
	_check(g.can_enroll_explorer(), "can enroll at 16")
	var r := g.enroll_explorer()
	_check(bool(r.ok), "enroll ok")
	_check(ch.job == "explorer_recruit", "job is explorer recruit")
	_check(not g.can_enroll_explorer(), "cannot enroll twice")
	ch.money_cogs = 0
	ch.age = 20
	g.advance_month()
	g.state.pending_events = []
	g.state.event_index = 0
	_check(int(ch.money_cogs) == 350, "recruit pay 450 minus 100 living = 350, got %d" % int(ch.money_cogs))
	_check(g.skill_rank("athletics") >= 1, "athletics novice from job")
	var guard := 0
	while ch.job == "explorer_recruit" and guard < 30:
		g.advance_month()
		g.state.pending_events = []
		g.state.event_index = 0
		guard += 1
	_check(ch.job == "explorer_officer", "promoted to explorer officer, got %s" % String(ch.job))


func _age_ok(ev: Dictionary, age: int) -> bool:
	var c: Dictionary = ev.get("conditions", {})
	return age >= int(c.get("min_age", 0)) and age <= int(c.get("max_age", 99))


func test_step_length() -> void:
	print("time step")
	var g := _make_game(31, 0)
	_check(g.step_months() == 3, "3-month step in year 600")
	_check(g.advance_label() == "Advance 3 months", "button label says 3 months")
	var r := g.advance_step()
	_check(bool(r.ok) and int(r.months) == 3, "step moves 3 months")
	_check(int(g.world().year) == 600 and int(g.world().month) == 4, "Jan 600 + 3 months = Apr 600")
	_check(int(g.get_char().age) == 0, "still age 0")
	_check(int(g.get_char().activity_actions_left) == 3, "actions refilled once per step")
	var steps := 1
	while int(g.world().year) < 604 and steps < 40:
		_resolve_all(g)
		g.advance_step()
		steps += 1
	_check(steps == 16, "16 steps from Jan 600 to Jan 604 (got %d)" % steps)
	_check(int(g.world().year) == 604 and int(g.world().month) == 1, "reached Jan 604, got %d-%d" % [int(g.world().year), int(g.world().month)])
	_check(int(g.get_char().age) == 4, "age 4 in Jan 604")
	_check(g.step_months() == 1, "1-month step in year 604")
	_check(g.advance_label() == "Advance 1 month", "button label says 1 month")
	_resolve_all(g)
	g.advance_step()
	_check(int(g.world().month) == 2, "Feb 604 after one step")
	# Money for a 3-month step and for a 1-month step.
	var g2 := _make_game(33, 18)
	var ch2 := g2.get_char()
	_clear_goals(g2)
	ch2.money_cogs = 1000
	g2.advance_step()
	g2.state.pending_events = []
	g2.state.event_index = 0
	_check(int(ch2.money_cogs) == 1600, "3 months pay (+900) and living (-300), got %d" % int(ch2.money_cogs))
	g2.state.world.year = 605
	g2.state.world.month = 1
	g2.advance_step()
	g2.state.pending_events = []
	g2.state.event_index = 0
	_check(int(ch2.money_cogs) == 1800, "1 month pay (+300) and living (-100) in 605, got %d" % int(ch2.money_cogs))
	# A dead character cannot advance.
	var g3 := _make_game(35, 18)
	g3._apply_effects({"death": true}, [])
	_check(not bool(g3.advance_step().ok), "cannot advance when dead")
	_check(not bool(g3.advance_month().ok), "cannot advance a month when dead")


func test_age_events() -> void:
	print("age events")
	for ev in db.events:
		var c: Dictionary = ev.get("conditions", {})
		_check(c.has("min_age"), "%s has min_age" % String(ev.id))
	for age in 19:
		var count := 0
		for ev in db.events:
			if _age_ok(ev, age):
				count += 1
		_check(count >= 5, "at least 5 events fit age %d (got %d)" % [age, count])
	# Baby and small-child events always involve a parent.
	for ev in db.events:
		var c: Dictionary = ev.get("conditions", {})
		if int(c.get("min_age", 0)) <= 4 and int(c.get("max_age", 99)) <= 5:
			var txt: String = String(ev.get("title", "")) + " " + String(ev.get("text", ""))
			_check(txt.contains("parent") or txt.contains("mother") or txt.contains("father"), "%s mentions a parent" % String(ev.id))
	# A life from age 0 gets only events that fit the current age.
	var g := _make_game(37, 0)
	var parent_events := 0
	for i in 6:
		_resolve_all(g)
		g.advance_step()
		var age: int = int(g.get_char().age)
		for ev in g.state.pending_events:
			var base: Dictionary = db.event_by_id(String(ev.id))
			_check(not base.is_empty(), "queued event exists in data: %s" % String(ev.id))
			_check(_age_ok(base, age), "%s fits age %d" % [String(ev.id), age])
			var raw: String = String(base.get("text", ""))
			if raw.contains("{mother}") or raw.contains("{father}") or raw.contains("{parent}"):
				parent_events += 1
	_check(parent_events >= 1, "a young child gets parent events (got %d)" % parent_events)
	# Adult events do not show for a small child.
	var g2 := _make_game(39, 5)
	var ch2 := g2.get_char()
	ch2.age = 18
	_check(g2._condition_ok(db.event_by_id("hard_week").conditions), "hard week is for adults")
	ch2.age = 5
	_check(not g2._condition_ok(db.event_by_id("hard_week").conditions), "hard week blocked at age 5")
	_check(not g2._condition_ok(db.event_by_id("street_thugs").conditions), "thugs blocked at age 5")
	_check(not g2._condition_ok(db.event_by_id("market_errand").conditions), "errand blocked at age 5")
	var acts: Array = g2.activities_for_age()
	for a in acts:
		_check(int(a.get("min_age", 0)) <= 5, "activity %s fits age 5" % String(a.id))
	_check(acts.size() < db.activities.size(), "some activities wait for older ages")
	_check(not bool(g2.do_activity("yard").ok), "yard refused at age 5")
	# At a very young age every activity is locked; all open by age 8.
	var g3 := _make_game(41, 0)
	_check(g3.activities_for_age().is_empty(), "all activities locked at age 0")
	for a in db.activities:
		_check(not g3.activity_unlocked(a), "activity %s locked at age 0" % String(a.id))
		_check(int(a.get("min_age", 0)) >= 4, "activity %s has a min age of 4 or more" % String(a.id))
		_check(not bool(g3.do_activity(String(a.id)).ok), "activity %s refused at age 0" % String(a.id))
	_check(g3.activity_lock_age(db.activity_by_id("walk")) == 4, "walk lock age is 4")
	g3.get_char().age = 4
	_check(g3.activity_unlocked(db.activity_by_id("walk")), "walk unlocked at 4")
	_check(g3.activity_unlocked(db.activity_by_id("rest")), "rest unlocked at 4")
	_check(not g3.activity_unlocked(db.activity_by_id("sword")), "wooden sword still locked at 4")
	_check(g3.activities_for_age().size() == 2, "two activities open at 4, got %d" % g3.activities_for_age().size())
	g3.get_char().age = 5
	_check(g3.activities_for_age().size() == 2, "two activities open at 5")
	g3.get_char().age = 6
	_check(g3.activities_for_age().size() == 3, "restaurant opens at 6")
	g3.get_char().age = 7
	_check(g3.activities_for_age().size() == 4, "study opens at 7")
	g3.get_char().age = 8
	for a in db.activities:
		_check(g3.activity_unlocked(a), "activity %s unlocked at 8" % String(a.id))
	# Placeholders for parent names fill from the contacts.
	g2.state.pending_events = [db.event_by_id("first_smile").duplicate(true)]
	g2.state.event_index = 0
	g2._fill_event(g2.state.pending_events[0])
	var filled: String = String(g2.current_event().text)
	_check(filled.contains(String(ch2.contacts[0].name)), "mother name filled in event text")
	_check(not filled.contains("{mother}"), "no unfilled mother placeholder")


func test_growth() -> void:
	print("yearly growth")
	var g := _make_game(43, 0)
	_clear_goals(g)
	var ch := g.get_char()
	ch.stats = {"strength": 0, "agility": 0, "intelligence": 0, "attunement": 0, "charisma": 0}
	ch.caps = {"strength": 100, "agility": 100, "intelligence": 100, "attunement": 100, "charisma": 100}
	ch.birth_month = 1
	g.state.world.month = 12
	g.state.world.year = 600
	var recap: Array = []
	g._tick_month(recap)
	var total := 0
	for sid in ContentDB.STAT_IDS:
		total += int(ch.stats[sid])
	_check(int(ch.age) == 1, "turned 1")
	_check(total == 2, "birthday gives +2 stat points to a child (got %d)" % total)
	_check(_recap_has(recap, "You grew"), "growth is in the recap")
	# No growth after 18.
	ch.age = 30
	ch.birth_month = 12
	g.state.world.month = 11
	g.state.world.year = 630
	var before := 0
	for sid in ContentDB.STAT_IDS:
		before += int(ch.stats[sid])
	g._tick_month([])
	var after := 0
	for sid in ContentDB.STAT_IDS:
		after += int(ch.stats[sid])
	_check(int(ch.age) == 31, "turned 31")
	_check(after == before, "no stat growth after 18")


func test_goals() -> void:
	print("dreams")
	var g := _make_game(45, 0)
	var ch := g.get_char()
	var goal: Dictionary = g.current_goal()
	_check(not goal.is_empty(), "a dream is active")
	_check(g.goal_progress(goal) != "", "a dream shows its progress")
	_check(not g.goal_met(goal), "a fresh dream is not met")
	var c: Dictionary = goal.get("check", {})
	for sid in c.get("stat", {}):
		ch.caps[sid] = 100
		ch.stats[sid] = int(c.stat[sid])
	_check(g.goal_met(goal), "dream is met when the check is met")
	var recap: Array = []
	g._check_goal(recap)
	_check(ch.goals_done.has(goal.id), "met dream is marked done")
	_check(not g.current_goal().is_empty(), "a new dream is picked")
	_check(_recap_has(recap, "Dream fulfilled"), "fulfilled dream is in the recap")
	_check(_recap_has(recap, "New dream"), "new dream is in the recap")
	_check(ch.decisions.size() >= 1, "fulfilled dream is a decision")
	# A reward is applied.
	var g3 := _make_game(49, 18)
	_clear_goals(g3)
	var ch3 := g3.get_char()
	ch3.goals_done.erase("own_cloak")
	ch3.goal_id = "own_cloak"
	ch3.inventory = {"cloak": 1}
	ch3.essence.current = 50
	g3._check_goal([])
	_check(ch3.goals_done.has("own_cloak"), "cloak dream fulfilled")
	_check(int(ch3.essence.current) == 60, "cloak dream reward applied (got %d)" % int(ch3.essence.current))
	_check(String(ch3.goal_id) == "", "no new dream when all are done")
	# A dream that is too old for the character is dropped.
	var g2 := _make_game(47, 18)
	_clear_goals(g2)
	g2.get_char().goals_done.erase("grow_strong")
	g2.get_char().goal_id = "grow_strong"
	g2.get_char().age = 40
	g2._check_goal([])
	_check(String(g2.get_char().goal_id) == "", "too-old dream is dropped")
	# A finished dream never repeats.
	var g4 := _make_game(50, 8)
	var ch4 := g4.get_char()
	ch4.goals_done = ["grow_strong", "grow_quick", "find_voice", "sharp_mind"]
	ch4.goal_id = ""
	g4._check_goal([])
	_check(String(ch4.goal_id) != "", "an older child gets a new dream")
	_check(not ch4.goals_done.has(String(ch4.goal_id)), "finished dream does not repeat")
	# A dream can be fulfilled through a normal action.
	var g5 := _make_game(57, 18)
	_clear_goals(g5)
	var ch5 := g5.get_char()
	ch5.goals_done.erase("own_cloak")
	ch5.goal_id = "own_cloak"
	ch5.money_cogs = 500
	ch5.essence.current = 40
	var buy: Dictionary = g5.buy_item("cloak")
	_check(bool(buy.ok), "cloak bought")
	_check(ch5.goals_done.has("own_cloak"), "buying the cloak fulfils the dream")
	_check(int(ch5.essence.current) == 50, "buying the cloak pays the dream reward")
	_check(not (buy.get("lines", []) as Array).is_empty(), "buy result lists the dream lines")


func test_event_data() -> void:
	print("event data")
	_check(db.goals.size() >= 10, "goals loaded")
	for goal in db.goals:
		_check(goal.has("id") and goal.has("text") and goal.has("check"), "goal has id, text, check")
		_check(not String(goal.text).is_empty(), "goal %s has text" % String(goal.id))
	_check(db.events.size() >= 40, "event library is bigger (%d)" % db.events.size())
	for ev in db.events:
		for ch in ev.get("choices", []):
			if ch.has("stat"):
				_check(ContentDB.STAT_IDS.has(String(ch.stat)), "%s uses a real stat" % String(ev.id))
				_check(ch.has("difficulty"), "%s check has a difficulty" % String(ev.id))
				var d: int = int(ch.get("difficulty", 0))
				_check(d >= 1 and d <= 10, "%s difficulty %d in 1..10" % [String(ev.id), d])
				_check(ch.has("failure"), "%s check has a failure branch" % String(ev.id))
	# A flag set by one event is read by a later one (consequence chain).
	var readers := 0
	for ev in db.events:
		var raw: String = JSON.stringify(ev)
		if raw.contains("\"flag\"") and not raw.contains("\"flags\""):
			readers += 1
	_check(readers >= 4, "follow-up events read flags (%d)" % readers)
	# clear_flags works.
	var g := _make_game(53, 18)
	_clear_goals(g)
	var lines: Array = []
	g.get_char().flags = {"kept_wallet": true}
	g._apply_effects({"clear_flags": ["kept_wallet"]}, lines)
	_check(not bool(g.get_char().flags.get("kept_wallet", false)), "clear_flags removes a flag")
	# When every fitting event is on cooldown, one is still queued.
	var g2 := _make_game(51, 18)
	_clear_goals(g2)
	for ev2 in db.events:
		if g2._condition_ok(ev2.get("conditions", {})):
			g2.state.event_last_used[ev2.id] = g2.abs_month()
	g2.state.pending_events = []
	_check(g2._queue_random_event(), "an event is still queued when all are on cooldown")
	_check(g2.state.pending_events.size() == 1, "one event queued")
	var id: String = String(g2.state.pending_events[0].id)
	var base: Dictionary = db.event_by_id(id)
	_check(not base.is_empty() and g2._condition_ok(base.get("conditions", {})), "fallback event fits the age")
