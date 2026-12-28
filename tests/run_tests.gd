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
	test_reputation()
	test_family()
	test_groups()
	test_advance_and_actions()
	test_action_pools_and_money()
	test_event_conditions_and_gating()
	test_world_event()
	test_half_demon_thread()
	test_death_and_endings()
	test_old_age()
	test_save_load()
	test_explorer_path()
	test_step_length()
	test_age_events()
	test_event_data()
	test_adult_arcs()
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


func _force_world(g: Game, year: int, month: int) -> void:
	g.state.world.year = year
	g.state.world.month = month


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
		g.resolve_choice(vis[0], 50.0)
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
		_check(int(ch.contacts[0].get("rep", -1)) == 20 and int(ch.contacts[1].get("rep", -1)) == 20, "family starts at reputation 20")
		_check(int(ch.essence.current) == 100 and int(ch.essence.max) == 100, "essence 100")
		_check(int(ch.activity_actions_left) == 2, "2 activity actions")
		var expect_job := "child" if age < 6 else ("school" if age < 16 else "apprentice")
		_check(ch.job == expect_job, "job by age (%d -> %s got %s)" % [age, expect_job, ch.job])


func test_checks() -> void:
	print("skill check mini-game")
	var g := _make_game(5, 18)
	var ch := g.get_char()
	var choice := {"label": "test", "stat": "strength", "difficulty": 6}
	ch.stats.strength = 0
	var z0: Dictionary = g.check_zone(choice)
	ch.stats.strength = 6
	var z6: Dictionary = g.check_zone(choice)
	ch.stats.strength = 12
	var z12: Dictionary = g.check_zone(choice)
	_check(bool(z0.has_stat), "stat choice has a zone")
	_check(float(z0.width) < float(z6.width), "zone grows from stat 0 to stat 6")
	_check(float(z6.width) < float(z12.width), "zone grows from stat 6 to stat 12")
	_check(is_equal_approx(float(z6.width), 40.0), "equal stat and difficulty gives zone 40 (got %s)" % str(z6.width))
	_check(is_equal_approx(float(z0.width), 12.0), "zone stops at 12 for a very low stat")
	ch.stats.strength = 100
	_check(is_equal_approx(float(g.check_zone(choice).width), 90.0), "zone stops at 90 for a very high stat")
	ch.stats.strength = 8
	_check(is_equal_approx(float(g.check_zone(choice).width), 56.0), "stat 8 vs difficulty 6 gives zone 56")
	_check(is_equal_approx(float(g.check_zone(choice).center), 50.0), "zone is in the middle of the bar")
	# Hit test: inside the zone passes, outside fails.
	ch.stats.strength = 6
	_check(g.check_hit(choice, 50.0), "center hit passes")
	_check(g.check_hit(choice, 30.0) and g.check_hit(choice, 70.0), "edges of the zone pass")
	_check(not g.check_hit(choice, 29.0) and not g.check_hit(choice, 71.0), "just outside the zone fails")
	var auto_ck: Dictionary = g.check_zone({"label": "auto"})
	_check(not bool(auto_ck.has_stat) and g.check_hit({"label": "auto"}, 0.0), "no stat = no mini-game, always works")
	# Resolving: a stat choice needs the marker position.
	var thugs: Dictionary = db.event_by_id("street_thugs")
	var run_choice: Dictionary = thugs.choices[1]
	_check(String(run_choice.stat) == "agility" and int(run_choice.difficulty) == 7, "thugs run check is agility 7")
	ch.caps.agility = 100
	ch.age = 18
	ch.stats.agility = 7
	g.state.pending_events = [thugs.duplicate(true)]
	g._fill_event(g.state.pending_events[0])
	g.state.event_index = 0
	g.state.outcome = {}
	var missing: Dictionary = g.resolve_choice(1)
	_check(not bool(missing.ok) and String(missing.get("reason", "")) == "need_check", "stat choice waits for the mini-game")
	_check(not g.has_outcome(), "nothing is resolved without the mini-game")
	var rng_before: int = g.rng.state
	var res: Dictionary = g.resolve_choice(1, 50.0)
	_check(bool(res.ok) and bool(res.success), "a center hit passes the check")
	_check(g.rng.state == rng_before, "the mini-game uses no random roll")
	_check(bool(g.state.outcome.checked) and int(g.state.outcome.had) == 7 and int(g.state.outcome.need) == 7, "outcome records the check numbers")
	_check(is_equal_approx(float(g.state.outcome.zone), 40.0), "outcome records the zone")
	g.continue_after_outcome()
	g.state.pending_events = [thugs.duplicate(true)]
	g._fill_event(g.state.pending_events[0])
	g.state.event_index = 0
	g.state.outcome = {}
	ch.stats.agility = 0
	res = g.resolve_choice(1, 5.0)
	_check(bool(res.ok) and not bool(res.success), "a far miss fails the check")
	g.continue_after_outcome()
	# Higher stat = wider zone = easier: the same stop fails low and passes high.
	ch.stats.agility = 0
	var low_hit: bool = g.check_hit(run_choice, 35.0)
	ch.stats.agility = 9
	var high_hit: bool = g.check_hit(run_choice, 35.0)
	_check(not low_hit and high_hit, "the same stop misses at stat 0 and hits at stat 9")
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
	_check(int(g.world().year) == 600 and int(g.world().month) == 1, "start date 600-01")
	var res := g.advance_month()
	_check(bool(res.ok), "advance ok")
	_check(int(g.world().month) == 2, "month is 2")
	_check(g.state.pending_events.size() >= 1 and g.state.pending_events.size() <= 3, "1-3 events queued")
	_check(int(ch.activity_actions_left) == 2, "actions reset to 2")
	var before_actions := int(ch.activity_actions_left)
	var agility_before := int(ch.stats.agility)
	var r := g.do_activity("walk")
	_check(bool(r.ok), "walk ok")
	_check(int(ch.activity_actions_left) == before_actions - 1, "action spent")
	if agility_before < int(ch.caps.agility):
		_check(int(ch.stats.agility) == agility_before + 1, "walk raised agility")
	_check(g.state.month_recap.size() >= 1, "recap recorded")
	g.do_activity("walk")
	var r3 := g.do_activity("walk")
	_check(not bool(r3.ok), "3rd activity refused with 2 actions")


