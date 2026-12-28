class_name LifeScreen
extends Control

# The main play screen: top bar, stat sidebar with tabs, centre content
# (event card, outcome card, or the selected tab), and the bottom bar.

const TABS := ["life", "work", "contacts", "activities", "market", "map", "world", "groups"]

var main
var game: Game
var tab: String = "life"
var market_mode: String = "buy"
var flash: String = ""
var overlay: Control = null
var menu_message: String = ""
var popup_contact: int = -1
var popup_message: String = ""
var centre_box: VBoxContainer
var check_choice: int = -1
var check_pos: float = 0.0
var check_dir: float = 1.0
var _bar_area: Control = null
var _zone_rect: ColorRect = null
var _marker: ColorRect = null
const CHECK_SPEED := 85.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	refresh()


func refresh(keep_check: bool = false) -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	overlay = null
	popup_contact = -1
	popup_message = ""
	_bar_area = null
	_zone_rect = null
	_marker = null
	if not keep_check:
		check_choice = -1
	_build()


# ------------------------------------------------------------------ layout --

func _build() -> void:
	var ch: Dictionary = game.get_char()
	var bg := ColorRect.new()
	bg.color = Ui.COL_BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)
	root.add_child(_build_topbar(ch))

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	root.add_child(body)
	body.add_child(_build_sidebar(ch))

	var centre_panel := Ui.panel()
	centre_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	centre_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(centre_panel)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	centre_panel.add_child(scroll)

	centre_box = VBoxContainer.new()
	centre_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	centre_box.add_theme_constant_override("separation", 8)
	scroll.add_child(centre_box)

	root.add_child(_build_bottombar(ch))
	_build_centre()


func _build_topbar(ch: Dictionary) -> Control:
	var p := Ui.panel()
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	p.add_child(hb)
	hb.add_child(Ui.label(String(ch.name), 26, Ui.COL_BRASS, true))
	hb.add_child(Ui.label(UiText.t("life.age") % int(ch.age), 18))
	hb.add_child(Ui.label("·", 18, Ui.COL_MUTED))
	hb.add_child(Ui.label(game.date_text(), 18))
	hb.add_child(Ui.spacer(true))
	hb.add_child(Ui.label(UiText.t("life.coins") % int(ch.money_cogs), 18, Ui.COL_BRASS))
	var mb := Ui.button(UiText.t("life.menu"))
	mb.pressed.connect(_open_menu)
	hb.add_child(mb)
	return p


func _build_sidebar(ch: Dictionary) -> Control:
	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(330, 0)
	side.add_theme_constant_override("separation", 8)

	var stats_panel := Ui.panel()
	side.add_child(stats_panel)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 4)
	stats_panel.add_child(sv)
	for sid in ContentDB.STAT_IDS:
		var val: int = int(ch.stats[sid])
		var cap: int = int(ch.caps[sid])
		var row := HBoxContainer.new()
		row.add_child(Ui.expand_h(Ui.label(game.db.stat_name(sid), 18)))
		row.add_child(Ui.label("%d/%d" % [val, cap], 16, Ui.COL_MUTED))
		sv.add_child(row)
		sv.add_child(_bar(val, cap))
	sv.add_child(Ui.spacer(false, 4))
	var ess_row := HBoxContainer.new()
	ess_row.add_child(Ui.expand_h(Ui.label(UiText.t("life.essence"), 18)))
	ess_row.add_child(Ui.label("%d/%d" % [int(ch.essence.current), int(ch.essence.max)], 16, Ui.COL_MUTED))
	sv.add_child(ess_row)
	sv.add_child(_bar(int(ch.essence.current), int(ch.essence.max)))

	var tabs_panel := Ui.panel()
	side.add_child(tabs_panel)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 6)
	tabs_panel.add_child(tv)
	var locked: bool = game.has_pending_event() or not game.is_alive()
	for key in TABS:
		var k: String = String(key)
		var b := Ui.button(UiText.t("tab." + k))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if tab == k and not locked:
			Ui.selected_button(b)
		b.disabled = locked
		b.pressed.connect(func(): _on_tab(k))
		tv.add_child(b)
	return side


func _build_bottombar(ch: Dictionary) -> Control:
	var p := Ui.panel()
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 18)
	p.add_child(hb)
	hb.add_child(Ui.label(UiText.t("life.activities_left") % int(ch.activity_actions_left), 16, Ui.COL_MUTED))
	hb.add_child(Ui.spacer(true))
	var adv := Ui.button(game.advance_label(), true)
	adv.custom_minimum_size = Vector2(250, 46)
	adv.disabled = game.has_pending_event() or not game.is_alive()
	adv.pressed.connect(_on_advance)
	hb.add_child(adv)
	return p


func _bar(value: int, maxv: int) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.max_value = maxf(1.0, float(maxv))
	pb.value = float(value)
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(0, 10)
	return pb


# ------------------------------------------------------------------ centre --

func _build_centre() -> void:
	if not flash.is_empty():
		var fl := Ui.wrap_label(flash, 17, Ui.COL_GREEN)
		centre_box.add_child(fl)
	if check_choice >= 0 and game.has_pending_event() and not game.has_outcome():
		_build_check_card()
	elif game.has_outcome():
		_build_outcome_card()
	elif game.has_pending_event():
		_build_event_card()
	else:
		_build_tab()


