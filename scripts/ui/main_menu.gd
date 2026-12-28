class_name MainMenu
extends Control

var main


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Ui.COL_BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(600, 0)
	box.add_theme_constant_override("separation", 12)
	cc.add_child(box)

	var title := Ui.label(UiText.t("menu.title"), 88, Ui.COL_BRASS, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var sub := Ui.label(UiText.t("menu.subtitle"), 26, Ui.COL_MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)
	box.add_child(Ui.spacer(false, 22))

	var b_new := Ui.button(UiText.t("menu.new_life"), true)
	b_new.custom_minimum_size = Vector2(0, 56)
	b_new.pressed.connect(func(): main.show_creation())
	box.add_child(b_new)

	var auto_sum := SaveSystem.summary(SaveSystem.autosave_path())
	if bool(auto_sum.get("exists", false)):
		var b_cont := Ui.button(UiText.t("menu.continue") + "  —  " + Ui.slot_detail(auto_sum))
		b_cont.pressed.connect(func(): main.continue_autosave())
		box.add_child(b_cont)

	box.add_child(Ui.spacer(false, 10))
	box.add_child(Ui.label(UiText.t("menu.load_heading"), 16, Ui.COL_MUTED))
	for slot in [1, 2, 3]:
		var s := SaveSystem.summary(SaveSystem.slot_path(slot))
		var label_text: String = UiText.t("menu.load_slot") % slot + "  —  "
		var exists := bool(s.get("exists", false))
		if exists:
			label_text += Ui.slot_detail(s)
		else:
			label_text += UiText.t("menu.slot_empty")
		var b := Ui.button(label_text)
		b.disabled = not exists
		b.pressed.connect(func(): main.load_from_slot(slot))
		box.add_child(b)

	box.add_child(Ui.spacer(false, 10))
	var b_quit := Ui.button(UiText.t("menu.quit"))
	b_quit.pressed.connect(func(): get_tree().quit())
	box.add_child(b_quit)
	box.add_child(Ui.spacer(false, 14))
	var foot := Ui.label(UiText.t("menu.footer"), 14, Color("6f6655"))
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(foot)