func test_action_pools_and_money() -> void:
	print("pools, money, market")
	var g := _make_game(9, 18)
	var ch := g.get_char()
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
	g.get_char().species = "human"
	var guard := 0
	while guard < 300:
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
				g.resolve_choice(vis[0], 50.0)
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
				g.resolve_choice(vis[0], 50.0)
				g.continue_after_outcome()
				g2.resolve_choice(vis2[0], 50.0)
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
	_check(g.step_months() == 12, "1-year step in quiet year 600")
	_check(g.advance_label() == "Advance 1 year", "button label says 1 year")
	var r := g.advance_step()
	_check(bool(r.ok) and int(r.months) == 12, "step moves 12 months")
	_check(int(g.world().year) == 601 and int(g.world().month) == 1, "Jan 600 + 1 year = Jan 601")
	_check(int(g.get_char().age) == 1, "age 1 after one year")
	_check(int(g.get_char().activity_actions_left) == 2, "actions refilled once per step")
	_check(g.state.pending_events.size() >= 2, "a quiet year still has events (got %d)" % g.state.pending_events.size())
	# From Jan 603 the Incident (Apr 604) is more than a year away: still quiet.
	_force_world(g, 603, 1)
	_check(g.step_months() == 12, "Jan 603 is still a quiet year")
	# From Jun 603 the Incident is within a year: 3-month steps.
	_force_world(g, 603, 6)
	_check(g.step_months() == 3, "3-month step when a world event is near")
	_check(g.advance_label() == "Advance 3 months", "button label says 3 months")
	# A full run from Jan 600 to Jan 604 takes 4 steps.
	var g4 := _make_game(32, 0)
	var steps := 0
	while int(g4.world().year) < 604 and steps < 40:
		_resolve_all(g4)
		g4.advance_step()
		steps += 1
	_check(steps == 4, "4 steps from Jan 600 to Jan 604 (got %d)" % steps)
	_check(int(g4.world().year) == 604 and int(g4.world().month) == 1, "reached Jan 604, got %d-%d" % [int(g4.world().year), int(g4.world().month)])
	_check(int(g4.get_char().age) == 4, "age 4 in Jan 604")
	_check(g4.step_months() == 3, "3-month step in story year 604")
	_check(g4.advance_label() == "Advance 3 months", "label says 3 months in 604")
	# The Incident fires in April 604 during a 3-month step and stops the step.
	var g5 := _make_game(34, 0)
	g5.get_char().species = "human"
	var guard := 0
	while int(g5.world().year) < 604 and guard < 40:
		_resolve_all(g5)
		g5.advance_step()
		guard += 1
	_resolve_all(g5)
	_force_world(g5, 604, 1)
	g5.advance_step()
	_check(int(g5.world().year) == 604 and int(g5.world().month) == 4, "Jan 604 step stops at Apr 604 for the Incident, got %d-%d" % [int(g5.world().year), int(g5.world().month)])
	var found := false
	for ev in g5.state.pending_events:
		if String(ev.id) == "sixth_district_incident":
			found = true
	_check(found, "Incident fired at the end of the step")
	_resolve_all(g5)
	g5.advance_step()
	_check(int(g5.world().month) == 7, "next 3-month step after the Incident ends in Jul 604, got %d" % int(g5.world().month))
	# Money for a 1-year step and for a 3-month step.
	var g2 := _make_game(33, 18)
	var ch2 := g2.get_char()
	ch2.money_cogs = 1000
	g2.advance_step()
	g2.state.pending_events = []
	g2.state.event_index = 0
	_check(int(ch2.money_cogs) == 3400, "1 year pay (+3600) and living (-1200), got %d" % int(ch2.money_cogs))
	_force_world(g2, 605, 1)
	ch2.money_cogs = 1000
	g2.advance_step()
	g2.state.pending_events = []
	g2.state.event_index = 0
	_check(int(ch2.money_cogs) == 1600, "3 months pay (+900) and living (-300) in 605, got %d" % int(ch2.money_cogs))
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