func _build_event_card() -> void:
	var ev: Dictionary = game.current_event()
	var idx: int = int(game.state.event_index)
	centre_box.add_child(Ui.label(UiText.t("event.counter") % [idx + 1, game.state.pending_events.size()], 15, Ui.COL_MUTED))
	centre_box.add_child(PlaceholderArt.new(String(ev.get("image", "street"))))
	centre_box.add_child(_h2(String(ev.get("title", ""))))
	centre_box.add_child(Ui.wrap_label(String(ev.get("text", "")), 20, Ui.COL_TEXT))
	centre_box.add_child(Ui.spacer(false, 4))
	var vis: Array = game.visible_choices()
	var choices: Array = ev.get("choices", [])
	for i in vis:
		var c: Dictionary = choices[int(i)]
		var text: String = String(c.get("label", ""))
		if c.has("stat"):
			var z: Dictionary = game.check_zone(c)
			text += "    (" + (UiText.t("event.check") % [game.db.stat_name(String(c.stat)), int(z.value), int(z.need), int(round(float(z.width)))]) + ")"
		var b := Ui.button(text)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(0, 48)
		var choice_index: int = int(i)
		b.pressed.connect(func(): _on_choice(choice_index))
		centre_box.add_child(b)
	if vis.size() < choices.size():
		centre_box.add_child(Ui.wrap_label(UiText.t("event.hidden_hint"), 15, Ui.COL_MUTED))


func _build_outcome_card() -> void:
	var out: Dictionary = game.state.outcome
	centre_box.add_child(PlaceholderArt.new(String(out.get("image", "street"))))
	centre_box.add_child(_h2(String(out.get("title", ""))))
	if bool(out.get("checked", false)):
		var stat_name: String = game.db.stat_name(String(out.get("stat", "")))
		var ok: bool = bool(out.get("success", false))
		var key: String = "event.check_pass" if ok else "event.check_fail"
		centre_box.add_child(Ui.label(UiText.t(key) % [stat_name, int(out.get("had", 0)), int(out.get("need", 0))], 16, Ui.COL_GREEN if ok else Ui.COL_RED))
	centre_box.add_child(Ui.wrap_label(String(out.get("text", "")), 20, Ui.COL_TEXT))
	var lines: Array = out.get("lines", [])
	if not lines.is_empty():
		centre_box.add_child(Ui.spacer(false, 4))
		for l in lines:
			centre_box.add_child(Ui.label("•  " + String(l), 17, Ui.COL_BRASS))
	centre_box.add_child(Ui.spacer(false, 8))
	var finish: bool = not game.is_alive()
	var b := Ui.button(UiText.t("event.finish") if finish else UiText.t("event.continue"), true)
	b.custom_minimum_size = Vector2(0, 48)
	b.pressed.connect(_on_continue)
	centre_box.add_child(b)


# ------------------------------------------------------------ skill check --

func _build_check_card() -> void:
	var ev: Dictionary = game.current_event()
	var choices: Array = ev.get("choices", [])
	if check_choice < 0 or check_choice >= choices.size():
		return
	var c: Dictionary = choices[check_choice]
	var z: Dictionary = game.check_zone(c)
	centre_box.add_child(Ui.label(UiText.t("event.counter") % [int(game.state.event_index) + 1, game.state.pending_events.size()], 15, Ui.COL_MUTED))
	centre_box.add_child(_h2(String(ev.get("title", ""))))
	centre_box.add_child(_h3(UiText.t("check.heading")))
	centre_box.add_child(Ui.wrap_label(String(c.get("label", "")), 20, Ui.COL_TEXT))
	centre_box.add_child(Ui.label(UiText.t("event.check") % [game.db.stat_name(String(c.stat)), int(z.value), int(z.need), int(round(float(z.width)))], 18, Ui.COL_BRASS))
	centre_box.add_child(Ui.wrap_label(UiText.t("check.help"), 16, Ui.COL_MUTED))
	centre_box.add_child(Ui.spacer(false, 6))
	_bar_area = Control.new()
	_bar_area.custom_minimum_size = Vector2(0, 46)
	_bar_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bar_area.clip_contents = true
	centre_box.add_child(_bar_area)
	var bg := ColorRect.new()
	bg.color = Ui.COL_DARK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bar_area.add_child(bg)
	_zone_rect = ColorRect.new()
	_zone_rect.color = Color("b98f3a")
	_bar_area.add_child(_zone_rect)
	_marker = ColorRect.new()
	_marker.color = Ui.COL_TEXT
	_bar_area.add_child(_marker)
	centre_box.add_child(Ui.spacer(false, 6))
	var stop_b := Ui.button(UiText.t("check.stop"), true)
	stop_b.custom_minimum_size = Vector2(0, 52)
	stop_b.pressed.connect(_on_check_stop)
	centre_box.add_child(stop_b)


func _process(delta: float) -> void:
	if check_choice < 0 or _bar_area == null or not is_instance_valid(_bar_area):
		return
	check_pos += check_dir * CHECK_SPEED * delta
	if check_pos >= 100.0:
		check_pos = 100.0
		check_dir = -1.0
	elif check_pos <= 0.0:
		check_pos = 0.0
		check_dir = 1.0
	_layout_check()


