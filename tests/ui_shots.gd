extends SceneTree

# UI smoke run: opens the app, visits every screen, and saves screenshots.
# Run (with a display): Godot --path . -s tests/ui_shots.gd

var out_dir := ""


func _initialize() -> void:
	out_dir = OS.get_environment("TEMP").replace("\\", "/") + "/steamgate_shots"
	DirAccess.make_dir_recursive_absolute(out_dir)
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main = scene.instantiate()
	get_root().add_child(main)
	await _settle(4)
	await _shot("01_menu")

	main.show_creation()
	await _settle(3)
	await _shot("02_creation")

	main.game.new_game({
		"name": "Rowan Vell", "gender": "female", "skin": "fair",
		"hair_style": "braided", "hair_color": "brown", "accessory": "glasses", "age": 12,
	}, 1234)
	main.autosave()
	main.show_life()
	await _settle(3)
	await _shot("03_life_yourlife")

	for t in ["work", "contacts", "activities", "market", "map", "world", "groups"]:
		main.current_screen._on_tab(t)
		await _settle(2)
		await _shot("04_tab_" + t)

	# Contact popup: press a character, then do one action.
	main.current_screen._on_tab("contacts")
	await _settle(2)
	main.current_screen._open_contact_popup(0)
	await _settle(2)
	await _shot("04b_contact_popup")
	# Scroll to the bottom to see the reputation-locked actions.
	var sc: ScrollContainer = _find_scroll(main.current_screen.overlay)
	if sc != null:
		sc.scroll_vertical = 9999
		await _settle(2)
		await _shot("04b2_contact_popup_locked")
		main.current_screen.popup_contact = 0
		main.current_screen._build_contact_popup()
		await _settle(2)
	main.current_screen._on_contact_action("cuddle")
	await _settle(2)
	await _shot("04c_contact_after_action")
	main.current_screen._close_contact_popup()
	await _settle(2)

	# A family of your own: partner, child, friend in Contacts.
	main.game.get_char().age = 25
	main.game._apply_effects({"add_contact": ["partner", "child", "friend"]}, [])
	main.current_screen._on_tab("contacts")
	await _settle(2)
	await _shot("04d_contacts_family")
	var partner_idx := -1
	for i in main.game.get_char().contacts.size():
		if String(main.game.get_char().contacts[i].get("word", "")) == "partner":
			partner_idx = i
	if partner_idx >= 0:
		main.current_screen._open_contact_popup(partner_idx)
		await _settle(2)
		await _shot("04d2_partner_popup")
		main.current_screen._close_contact_popup()
		await _settle(2)

	# Groups: join two groups, do a duty, and look at rank and standing.
	main.game.join_group("lane_rats")
	main.game.join_group("guild")
	main.game.get_char().activity_actions_left = 2
	main.game.do_group_duty("guild", "guild_errand")
	main.current_screen._on_tab("groups")
	await _settle(2)
	await _shot("04e_groups_joined")

	main.current_screen._on_tab("life")
	await _settle(2)
	main.current_screen._on_advance()
	await _settle(3)
	await _shot("05_event_card")
	var vis: Array = main.game.visible_choices()
	if not vis.is_empty():
		var ev_choices: Array = main.game.current_event().get("choices", [])
		var pick: int = int(vis[0])
		main.current_screen._on_choice(pick)
		await _settle(3)
		if ev_choices[pick].has("stat"):
			await _shot("05b_check_minigame")
			main.current_screen._on_check_stop()
			await _settle(3)
		await _shot("06_outcome")
	main.current_screen._on_continue()
	await _settle(2)

	main.current_screen._open_menu()
	await _settle(2)
	await _shot("07_menu_overlay")

	# A young child's event.
	main.game.new_game({
		"name": "Rowan Vell", "gender": "female", "skin": "fair",
		"hair_style": "braided", "hair_color": "brown", "accessory": "glasses", "age": 1,
	}, 99)
	main.show_life()
	await _settle(3)
	main.current_screen._on_advance()
	await _settle(3)
	await _shot("09_child_event")

	# Finish the child events, then look at Activities at age 1 (all locked).
	while main.game.is_alive() and main.game.has_pending_event():
		var vc: Array = main.game.visible_choices()
		if vc.is_empty():
			main.game.continue_after_outcome()
		else:
			main.game.resolve_choice(vc[0], 50.0)
			main.game.continue_after_outcome()
	if main.game.is_alive():
		main.current_screen.refresh()
		await _settle(2)
		main.current_screen._on_tab("activities")
		await _settle(2)
		await _shot("10_activities_age1_all_locked")

	# Age 6: some activities open, some still locked.
	main.game.new_game({
		"name": "Rowan Vell", "gender": "female", "skin": "fair",
		"hair_style": "braided", "hair_color": "brown", "accessory": "glasses", "age": 6,
	}, 101)
	main.show_life()
	await _settle(3)
	main.current_screen._on_tab("activities")
	await _settle(2)
	await _shot("11_activities_age6_mixed")

	# Skill check card: a stat choice shows the numbers it needs.
	main.game.new_game({
		"name": "Rowan Vell", "gender": "female", "skin": "fair",
		"hair_style": "braided", "hair_color": "brown", "accessory": "glasses", "age": 18,
	}, 131)
	main.game.get_char().skills = {"swordsmanship": 1}
	main.game.state.pending_events = [main.db.event_by_id("street_thugs").duplicate(true)]
	main.game._fill_event(main.game.state.pending_events[0])
	main.game.state.event_index = 0
	main.game.state.outcome = {}
	main.show_life()
	await _settle(3)
	await _shot("12_skill_check_card")
	main.current_screen._on_choice(1)
	await _settle(3)
	await _shot("12b_check_minigame")
	main.current_screen.check_pos = 50.0
	main.current_screen._on_check_stop()
	await _settle(3)
	await _shot("13_skill_check_outcome")
	main.current_screen._on_continue()
	await _settle(2)

	main.game._apply_effects({"essence": -999}, [])
	main.show_ending()
	await _settle(3)
	await _shot("08_ending")

	print("DONE shots in ", out_dir)
	quit(0)


func _find_scroll(node: Node) -> ScrollContainer:
	for c in node.get_children():
		if c is ScrollContainer:
			return c
		var inner: ScrollContainer = _find_scroll(c)
		if inner != null:
			return inner
	return null


func _settle(frames: int = 2) -> void:
	for i in frames:
		await process_frame


func _shot(shot_name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = get_root().get_texture().get_image()
	var path: String = out_dir + "/" + shot_name + ".png"
	var err: int = img.save_png(path)
	print("shot ", shot_name, " ", img.get_width(), "x", img.get_height(), " err=", err)