func test_reputation() -> void:
	print("reputation")
	var g := _make_game(59, 18)
	var ch := g.get_char()
	_check(g.contact_rep(ch.contacts[0]) == 20, "family starts at reputation 20")
	ch.activity_actions_left = 2
	var r := g.do_contact_action(0, "cuddle")
	_check(bool(r.ok), "cuddle ok")
	_check(g.contact_rep(ch.contacts[0]) == 26, "cuddle raises reputation by 6 (got %d)" % g.contact_rep(ch.contacts[0]))
	_check(g.contact_rep(ch.contacts[1]) == 20, "the other parent's reputation is unchanged")
	# A locked action is refused below its requirement.
	ch.contacts[0].rep = 29
	ch.activity_actions_left = 2
	var locked: Dictionary = g.do_contact_action(0, "heart_talk")
	_check(not bool(locked.ok), "heart_talk refused at reputation 29")
	_check(String(locked.get("message", "")).contains("reputation"), "message names reputation")
	ch.contacts[0].rep = 30
	_check(bool(g.do_contact_action(0, "heart_talk").ok), "heart_talk open at reputation 30")
	# More actions are open at higher reputation.
	var open_at_20 := 0
	var open_at_60 := 0
	for act in g.contact_actions_for_age():
		if int(act.get("min_age", 0)) <= 18 and int(act.get("max_age", 99)) >= 18:
			if g.contact_action_unlocked(act, {"rep": 20}):
				open_at_20 += 1
			if g.contact_action_unlocked(act, {"rep": 60}):
				open_at_60 += 1
	_check(open_at_60 > open_at_20, "higher reputation opens more actions (%d -> %d)" % [open_at_20, open_at_60])
	# Every action gives or costs reputation.
	for act in db.contact_actions:
		_check(act.has("rep_gain") and int(act.rep_gain) != 0, "%s has a reputation change" % String(act.id))
		if int(act.get("min_rep", 0)) > 0:
			_check(int(act.min_rep) <= 100, "%s reputation requirement in range" % String(act.id))
	# Reputation stops at 100.
	ch.contacts[0].rep = 98
	ch.activity_actions_left = 2
	g.do_contact_action(0, "cuddle")
	_check(g.contact_rep(ch.contacts[0]) == 100, "reputation stops at 100")
	# A negative action lowers reputation.
	ch.age = 10
	ch.contacts[1].rep = 10
	ch.activity_actions_left = 2
	var pr := g.do_contact_action(1, "prank")
	_check(bool(pr.ok), "prank ok at age 10")
	_check(g.contact_rep(ch.contacts[1]) == 5, "prank lowers reputation by 5 (got %d)" % g.contact_rep(ch.contacts[1]))
	# Event effects can change reputation with a parent (by word).
	ch.contacts[0].rep = 10
	var lines: Array = []
	g._apply_effects({"rep": {"mother": 4}}, lines)
	_check(g.contact_rep(ch.contacts[0]) == 14, "rep effect raises mother reputation")
	_check(lines.size() == 1 and String(lines[0]).contains("reputation"), "rep effect adds a line")
	# Reputation survives save and load.
	var dir := "user://test_saves"
	_check(g.save_slot(2, dir), "save with reputation")
	var g2 := Game.new(db)
	_check(g2.load_slot(2, dir), "load with reputation")
	_check(g2.contact_rep(g2.get_char().contacts[0]) == 14, "reputation loaded")
	var p := SaveSystem.slot_path(2, dir)
	if FileAccess.file_exists(p):
		DirAccess.remove_absolute(p)


func _count_word(g: Game, word: String) -> int:
	var n := 0
	for c in g.get_char().contacts:
		if String(c.get("word", "")) == word:
			n += 1
	return n


func _resolve_forced(g: Game, ev_id: String, choice_index: int, pos: float = 0.0) -> void:
	var ev: Dictionary = db.event_by_id(ev_id)
	g.state.pending_events = [ev.duplicate(true)]
	g._fill_event(g.state.pending_events[0])
	g.state.event_index = 0
	g.state.outcome = {}
	g.resolve_choice(choice_index, pos)
	g.continue_after_outcome()