func _layout_check() -> void:
	if _bar_area == null or _zone_rect == null or _marker == null:
		return
	var w: float = maxf(1.0, _bar_area.size.x)
	var h: float = _bar_area.size.y
	var choices: Array = game.current_event().get("choices", [])
	if check_choice < 0 or check_choice >= choices.size():
		return
	var z: Dictionary = game.check_zone(choices[check_choice])
	var zw: float = w * float(z.width) / 100.0
	_zone_rect.position = Vector2(w * (float(z.center) / 100.0) - zw / 2.0, 0.0)
	_zone_rect.size = Vector2(zw, h)
	_marker.position = Vector2(w * check_pos / 100.0 - 3.0, 0.0)
	_marker.size = Vector2(6.0, h)


func _on_check_stop() -> void:
	if check_choice < 0:
		return
	var idx: int = check_choice
	check_choice = -1
	var res: Dictionary = game.resolve_choice(idx, check_pos)
	if not bool(res.get("ok", false)):
		refresh()
		return
	main.autosave()
	refresh()


func _h2(text: String) -> Label:
	return Ui.label(text, 30, Ui.COL_BRASS, true)


func _h3(text: String) -> Label:
	var l := Ui.label(text, 20, Ui.COL_BRASS, true)
	return l


func _p(text: String, color: Color = Ui.COL_TEXT, size: int = 18) -> void:
	centre_box.add_child(Ui.wrap_label(text, size, color))


func _bullet(text: String, color: Color = Ui.COL_TEXT, size: int = 18) -> void:
	_p("•  " + text, color, size)


# -------------------------------------------------------------------- tabs --

func _build_tab() -> void:
	match tab:
		"life":
			_tab_life()
		"work":
			_tab_work()
		"contacts":
			_tab_contacts()
		"activities":
			_tab_activities()
		"market":
			_tab_market()
		"map":
			_tab_map()
		"world":
			_tab_world()
		_:
			_tab_groups()


func _tab_life() -> void:
	var ch: Dictionary = game.get_char()
	centre_box.add_child(_h2(UiText.t("tab.life")))
	centre_box.add_child(_h3(UiText.t("life_tab.this_month")))
	var lines: Array = []
	for l in game.state.last_recap:
		lines.append(String(l))
	for l in game.state.month_recap:
		lines.append(String(l))
	if lines.is_empty():
		_p(UiText.t("life_tab.empty"), Ui.COL_MUTED)
	else:
		for l in lines:
			_bullet(l)

	centre_box.add_child(Ui.spacer(false, 6))
	centre_box.add_child(_h3(UiText.t("life_tab.decisions")))
	var dec: Array = ch.decisions
	if dec.is_empty():
		_p(UiText.t("life_tab.no_decisions"), Ui.COL_MUTED)
	else:
		var start_idx: int = maxi(0, dec.size() - 15)
		for i in range(dec.size() - 1, start_idx - 1, -1):
			var d: Dictionary = dec[i]
			_bullet("%s %d — %s" % [game.db.month_name(int(d.month)), int(d.year), String(d.text)], Ui.COL_TEXT, 17)

	centre_box.add_child(Ui.spacer(false, 6))
	centre_box.add_child(_h3(UiText.t("life_tab.character")))
	_p("%s — %s, %d" % [
		String(ch.name),
		String(ContentDB.SPECIES_NAMES.get(String(ch.species), String(ch.species))),
		int(ch.age),
	], Ui.COL_TEXT, 20)
	var origin: Dictionary = game.db.origin_by_id(String(ch.origin_id))
	_p(UiText.t("life_tab.born") % [game.db.month_name(int(ch.birth_month)), int(ch.birth_year), String(origin.get("name", ""))], Ui.COL_MUTED, 16)
	var look: Dictionary = ch.appearance
	_p(UiText.t("life_tab.look") % [
		ContentDB.LOOK_NAMES.get(String(look.skin), String(look.skin)),
		ContentDB.LOOK_NAMES.get(String(look.hair_color), String(look.hair_color)),
		ContentDB.LOOK_NAMES.get(String(look.hair_style), String(look.hair_style)),
		ContentDB.LOOK_NAMES.get(String(look.accessory), String(look.accessory)),
	], Ui.COL_MUTED, 16)
	_p(game.occupation_name(), Ui.COL_MUTED, 16)

	centre_box.add_child(Ui.spacer(false, 6))
	centre_box.add_child(_h3(UiText.t("life_tab.traits")))
	for tid in ch.traits:
		var t: Dictionary = game.db.traits_by_id.get(String(tid), {})
		_bullet("%s — %s" % [String(t.get("name", tid)), String(t.get("description", ""))], Ui.COL_TEXT, 17)

	centre_box.add_child(Ui.spacer(false, 6))
	centre_box.add_child(_h3(UiText.t("life_tab.skills")))
	for sk in game.db.skills:
		var sid: String = String(sk.id)
		var rank: int = game.skill_rank(sid)
		var xp: int = int(ch.skills.get(sid, 0))
		if rank <= 0:
			_bullet(UiText.t("life_tab.skill_none") % [String(sk.name)], Ui.COL_MUTED, 17)
		else:
			_bullet(UiText.t("life_tab.skill_rank") % [String(sk.name), game.db.rank_name(rank), xp], Ui.COL_TEXT, 17)

	centre_box.add_child(Ui.spacer(false, 6))
	var caps_parts: Array = []
	for sid in ContentDB.STAT_IDS:
		caps_parts.append("%s %d" % [game.db.stat_name(sid), int(ch.caps[sid])])
	_p(UiText.t("life_tab.caps") % ", ".join(caps_parts), Ui.COL_MUTED, 15)


