class_name EndingScreen
extends Control

var main
var game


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
	var panel := Ui.panel()
	panel.custom_minimum_size = Vector2(920, 0)
	cc.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)

	var ch: Dictionary = game.get_char()
	var ending: Dictionary = game.ending()

	var overline := Ui.label(UiText.t("ending.overline"), 40, Ui.COL_BRASS, true)
	overline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(overline)
	var title := Ui.label(String(ending.get("title", "")), 28, Ui.COL_TEXT, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	box.add_child(Ui.spacer(false, 6))
	box.add_child(Ui.wrap_label(game.ending_text(), 20, Ui.COL_TEXT))
	box.add_child(Ui.spacer(false, 10))

	var cause_key := "cause." + String(ch.death.get("cause", "any"))
	var summary_lines := [
		UiText.t("ending.summary") % [String(ch.name), int(ch.age)],
		UiText.t("ending.last_work") % game.occupation_name(),
		UiText.t("ending.cause") % UiText.t(cause_key),
		UiText.t("ending.decisions") % ch.decisions.size(),
	]
	for line in summary_lines:
		box.add_child(Ui.label(line, 18, Ui.COL_MUTED))

	box.add_child(Ui.spacer(false, 8))
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(buttons)
	var b_new := Ui.button(UiText.t("ending.new_life"), true)
	b_new.custom_minimum_size = Vector2(220, 50)
	b_new.pressed.connect(func(): main.show_creation())
	buttons.add_child(b_new)
	var b_menu := Ui.button(UiText.t("ending.main_menu"))
	b_menu.custom_minimum_size = Vector2(220, 50)
	b_menu.pressed.connect(func(): main.show_main_menu())
	buttons.add_child(b_menu)