func test_family() -> void:
	print("family")
	var g := _make_game(81, 12)
	var ch := g.get_char()
	_check(g.contact_kind(ch.contacts[0]) == "parent", "mother is a parent")
	_check(g.contact_group(ch.contacts[0]) == "family", "parents are in Family")
	# A school event makes a friend and puts them in Friends.
	var fe: Dictionary = db.event_by_id("friend_school")
	_check(not fe.is_empty(), "friend_school exists")
	_check(g._condition_ok(fe.conditions), "friend event fits a pupil with no friend")
	_resolve_forced(g, "friend_school", 0)
	var fr: Dictionary = g._contact_by_word("friend")
	_check(not fr.is_empty(), "friend contact added by the event")
	_check(g.contact_kind(fr) == "friend" and g.contact_group(fr) == "friends", "friend is in Friends")
	_check(g.contact_rep(fr) == CharacterFactory.FRIEND_REP, "friend starts at reputation 30")
	_check(not g._condition_ok(fe.conditions), "no new friend event while a friend exists")
	# One friend at a time.
	var before_n: int = ch.contacts.size()
	var lines: Array = []
	g._apply_effects({"add_contact": "friend"}, lines)
	_check(ch.contacts.size() == before_n, "a second friend is not added")
	# Friend actions fit a friend, not a parent.
	var f_acts := _action_ids(g.contact_actions_for(fr))
	_check(f_acts.has("friend_meet") and not f_acts.has("lullaby") and not f_acts.has("partner_evening"), "friend sees friend actions only")
	var bad: Dictionary = g.do_contact_action(2, "lullaby")
	_check(not bool(bad.ok), "a parent action is refused on a friend")
	# Friend event uses the friend's name.
	_check(g._fill("Meet {friend}.", "mother").contains(String(fr.name)), "friend name fills in text")
	# Family events need a partner.
	_check(not g._condition_ok(db.event_by_id("partner_dinner").conditions), "partner event hidden without a partner")
	var age_ev := _make_game(82, 18)
	age_ev.get_char().age = 25
	var p_lines: Array = []
	age_ev._apply_effects({"add_contact": "partner"}, p_lines)
	var partner: Dictionary = age_ev._contact_by_word("partner")
	_check(not partner.is_empty(), "partner contact added")
	_check(age_ev.contact_kind(partner) == "partner" and age_ev.contact_group(partner) == "family", "partner is family")
	_check(age_ev.contact_rep(partner) == CharacterFactory.PARTNER_REP, "partner starts at reputation 60")
	_check(p_lines.size() == 1, "new partner is reported in the outcome lines")
	_check(age_ev._condition_ok({"has_contact": "partner"}), "has_contact passes with a partner")
	_check(not age_ev._condition_ok({"no_contact": "partner"}), "no_contact fails with a partner")
	var n_before: int = age_ev.get_char().contacts.size()
	age_ev._apply_effects({"add_contact": "partner"}, [])
	_check(age_ev.get_char().contacts.size() == n_before, "a second partner is not added")
	# Partner actions fit a partner, not a parent, and the role list differs.
	var p_idx: int = age_ev.get_char().contacts.size() - 1
	var p_acts := _action_ids(age_ev.contact_actions_for(partner))
	_check(p_acts.has("partner_evening") and p_acts.has("cuddle") and not p_acts.has("lullaby") and not p_acts.has("child_play"), "partner sees partner and general actions")
	var par_acts := _action_ids(age_ev.contact_actions_for(age_ev.get_char().contacts[0]))
	_check(par_acts.has("home_recipe") and par_acts.has("advice") and not par_acts.has("partner_evening"), "parent sees parent and general actions")
	var wrong_role: Dictionary = age_ev.do_contact_action(p_idx, "lullaby")
	_check(not bool(wrong_role.ok), "a parent action is refused on a partner")
	age_ev.get_char().activity_actions_left = 2
	age_ev.get_char().contacts[p_idx].rep = 20
	var ok_evening: Dictionary = age_ev.do_contact_action(p_idx, "partner_evening")
	_check(bool(ok_evening.ok), "partner evening works")
	_check(age_ev.contact_rep(partner) == 26, "partner evening raises partner reputation by 6")
	var locked_talk: Dictionary = age_ev.do_contact_action(p_idx, "partner_talk")
	_check(not bool(locked_talk.ok), "partner talk stays locked below reputation 40")
	# The wedding arc adds a partner.
	var gw := _make_game(83, 18)
	gw.get_char().age = 25
	gw.get_char().flags = {"courting": true}
	var start_ev: Dictionary = db.event_by_id("arc_court_start")
	_check(gw._condition_ok(start_ev.conditions), "courting arc fits an adult without a partner")
	_resolve_forced(gw, "arc_court_end", 0, 50.0)
	_check(not gw._contact_by_word("partner").is_empty(), "the wedding adds a partner contact")
	# Conditions allow only one courting arc at a time.
	_check(not gw._condition_ok(start_ev.conditions), "courting arc hidden once married")
	# Children: birth via event, age, limits, conditions, actions, reputation.
	var gb := _make_game(84, 18)
	var cb := gb.get_char()
	cb.age = 25
	gb._apply_effects({"add_contact": "partner"}, [])
	cb.contacts[cb.contacts.size() - 1].rep = 60
	var baby_ev: Dictionary = db.event_by_id("family_baby")
	_check(gb._condition_ok(baby_ev.conditions), "baby event fits a partnered adult with no children")
	_resolve_forced(gb, "family_baby", 0)
	_check(gb._children().size() == 1, "the baby event adds one child")
	var kid: Dictionary = gb._children()[0]
	_check(gb.contact_kind(kid) == "child" and gb.contact_group(kid) == "family", "child is family")
	_check(String(kid.relation) == "Son" or String(kid.relation) == "Daughter", "child has a son or daughter relation")
	_check(int(kid.born_year) == int(gb.world().year), "child is born in the current year")
	_check(gb.contact_age(kid) == 0, "newborn child is age 0")
	_check(gb.contact_rep(kid) == 60, "child starts at reputation 60")
	_check(gb._condition_ok({"min_children": 1}), "min_children passes")
	_check(not gb._condition_ok({"child_min_age": 1}), "child_min_age 1 fails for a newborn")
	_check(gb._condition_ok(db.event_by_id("child_first_word").conditions) == false, "first word event waits until age 1")
	gb.world().year = int(gb.world().year) + 1
	_check(gb.contact_age(kid) == 1, "child ages with the years")
	_check(gb._condition_ok({"child_min_age": 1}), "child_min_age passes at 1")
	_check(gb._condition_ok(db.event_by_id("child_first_word").conditions), "first word event fits a one-year-old child")
	_check(gb._fill("{child} and {partner}", "mother").contains(String(kid.name)), "child name fills in text")
	# Up to three children.
	gb._apply_effects({"add_contact": "child"}, [])
	gb._apply_effects({"add_contact": "child"}, [])
	_check(gb._children().size() == 3, "three children fit")
	gb._apply_effects({"add_contact": "child"}, [])
	_check(gb._children().size() == 3, "a fourth child is not added")
	_check(not gb._condition_ok({"max_children": 2}), "max_children 2 fails with three children")
	_check(not gb._condition_ok(baby_ev.conditions), "baby event stops at three children")
	# Child reputation and child actions.
	var kid_idx: int = cb.contacts.find(kid)
	_check(kid_idx >= 0, "child is in the contact list")
	var c_acts := _action_ids(gb.contact_actions_for(kid))
	_check(c_acts.has("child_play") and not c_acts.has("lullaby") and not c_acts.has("partner_evening"), "child sees child actions only")
	cb.activity_actions_left = 2
	var play: Dictionary = gb.do_contact_action(kid_idx, "child_play")
	_check(bool(play.ok), "child play works")
	_check(gb.contact_rep(kid) == 66, "child play raises child reputation by 6")
	var rep_lines: Array = []
	gb._apply_effects({"rep": {"child": 5}}, rep_lines)
	_check(gb.contact_rep(kid) == 71, "rep effect raises child reputation")
	_check(not gb.do_contact_action(kid_idx, "lullaby").ok, "a parent action is refused on a child")
	# Family contacts survive save and load.
	var dir := "user://test_saves"
	_check(gb.save_slot(3, dir), "save family")
	var g2 := Game.new(db)
	_check(g2.load_slot(3, dir), "load family")
	_check(not g2._contact_by_word("partner").is_empty(), "partner loaded")
	_check(g2._children().size() == 3, "children loaded")
	_check(g2.contact_kind(g2.get_char().contacts[0]) == "parent", "old-style parent contacts still count as parents")
	var p := SaveSystem.slot_path(3, dir)
	if FileAccess.file_exists(p):
		DirAccess.remove_absolute(p)