func _tab_work() -> void:
	var ch: Dictionary = game.get_char()
	centre_box.add_child(_h2(UiText.t("tab.work")))
	var job: Dictionary = game.db.jobs_by_id.get(String(ch.job), {})
	centre_box.add_child(_h3(UiText.t("work.current")))
	_p("%s — %s" % [String(job.get("name", "?")), UiText.t("work.income") % int(job.get("income_cogs", 0))], Ui.COL_TEXT, 20)
	_p(UiText.t("work.months") % int(ch.months_in_job), Ui.COL_MUTED, 16)
	var raises: Array = []
	for sid in job.get("raises", []):
		raises.append(game.db.stat_name(String(sid)))
	_p(UiText.t("work.raises") + " " + (", ".join(raises) if not raises.is_empty() else "—"))
	var sk_lines: Array = []
	for sid in job.get("skills", []):
		sk_lines.append("%s — %s" % [game.db.skill_name(String(sid)), game.db.rank_name(game.skill_rank(String(sid)))])
	_p(UiText.t("work.skills") + " " + ("; ".join(sk_lines) if not sk_lines.is_empty() else "—"))

	centre_box.add_child(Ui.spacer(false, 4))
	var nxt: Array = job.get("next", [])
	var after: int = int(job.get("promote_after_months", 0))
	if after > 0 and not nxt.is_empty():
		centre_box.add_child(_h3(UiText.t("work.promotion_next")))
		var nj: Dictionary = game.db.jobs_by_id.get(String(nxt[0]), {})
		_p("%s — %s" % [String(nj.get("name", "")), UiText.t("work.income") % int(nj.get("income_cogs", 0))], Ui.COL_BRASS, 20)
		var req_parts: Array = []
		req_parts.append(UiText.t("work.req_months") % [mini(int(ch.months_in_job), after), after])
		for sid in job.get("requires_skill", {}):
			req_parts.append(UiText.t("work.req_skill") % [game.db.skill_name(String(sid)), game.db.rank_name(int(job.requires_skill[sid]))])
		_p(UiText.t("work.requirements") % ", ".join(req_parts), Ui.COL_MUTED, 16)
	else:
		_p(UiText.t("work.promotion_none"), Ui.COL_MUTED, 16)

	centre_box.add_child(Ui.spacer(false, 6))
	if game.can_enroll_explorer():
		var eb := Ui.button(UiText.t("work.enroll"), true)
		eb.custom_minimum_size = Vector2(0, 48)
		eb.pressed.connect(_on_enroll_explorer)
		centre_box.add_child(eb)
	elif String(ch.job) == "explorer_recruit" or String(ch.job) == "explorer_officer":
		_p(UiText.t("work.served"), Ui.COL_BRASS, 18)
	else:
		_p(UiText.t("work.enroll_min_age"), Ui.COL_MUTED, 16)

	centre_box.add_child(Ui.spacer(false, 8))
	centre_box.add_child(_h3(UiText.t("work.paths_heading")))
	for j in game.db.jobs:
		var is_cur: bool = String(j.id) == String(ch.job)
		var line: String = "%s %s — %s" % ["▶" if is_cur else "•", String(j.name), UiText.t("work.income") % int(j.income_cogs)]
		if is_cur:
			line += "  (%s)" % UiText.t("work.you_are_here")
		_p(line, Ui.COL_BRASS if is_cur else Ui.COL_TEXT, 18)


func _tab_contacts() -> void:
	var ch: Dictionary = game.get_char()
	centre_box.add_child(_h2(UiText.t("tab.contacts")))
	_p(UiText.t("contacts.hint"), Ui.COL_MUTED, 16)
	# Groups: Family (parents, partner, children) then Friends.
	for group in ["family", "friends"]:
		var members: Array = []
		for i in ch.contacts.size():
			if game.contact_group(ch.contacts[i]) == String(group):
				members.append(i)
		if members.is_empty():
			continue
		var group_name: String = UiText.t("contacts." + String(group))
		centre_box.add_child(_h3(group_name))
		for i in members:
			var c: Dictionary = ch.contacts[i]
			var card := Ui.panel()
			card.mouse_filter = Control.MOUSE_FILTER_STOP
			card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			var hb := HBoxContainer.new()
			hb.add_theme_constant_override("separation", 14)
			card.add_child(hb)
			hb.add_child(_portrait_for(c))
			var v := VBoxContainer.new()
			v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			v.add_theme_constant_override("separation", 4)
			hb.add_child(v)
			v.add_child(Ui.label(String(c.name), 24, Ui.COL_BRASS, true))
			var sub: String = "%s — %s" % [String(c.relation), group_name]
			if game.contact_age(c) >= 0:
				sub += "  ·  " + (UiText.t("contacts.child_age") % game.contact_age(c))
			v.add_child(Ui.label(sub, 16, Ui.COL_MUTED))
			v.add_child(Ui.label(UiText.t("contacts.rep") % [game.contact_rep(c), Game.REP_MAX], 15, Ui.COL_TEXT))
			var ob := Ui.button(UiText.t("contacts.open"))
			ob.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var idx: int = i
			ob.pressed.connect(func(): _open_contact_popup(idx))
			hb.add_child(ob)
			card.gui_input.connect(func(ev):
				if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
					_open_contact_popup(idx)
			)
			centre_box.add_child(card)


func _tab_activities() -> void:
	var ch: Dictionary = game.get_char()
	centre_box.add_child(_h2(UiText.t("tab.activities")))
	_p(UiText.t("activities.left") % int(ch.activity_actions_left), Ui.COL_MUTED, 16)
	if int(ch.activity_actions_left) <= 0:
		_p(UiText.t("activities.none_left"), Ui.COL_RED, 16)
	if game.activities_for_age().is_empty():
		_p(UiText.t("activities.all_locked"), Ui.COL_MUTED, 16)
	# Unlocked activities first, then locked ones (greyed, with the age they open).
	var ordered: Array = []
	for act in game.db.activities:
		if game.activity_unlocked(act):
			ordered.append(act)
	for act in game.db.activities:
		if not game.activity_unlocked(act):
			ordered.append(act)
	for act in ordered:
		var unlocked: bool = game.activity_unlocked(act)
		var card := Ui.panel()
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		card.add_child(hb)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 2)
		hb.add_child(v)
		if unlocked:
			v.add_child(Ui.label(String(act.name), 20, Ui.COL_BRASS))
			v.add_child(Ui.wrap_label(String(act.description), 16, Ui.COL_MUTED))
			var cost: int = int(act.get("cost_cogs", 0))
			var meta: String = (UiText.t("activities.cost") % cost if cost > 0 else UiText.t("activities.free")) + "   ·   " + _effects_summary(act.get("effects", {}))
			v.add_child(Ui.label(meta, 15, Ui.COL_TEXT))
			var b := Ui.button(UiText.t("activities.do"))
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			b.disabled = int(ch.activity_actions_left) <= 0 or int(ch.money_cogs) < cost
			var aid: String = String(act.id)
			b.pressed.connect(func(): _on_activity(aid))
			hb.add_child(b)
		else:
			v.add_child(Ui.label(String(act.name), 20, Color("7d7462")))
			v.add_child(Ui.wrap_label(UiText.t("activities.locked") % game.activity_lock_age(act), 16, Ui.COL_MUTED))
			var lb := Ui.button(UiText.t("activities.locked_btn"))
			lb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			lb.disabled = true
			hb.add_child(lb)
		centre_box.add_child(card)


func _tab_market() -> void:
	var ch: Dictionary = game.get_char()
	centre_box.add_child(_h2(UiText.t("tab.market")))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	centre_box.add_child(hb)
	var bb := Ui.button(UiText.t("market.buy"))
	if market_mode == "buy":
		Ui.selected_button(bb)
	bb.pressed.connect(func(): _set_market_mode("buy"))
	hb.add_child(bb)
	var ob := Ui.button(UiText.t("market.owned"))
	if market_mode == "owned":
		Ui.selected_button(ob)
	ob.pressed.connect(func(): _set_market_mode("owned"))
	hb.add_child(ob)
	hb.add_child(Ui.spacer(true))
	hb.add_child(Ui.label(UiText.t("life.coins") % int(ch.money_cogs), 18, Ui.COL_BRASS))
	centre_box.add_child(Ui.spacer(false, 4))
	if market_mode == "buy":
		for item in game.db.items:
			var card := Ui.panel()
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 12)
			card.add_child(row)
			var v := VBoxContainer.new()
			v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(v)
			v.add_child(Ui.label(String(item.name), 20, Ui.COL_BRASS))
			v.add_child(Ui.wrap_label(String(item.description), 16, Ui.COL_MUTED))
			var price: int = int(item.price_cogs)
			var b := Ui.button(UiText.t("market.buy_btn") % price)
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			b.disabled = int(ch.money_cogs) < price
			var iid: String = String(item.id)
			b.pressed.connect(func(): _on_buy(iid))
			row.add_child(b)
			centre_box.add_child(card)
	else:
		var any: bool = false
		for item in game.db.items:
			var count: int = int(ch.inventory.get(item.id, 0))
			if count > 0:
				any = true
				_bullet("%s ×%d — %s" % [String(item.name), count, String(item.description)])
		if not any:
			_p(UiText.t("market.owned_empty"), Ui.COL_MUTED)


func _tab_map() -> void:
	centre_box.add_child(_h2(UiText.t("tab.map")))
	var origin: Dictionary = game.db.origin_by_id("district3")
	var card := Ui.panel()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)
	v.add_child(Ui.label(UiText.t("map.district3_title"), 22, Ui.COL_BRASS, true))
	v.add_child(Ui.wrap_label(String(origin.get("description", "")), 18, Ui.COL_TEXT))
	centre_box.add_child(card)
	_p(UiText.t("map.placeholder"), Ui.COL_MUTED, 16)


func _tab_world() -> void:
	centre_box.add_child(_h2(UiText.t("tab.world")))
	centre_box.add_child(_h3(UiText.t("world.news")))
	var news: Array = game.world().news
	if news.is_empty():
		_p(UiText.t("world.no_news"), Ui.COL_MUTED)
	else:
		for i in range(news.size() - 1, -1, -1):
			var n: Dictionary = news[i]
			_p("%s %d — %s" % [game.db.month_name(int(n.month)), int(n.year), String(n.title)], Ui.COL_BRASS, 19)
			_p(String(n.text), Ui.COL_TEXT, 17)
	centre_box.add_child(Ui.spacer(false, 8))
	centre_box.add_child(_h3(UiText.t("world.changes")))
	_p(UiText.t("world.changes_placeholder"), Ui.COL_MUTED, 16)