func test_groups() -> void:
	print("groups")
	_check(db.groups.size() == 3, "three groups loaded")
	for grp in db.groups:
		_check(grp.has("id") and grp.has("name") and grp.has("ranks") and grp.has("duties"), "%s has ranks and duties" % String(grp.id))
		_check((grp.ranks as Array).size() >= 3, "%s has at least 3 ranks" % String(grp.id))
		_check((grp.duties as Array).size() >= 3, "%s has at least 3 duties" % String(grp.id))
		_check(int(grp.ranks[0].rep) == 0 and int(grp.ranks[0].months) == 0, "%s starts with no rank needs" % String(grp.id))
		for r in grp.ranks:
			_check(String(r.get("name", "")) != "", "%s rank has a name" % String(grp.id))
			for sid in r.get("skill", {}):
				_check(db.skill_names.has(String(sid)), "%s rank uses a real skill" % String(grp.id))
		for d in grp.duties:
			_check(int(d.get("min_rank", 1)) >= 1 and int(d.get("min_rank", 1)) <= (grp.ranks as Array).size(), "%s duty rank in range" % String(grp.id))
			_check(int(d.get("rep", 0)) > 0, "%s duty raises standing" % String(grp.id))
	var g := _make_game(91, 12)
	var ch := g.get_char()
	_check(not g.is_in_group("lane_rats"), "starts in no group")
	_check(not bool(g.join_group("explorers").ok), "explorers refused under 16")
	_check(not bool(g.join_group("guild").ok), "guild refused under 16")
	_check(bool(g.join_group("lane_rats").ok), "lane rats join at 12")
	_check(g.is_in_group("lane_rats") and g.group_rank("lane_rats") == 1, "rank 1 on join")
	_check(g.group_standing("lane_rats") == int(db.groups_by_id["lane_rats"].start_rep), "standing starts at the group start value")
	_check(not bool(g.join_group("lane_rats").ok), "cannot join a group twice")
	# A duty costs 1 action, raises standing, and is locked below its rank.
	ch.activity_actions_left = 2
	var s0: int = g.group_standing("lane_rats")
	var d: Dictionary = g.do_group_duty("lane_rats", "gang_watch")
	_check(bool(d.ok), "rank-1 duty works")
	_check(g.group_standing("lane_rats") == s0 + 5, "duty raises standing by 5")
	_check(int(ch.activity_actions_left) == 1, "duty costs 1 action")
	_check(not bool(g.do_group_duty("lane_rats", "gang_cart").ok), "higher-rank duty refused at rank 1")
	ch.activity_actions_left = 0
	_check(not bool(g.do_group_duty("lane_rats", "gang_watch").ok), "duty refused with no actions")
	# Group events need membership and use flags and standing.
	_check(g._condition_ok(db.event_by_id("group_gang_start").conditions), "gang event fits a member")
	_check(not g._condition_ok(db.event_by_id("group_exp_start").conditions), "explorer event hidden for a non-member")
	var s1: int = g.group_standing("lane_rats")
	_resolve_forced(g, "group_gang_start", 0, 50.0)
	_check(bool(ch.flags.get("gang_cart_job", false)), "group event sets its flag")
	_check(g.group_standing("lane_rats") > s1, "group event raises standing")
	_check(g._condition_ok(db.event_by_id("group_gang_mid").conditions), "middle event reads the flag")
	_resolve_forced(g, "group_gang_end", 0, 0.0)
	_check(not bool(ch.flags.get("gang_cart_job", false)), "end event clears the flag")
	# Promotion needs standing, months, and the skill rank.
	ch.groups["lane_rats"].rep = 30
	ch.groups["lane_rats"].months = 0
	ch.skills["athletics"] = 0
	var recap: Array = []
	g._advance_groups(recap)
	_check(g.group_rank("lane_rats") == 1, "no promotion without the skill")
	ch.skills["athletics"] = 4
	ch.groups["lane_rats"].months = 2
	g._advance_groups(recap)
	_check(g.group_rank("lane_rats") == 2, "promotion at standing 30, 3 months, athletics Novice")
	_check(g.group_rank_name("lane_rats") == "Lookout", "rank name changes")
	_check(_recap_has(recap, "Promotion"), "promotion is in the recap")
	ch.activity_actions_left = 2
	_check(bool(g.do_group_duty("lane_rats", "gang_dues").ok), "rank-2 duty opens after promotion")
	# Explorers: joining gives the Explorer job; enrolling from Work joins the group too.
	var ge := _make_game(92, 16)
	ge.get_char().age = 16
	ge.get_char().job = "apprentice"
	_check(bool(ge.join_group("explorers").ok), "explorers join at 16")
	_check(ge.get_char().job == "explorer_recruit", "joining Explorers gives the recruit job")
	_check(bool(ge.leave_group("explorers").ok), "can leave a group")
	_check(not ge.is_in_group("explorers"), "membership removed on leave")
	ge.get_char().job = "apprentice"
	_check(bool(ge.enroll_explorer().ok), "work enrollment ok")
	_check(ge.is_in_group("explorers"), "work enrollment joins the explorers group")
	_check(ge.group_rank("explorers") == 1, "enrollment gives rank 1")
	# Save and load keep group membership, standing and months.
	var gs := _make_game(93, 16)
	gs.get_char().age = 16
	gs.join_group("guild")
	gs.get_char().groups["guild"].rep = 44
	gs.get_char().groups["guild"].months = 7
	var dir := "user://test_saves"
	_check(gs.save_slot(4, dir), "save groups")
	var g2 := Game.new(db)
	_check(g2.load_slot(4, dir), "load groups")
	_check(g2.is_in_group("guild") and g2.group_standing("guild") == 44 and int(g2.get_char().groups["guild"].months) == 7, "group data loaded")
	var p := SaveSystem.slot_path(4, dir)
	if FileAccess.file_exists(p):
		DirAccess.remove_absolute(p)