func _tab_groups() -> void:
	var ch: Dictionary = game.get_char()
	centre_box.add_child(_h2(UiText.t("tab.groups")))
	if game.joined_group_ids().is_empty():
		_p(UiText.t("groups.empty"), Ui.COL_MUTED)
	_p(UiText.t("groups.note"), Ui.COL_MUTED, 16)
	for grp in game.db.groups:
		var gid: String = String(grp.id)
		var card := Ui.panel()
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 6)
		card.add_child(v)
		var joined: bool = game.is_in_group(gid)
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 12)
		v.add_child(head)
		var title := Ui.label(String(grp.name), 22, Ui.COL_BRASS, true)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(title)
		if joined:
			var lb := Ui.button(UiText.t("groups.leave"))
			lb.pressed.connect(func(): _on_leave_group(gid))
			head.add_child(lb)
		else:
			var jb := Ui.button(UiText.t("groups.join"))
			jb.disabled = int(ch.age) < int(grp.get("min_age", 0))
			jb.pressed.connect(func(): _on_join_group(gid))
			head.add_child(jb)
		v.add_child(Ui.wrap_label(String(grp.description), 17, Ui.COL_TEXT))
		if not joined:
			v.add_child(Ui.label(UiText.t("groups.join_min_age") % int(grp.get("min_age", 0)), 15, Ui.COL_MUTED))
			centre_box.add_child(card)
			continue
		var ranks: Array = grp.get("ranks", [])
		v.add_child(Ui.label(UiText.t("groups.rank") % [game.group_rank_name(gid), game.group_rank(gid), ranks.size()], 17, Ui.COL_TEXT))
		v.add_child(Ui.label(UiText.t("groups.standing") % [game.group_standing(gid), Game.REP_MAX], 16, Ui.COL_TEXT))
		var nxt: Dictionary = game.group_next_rank(gid)
		if nxt.is_empty():
			v.add_child(Ui.label(UiText.t("groups.next_none"), 15, Ui.COL_MUTED))
		else:
			v.add_child(Ui.label(UiText.t("groups.next") % String(nxt.get("name", "")), 15, Ui.COL_MUTED))
		for duty in grp.get("duties", []):
			var did: String = String(duty.id)
			var row := Ui.panel()
			var rh := HBoxContainer.new()
			rh.add_theme_constant_override("separation", 12)
			row.add_child(rh)
			var rv := VBoxContainer.new()
			rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			rv.add_theme_constant_override("separation", 2)
			rh.add_child(rv)
			var locked: bool = game.group_duty_locked(duty, gid)
			rv.add_child(Ui.label(String(duty.name), 19, Color("7d7462") if locked else Ui.COL_BRASS))
			rv.add_child(Ui.wrap_label(String(duty.description), 15, Ui.COL_MUTED))
			if locked:
				var min_rank: int = int(duty.get("min_rank", 1))
				var rname: String = String(ranks[clampi(min_rank - 1, 0, ranks.size() - 1)].get("name", "")) if not ranks.is_empty() else ""
				rv.add_child(Ui.label(UiText.t("groups.duty_locked") % rname, 15, Ui.COL_RED))
				var lock_b := Ui.button(UiText.t("contacts.rep_locked_btn"))
				lock_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				lock_b.disabled = true
				rh.add_child(lock_b)
			else:
				var meta: String = _effects_summary(duty.get("effects", {}))
				var gain: int = int(duty.get("rep", 0))
				meta += ("   ·   " if meta != "" else "") + ("Standing +%d" % gain if gain >= 0 else "Standing %d" % gain)
				rv.add_child(Ui.label(meta, 15, Ui.COL_TEXT))
				var b := Ui.button(UiText.t("activities.do"))
				b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				b.disabled = int(ch.activity_actions_left) <= 0
				b.pressed.connect(func(): _on_group_duty(gid, did))
				rh.add_child(b)
			v.add_child(row)
		centre_box.add_child(card)


# ---------------------------------------------------------------- helpers --

func _effects_summary(effects: Dictionary) -> String:
	var parts: Array = []
	if effects.has("stats"):
		for sid in effects.stats:
			parts.append("%s +%d" % [game.db.stat_name(String(sid)), int(effects.stats[sid])])
	if effects.has("skills_xp"):
		for sid in effects.skills_xp:
			parts.append("%s xp +%d" % [game.db.skill_name(String(sid)), int(effects.skills_xp[sid])])
	if effects.has("essence"):
		parts.append("Essence %s%d" % ["+" if int(effects.essence) > 0 else "", int(effects.essence)])
	if effects.has("money"):
		parts.append("Cogs %s%d" % ["+" if int(effects.money) > 0 else "", int(effects.money)])
	return ", ".join(parts) if not parts.is_empty() else "—"


# ---------------------------------------------------------------- actions --

func _on_tab(key: String) -> void:
	tab = key
	flash = ""
	refresh()


func _set_market_mode(mode: String) -> void:
	market_mode = mode
	refresh()


func _on_advance() -> void:
	flash = ""
	var res: Dictionary = game.advance_step()
	if not bool(res.get("ok", false)):
		return
	main.autosave()
	if not game.is_alive():
		main.show_ending()
		return
	# With no events, show the recap of what changed.
	if not game.has_pending_event():
		tab = "life"
	refresh()


func _on_choice(choice_index: int) -> void:
	flash = ""
	var choices: Array = game.current_event().get("choices", [])
	if choice_index >= 0 and choice_index < choices.size() and choices[choice_index].has("stat"):
		# A stat choice opens the skill-check mini-game.
		check_choice = choice_index
		check_pos = 0.0
		check_dir = 1.0
		refresh(true)
		return
	var res: Dictionary = game.resolve_choice(choice_index)
	if not bool(res.get("ok", false)):
		return
	main.autosave()
	refresh()


func _on_continue() -> void:
	game.continue_after_outcome()
	main.autosave()
	if game.is_alive():
		refresh()
	else:
		main.show_ending()


func _on_activity(activity_id: String) -> void:
	flash = ""
	var res: Dictionary = game.do_activity(activity_id)
	if bool(res.get("ok", false)):
		flash = String(res.get("message", ""))
		main.autosave()
	refresh()


func _on_buy(item_id: String) -> void:
	flash = ""
	var res: Dictionary = game.buy_item(item_id)
	if bool(res.get("ok", false)):
		var item: Dictionary = game.db.item_by_id(item_id)
		flash = UiText.t("market.bought") % String(item.get("name", item_id))
		main.autosave()
	else:
		flash = String(res.get("message", ""))
	refresh()


func _on_enroll_explorer() -> void:
	flash = ""
	var res: Dictionary = game.enroll_explorer()
	if bool(res.get("ok", false)):
		flash = UiText.t("work.enrolled")
		main.autosave()
	else:
		flash = String(res.get("message", ""))
	refresh()


func _on_join_group(group_id: String) -> void:
	flash = ""
	var res: Dictionary = game.join_group(group_id)
	flash = String(res.get("message", ""))
	if bool(res.get("ok", false)):
		main.autosave()
	refresh()


func _on_leave_group(group_id: String) -> void:
	flash = ""
	var res: Dictionary = game.leave_group(group_id)
	flash = String(res.get("message", ""))
	if bool(res.get("ok", false)):
		main.autosave()
	refresh()


func _on_group_duty(group_id: String, duty_id: String) -> void:
	flash = ""
	var res: Dictionary = game.do_group_duty(group_id, duty_id)
	if bool(res.get("ok", false)):
		flash = "%s — %s: %s" % [String(res.get("group", "")), String(res.get("duty", "")), String(res.get("message", ""))]
		main.autosave()
	else:
		flash = String(res.get("message", ""))
	refresh()


# ------------------------------------------------------- character popup --

func _portrait_for(c: Dictionary) -> Portrait:
	var p := Portrait.new()
	var look: Dictionary = c.get("look", {})
	if look.is_empty():
		var g: String = String(c.get("gender", "female"))
		look = {
			"skin": "fair",
			"hair_style": "long" if g == "female" else "short",
			"hair_color": "brown",
			"accessory": "none",
		}
	p.set_look(look)
	return p


func _open_contact_popup(index: int) -> void:
	popup_contact = index
	popup_message = ""
	flash = ""
	overlay = Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	_build_contact_popup()


func _close_contact_popup() -> void:
	var msg: String = popup_message
	if overlay != null:
		overlay.queue_free()
		overlay = null
	popup_contact = -1
	popup_message = ""
	flash = msg
	refresh()