func _action_ids(list: Array) -> Array:
	var out: Array = []
	for act in list:
		out.append(String(act.id))
	return out


func _run_to(g: Game, target_year: int, target_month: int) -> void:
	var guard := 0
	while not (int(g.world().year) == target_year and int(g.world().month) == target_month) and guard < 400:
		if not g.has_pending_event():
			g.advance_step()
		elif g.has_outcome():
			g.continue_after_outcome()
		else:
			var vis := g.visible_choices()
			if vis.is_empty():
				g.continue_after_outcome()
			else:
				g.resolve_choice(vis[0], 50.0)
				g.continue_after_outcome()
		guard += 1


func test_half_demon_thread() -> void:
	print("half-demon thread")
	var g := _make_game(61, 10)
	var ch := g.get_char()
	ch.species = "half_demon"
	_run_to(g, 604, 5)
	_check(int(g.world().year) == 604 and int(g.world().month) == 5, "reached May 604")
	var pogrom: Dictionary = {}
	for ev in g.state.pending_events:
		if String(ev.id) == "half_demon_pogrom":
			pogrom = ev
	_check(not pogrom.is_empty(), "Half-Demon world event fires in May 604")
	_check(g.world().fired_world_events.has("half_demon_pogrom"), "pogrom marked fired")
	var choices: Array = pogrom.get("choices", [])
	_check(choices.size() == 3, "three ways through the pogrom")
	var ci: int = -1
	for i in choices.size():
		if String(choices[i].label).begins_with("Pull your hood"):
			ci = i
	_check(ci >= 0, "hiding choice exists")
	g.resolve_choice(ci, 0.0)
	_check(bool(ch.flags.get("hd_hiding", false)), "hiding sets the hiding flag")
	g.continue_after_outcome()
	# The hiding follow-up event fits only while hiding, after 604.
	ch.age = 8
	ch.flags.hd_hiding = true
	_check(g._condition_ok(db.event_by_id("hd_cellar").conditions), "hd_cellar fits a hiding Half-Demon after 604")
	ch.flags.hd_hiding = false
	_check(not g._condition_ok(db.event_by_id("hd_cellar").conditions), "hd_cellar hidden without the flag")
	# A human does not get the Half-Demon world event.
	var gh := _make_game(62, 10)
	gh.get_char().species = "human"
	var human_saw := false
	var guard := 0
	while not (int(gh.world().year) == 604 and int(gh.world().month) == 6) and guard < 400:
		for ev in gh.state.pending_events:
			if String(ev.id) == "half_demon_pogrom":
				human_saw = true
		if not gh.has_pending_event():
			gh.advance_step()
		else:
			var vis2 := gh.visible_choices()
			if vis2.is_empty():
				gh.continue_after_outcome()
			else:
				gh.resolve_choice(vis2[0], 50.0)
				gh.continue_after_outcome()
		guard += 1
	_check(not human_saw, "a human does not get the Half-Demon pogrom")
	_check(not gh.world().fired_world_events.has("half_demon_pogrom"), "pogrom not marked for a human")
	# The foreman event moves a Half-Demon worker to Odd Jobs.
	var gw := _make_game(63, 20)
	_force_world(gw, 605, 3)
	var cw := gw.get_char()
	cw.species = "half_demon"
	cw.job = "apprentice"
	var fm: Dictionary = db.event_by_id("hd_foreman")
	_check(gw._condition_ok(fm.conditions), "foreman event fits a Half-Demon apprentice in 605")
	gw.state.pending_events = [fm.duplicate(true)]
	gw._fill_event(gw.state.pending_events[0])
	gw.state.event_index = 0
	gw.state.outcome = {}
	var take: int = -1
	for i in fm.choices.size():
		if String(fm.choices[i].label).begins_with("Take your tools"):
			take = i
	gw.resolve_choice(take, 0.0)
	_check(cw.job == "odd_jobs", "losing the workshop job moves to Odd Jobs (got %s)" % String(cw.job))
	gw.continue_after_outcome()
	_check(not db.jobs_by_id.get("odd_jobs", {}).is_empty(), "odd_jobs job exists")
	_check(int(db.jobs_by_id["odd_jobs"].income_cogs) < int(db.jobs_by_id["apprentice"].income_cogs), "odd jobs pays less than the bench")