func _build_contact_popup() -> void:
	if overlay == null:
		return
	for c in overlay.get_children():
		overlay.remove_child(c)
		c.queue_free()
	var ch: Dictionary = game.get_char()
	if popup_contact < 0 or popup_contact >= ch.contacts.size():
		return
	var contact: Dictionary = ch.contacts[popup_contact]
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(cc)
	var panel := Ui.panel()
	cc.add_child(panel)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(700, 0)
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)

	# Header: portrait, name, activity actions left.
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	box.add_child(head)
	head.add_child(_portrait_for(contact))
	var hv := VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.add_theme_constant_override("separation", 4)
	head.add_child(hv)
	hv.add_child(Ui.label(String(contact.name), 30, Ui.COL_BRASS, true))
	hv.add_child(Ui.label(String(contact.relation), 17, Ui.COL_MUTED))
	hv.add_child(Ui.label(UiText.t("contacts.rep") % [game.contact_rep(contact), Game.REP_MAX], 17, Ui.COL_TEXT))
	var left: int = int(ch.activity_actions_left)
	hv.add_child(Ui.label(UiText.t("contacts.actions_left") % left, 17, Ui.COL_GREEN if left > 0 else Ui.COL_RED))
	if left <= 0:
		hv.add_child(Ui.label(UiText.t("contacts.no_actions"), 16, Ui.COL_RED))

	if not popup_message.is_empty():
		box.add_child(Ui.wrap_label(popup_message, 17, Ui.COL_GREEN))

	# Action list. Each action costs 1 activity action. Only actions that fit
	# what this character is (parent, partner, child, friend) are shown.
	var actions: Array = game.contact_actions_for(contact)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, minf(420.0, float(maxi(1, actions.size())) * 84.0))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	# Unlocked actions first, then the ones that need more reputation.
	var ordered: Array = []
	for act in actions:
		if game.contact_action_unlocked(act, contact):
			ordered.append(act)
	for act in actions:
		if not game.contact_action_unlocked(act, contact):
			ordered.append(act)
	for act in ordered:
		var unlocked: bool = game.contact_action_unlocked(act, contact)
		var row := Ui.panel()
		var rh := HBoxContainer.new()
		rh.add_theme_constant_override("separation", 12)
		row.add_child(rh)
		var rv := VBoxContainer.new()
		rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rv.add_theme_constant_override("separation", 2)
		rh.add_child(rv)
		if not unlocked:
			rv.add_child(Ui.label(String(act.name), 20, Color("7d7462")))
			rv.add_child(Ui.wrap_label(String(act.description), 15, Ui.COL_MUTED))
			rv.add_child(Ui.label(UiText.t("contacts.rep_locked") % [game.contact_action_lock_rep(act), game.contact_rep(contact)], 15, Ui.COL_RED))
			var lb := Ui.button(UiText.t("contacts.rep_locked_btn"))
			lb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			lb.disabled = true
			rh.add_child(lb)
			list.add_child(row)
			continue
		rv.add_child(Ui.label(String(act.name), 20, Ui.COL_BRASS))
		rv.add_child(Ui.wrap_label(String(act.description), 15, Ui.COL_MUTED))
		var cost: int = int(act.get("cost_cogs", 0))
		var meta: String = ""
		if cost > 0:
			meta = UiText.t("activities.cost") % cost + "   ·   "
		meta += _effects_summary(act.get("effects", {}))
		var gain: int = int(act.get("rep_gain", 0))
		if gain > 0:
			meta += "   ·   Reputation +%d" % gain
		elif gain < 0:
			meta += "   ·   Reputation %d" % gain
		rv.add_child(Ui.label(meta, 15, Ui.COL_TEXT))
		var b := Ui.button(UiText.t("activities.do"))
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.disabled = left <= 0 or int(ch.money_cogs) < cost
		var aid: String = String(act.id)
		b.pressed.connect(func(): _on_contact_action(aid))
		rh.add_child(b)
		list.add_child(row)

	box.add_child(Ui.spacer(false, 4))
	var close_b := Ui.button(UiText.t("contacts.close"))
	close_b.pressed.connect(_close_contact_popup)
	box.add_child(close_b)


func _on_contact_action(action_id: String) -> void:
	var res: Dictionary = game.do_contact_action(popup_contact, action_id)
	if bool(res.get("ok", false)):
		popup_message = "%s — %s: %s" % [String(res.get("action", "")), String(res.get("contact", "")), String(res.get("message", ""))]
		main.autosave()
	else:
		popup_message = String(res.get("message", ""))
	_build_contact_popup()


# ------------------------------------------------------------------- menu --

func _open_menu() -> void:
	menu_message = ""
	overlay = Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	_build_overlay()


func _build_overlay() -> void:
	if overlay == null:
		return
	for c in overlay.get_children():
		overlay.remove_child(c)
		c.queue_free()
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(cc)
	var panel := Ui.panel()
	cc.add_child(panel)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(500, 0)
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	box.add_child(Ui.label(UiText.t("menu_overlay.title"), 30, Ui.COL_BRASS, true))
	if not menu_message.is_empty():
		box.add_child(Ui.label(menu_message, 16, Ui.COL_GREEN))
	box.add_child(Ui.label(UiText.t("menu_overlay.save_heading"), 16, Ui.COL_MUTED))
	for slot in [1, 2, 3]:
		var s_slot: int = int(slot)
		var b := Ui.button(UiText.t("menu_overlay.save_to") % s_slot)
		b.pressed.connect(func(): _on_menu_save(s_slot))
		box.add_child(b)
	box.add_child(Ui.label(UiText.t("menu_overlay.load_heading"), 16, Ui.COL_MUTED))
	for slot in [1, 2, 3]:
		var s_slot: int = int(slot)
		var s := SaveSystem.summary(SaveSystem.slot_path(s_slot))
		var exists := bool(s.get("exists", false))
		var text: String = UiText.t("menu_overlay.load_from") % s_slot
		if exists:
			text += "  —  " + Ui.slot_detail(s)
		var sb := Ui.button(text)
		sb.disabled = not exists
		sb.pressed.connect(func(): _on_menu_load(s_slot))
		box.add_child(sb)
	box.add_child(Ui.spacer(false, 6))
	var bm := Ui.button(UiText.t("menu_overlay.to_menu"))
	bm.pressed.connect(func(): main.show_main_menu())
	box.add_child(bm)
	var bc := Ui.button(UiText.t("menu_overlay.close"))
	bc.pressed.connect(func():
		if overlay != null:
			overlay.queue_free()
			overlay = null
	)
	box.add_child(bc)


func _on_menu_save(slot: int) -> void:
	if main.save_to_slot(slot):
		menu_message = UiText.t("menu_overlay.saved") % slot
	else:
		menu_message = UiText.t("menu_overlay.save_failed")
	_build_overlay()


func _on_menu_load(slot: int) -> void:
	if not main.load_from_slot(slot):
		menu_message = UiText.t("menu_overlay.load_failed")
		_build_overlay()