func test_event_data() -> void:
	print("event data")
	_check(db.events.size() >= 50, "event library is bigger (%d)" % db.events.size())
	for ev in db.events:
		for ch in ev.get("choices", []):
			if ch.has("stat"):
				_check(ContentDB.STAT_IDS.has(String(ch.stat)), "%s uses a real stat" % String(ev.id))
				_check(ch.has("difficulty"), "%s check has a difficulty" % String(ev.id))
				var d: int = int(ch.get("difficulty", 0))
				_check(d >= 1 and d <= 10, "%s difficulty %d in 1..10" % [String(ev.id), d])
				_check(ch.has("failure"), "%s check has a failure branch" % String(ev.id))
			# Every choice changes something, on a pass and on a fail.
			var ok_eff: Dictionary = ch.get("success", {}).get("effects", {})
			_check(not ok_eff.is_empty(), "%s choice '%s' has an effect" % [String(ev.id), String(ch.label)])
			if ch.has("failure"):
				var bad_eff: Dictionary = ch.get("failure", {}).get("effects", {})
				_check(not bad_eff.is_empty(), "%s choice '%s' failure has an effect" % [String(ev.id), String(ch.label)])
	# Every flag that is set is read by a later event (consequence chain).
	var set_flags: Array = []
	var all_raw := ""
	for ev in db.events:
		all_raw += JSON.stringify(ev)
		for ch in ev.get("choices", []):
			for key in ["success", "failure"]:
				var eff: Dictionary = ch.get(key, {}).get("effects", {})
				for f in eff.get("flags", {}):
					if not set_flags.has(String(f)):
						set_flags.append(String(f))
	for we in db.world_events:
		all_raw += JSON.stringify(we)
		for ch in we.get("choices", []):
			var eff2: Dictionary = ch.get("success", {}).get("effects", {})
			for f in eff2.get("flags", {}):
				if not set_flags.has(String(f)):
					set_flags.append(String(f))
	_check(set_flags.size() >= 8, "many flags are set (%d)" % set_flags.size())
	for f in set_flags:
		_check(all_raw.contains("\"flag\":\"" + String(f) + "\"") or all_raw.contains("\"not_flag\":\"" + String(f) + "\""), "flag %s is read by an event" % String(f))
	# Some events change reputation with a parent.
	var rep_uses := 0
	for ev in db.events:
		var raw: String = JSON.stringify(ev)
		if raw.contains("\"rep\":"):
			rep_uses += 1
	_check(rep_uses >= 3, "some events change reputation (%d)" % rep_uses)
	# clear_flags works.
	var g := _make_game(53, 18)
	var lines: Array = []
	g.get_char().flags = {"kept_wallet": true}
	g._apply_effects({"clear_flags": ["kept_wallet"]}, lines)
	_check(not bool(g.get_char().flags.get("kept_wallet", false)), "clear_flags removes a flag")
	# When every fitting event is on cooldown, one is still queued.
	var g2 := _make_game(51, 18)
	for ev2 in db.events:
		if g2._condition_ok(ev2.get("conditions", {})):
			g2.state.event_last_used[ev2.id] = g2.abs_month()
	g2.state.pending_events = []
	_check(g2._queue_random_event(), "an event is still queued when all are on cooldown")
	_check(g2.state.pending_events.size() == 1, "one event queued")
	var id: String = String(g2.state.pending_events[0].id)
	var base: Dictionary = db.event_by_id(id)
	_check(not base.is_empty() and g2._condition_ok(base.get("conditions", {})), "fallback event fits the age")


func test_adult_arcs() -> void:
	print("adult arcs")
	var arcs := {
		"arc_foreman_": "foreman_problem", "arc_lender_": "lender_debt", "arc_watch_": "night_watch",
		"arc_storm_": "storm_duty", "arc_rival_": "rival_shop", "arc_court_": "courting",
		"arc_parent_ill_": "parent_ill", "arc_guild_": "guild_vote", "arc_map_": "strange_map",
		"arc_friend_": "friend_trouble", "arc_apprentice_": "my_apprentice",
		"arc_hd_paper_": "hd_adult_paper", "arc_pension_": "pension_claim",
	}
	var arc_events: Array = []
	for ev in db.events:
		if String(ev.id).begins_with("arc_"):
			arc_events.append(ev)
			var c: Dictionary = ev.get("conditions", {})
			_check(int(c.get("min_age", 0)) >= 18, "%s is for adults" % String(ev.id))
			_check(int(c.get("max_age", 99)) <= 70, "%s ends by age 70" % String(ev.id))
	_check(arc_events.size() >= 40 and arc_events.size() <= 60, "40 to 60 new adult arc events (got %d)" % arc_events.size())
	var adult_only := 0
	for ev in db.events:
		if int(ev.get("conditions", {}).get("min_age", 0)) >= 18:
			adult_only += 1
	_check(adult_only >= 50, "adult-only events grew to %d" % adult_only)
	# Each arc has a start, at least two middles, and an end that clears its flag.
	for prefix in arcs:
		var flag: String = arcs[prefix]
		var starts := 0
		var middles := 0
		var ends := 0
		var sets := false
		for ev in arc_events:
			if not String(ev.id).begins_with(prefix):
				continue
			var c: Dictionary = ev.get("conditions", {})
			var is_start := String(ev.id).ends_with("_start")
			var is_end := String(ev.id).ends_with("_end")
			if is_start:
				starts += 1
				_check(not c.has("flag"), "%s has no flag condition" % String(ev.id))
			else:
				_check(String(c.get("flag", "")) == flag, "%s reads %s" % [String(ev.id), flag])
				if is_end:
					ends += 1
				else:
					middles += 1
			for ch in ev.get("choices", []):
				for key in ["success", "failure"]:
					if not ch.has(key):
						continue
					var eff: Dictionary = ch[key].get("effects", {})
					if is_start and bool(eff.get("flags", {}).get(flag, false)):
						sets = true
					if is_end:
						_check((eff.get("clear_flags", []) as Array).has(flag), "%s clears %s on %s" % [String(ev.id), flag, key])
		_check(starts == 1, "%s has one start" % prefix)
		_check(middles >= 2, "%s has at least two middle events (got %d)" % [prefix, middles])
		_check(ends == 1, "%s has one end" % prefix)
		_check(sets, "%s flag is set by its start" % prefix)
	# An end event clears its flag when played.
	var g := _make_game(71, 30)
	var ch := g.get_char()
	ch.age = 30
	ch.flags = {"parent_ill": true}
	var end_ev: Dictionary = db.event_by_id("arc_parent_ill_end")
	g.state.pending_events = [end_ev.duplicate(true)]
	g._fill_event(g.state.pending_events[0])
	g.state.event_index = 0
	g.state.outcome = {}
	g.resolve_choice(0, 50.0)
	_check(not bool(ch.flags.get("parent_ill", false)), "playing an arc end clears its flag")
	g.continue_after_outcome()
	# A middle event stays hidden without its flag and for a teen.
	var g2 := _make_game(72, 30)
	g2.get_char().age = 30
	var mid: Dictionary = db.event_by_id("arc_guild_bribe")
	_check(not g2._condition_ok(mid.conditions), "middle event hidden without its flag")
	g2.get_char().flags.guild_vote = true
	_check(g2._condition_ok(mid.conditions), "middle event fits an adult with the flag")
	g2.get_char().age = 17
	_check(not g2._condition_ok(mid.conditions), "middle event hidden for a teen")
