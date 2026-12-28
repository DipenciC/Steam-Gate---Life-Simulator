class_name CreationScreen
extends Control

# Character creation. The player picks name, gender, look, and age (0-18).
# The city rolls the rest: species, stat caps, traits, money, family, origin.

const SKIN_COLORS := {
	"pale": Color("f0d2bc"), "fair": Color("e2b696"), "olive": Color("c49a6c"),
	"brown": Color("9c6b45"), "dark": Color("6a4630"),
}
const HAIR_COLORS := {
	"black": Color("1f1c1a"), "brown": Color("5b3b24"), "blond": Color("c9a35a"),
	"red": Color("9a4a2a"), "grey": Color("9b9891"),
}

var main
var gender := "female"
var skin := "fair"
var hair_style := "short"
var hair_color := "brown"
var accessory := "none"
var age := 0
var preview: AvatarPreview
var age_label: Label
var look_caption: Label
var name_edit: LineEdit


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Ui.COL_BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 44)
	margin.add_theme_constant_override("margin_right", 44)
	margin.add_theme_constant_override("margin_top", 30)
	margin.add_theme_constant_override("margin_bottom", 30)
	add_child(margin)
	var root := HBoxContainer.new()
	root.add_theme_constant_override("separation", 28)
	margin.add_child(root)

	# ---------------- left: form ----------------
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 8)
	root.add_child(left)

	left.add_child(Ui.label(UiText.t("create.heading"), 38, Ui.COL_BRASS, true))
	left.add_child(Ui.wrap_label(UiText.t("create.note"), 16, Ui.COL_MUTED))
	left.add_child(Ui.spacer(false, 6))

	left.add_child(Ui.label(UiText.t("create.name"), 16, Ui.COL_MUTED))
	name_edit = LineEdit.new()
	name_edit.placeholder_text = UiText.t("create.name_hint")
	name_edit.max_length = 24
	name_edit.custom_minimum_size = Vector2(0, 44)
	left.add_child(name_edit)

	left.add_child(Ui.label(UiText.t("create.gender"), 16, Ui.COL_MUTED))
	left.add_child(_toggle_row([
		["female", UiText.t("create.gender_female")],
		["male", UiText.t("create.gender_male")],
	], "female", func(v): gender = v))

	left.add_child(Ui.label(UiText.t("create.skin"), 16, Ui.COL_MUTED))
	left.add_child(_swatch_row(ContentDB.SKIN_TONES, SKIN_COLORS, "skin", skin, func(v): skin = v))

	left.add_child(Ui.label(UiText.t("create.hair_color"), 16, Ui.COL_MUTED))
	left.add_child(_swatch_row(ContentDB.HAIR_COLORS, HAIR_COLORS, "hair_color", hair_color, func(v): hair_color = v))

	left.add_child(Ui.label(UiText.t("create.hair_style"), 16, Ui.COL_MUTED))
	left.add_child(_toggle_row([
		["short", ContentDB.LOOK_NAMES["short"]],
		["long", ContentDB.LOOK_NAMES["long"]],
		["braided", ContentDB.LOOK_NAMES["braided"]],
		["curly", ContentDB.LOOK_NAMES["curly"]],
	], "short", func(v): hair_style = v))

	left.add_child(Ui.label(UiText.t("create.accessory"), 16, Ui.COL_MUTED))
	left.add_child(_toggle_row([
		["none", ContentDB.LOOK_NAMES["none"]],
		["glasses", ContentDB.LOOK_NAMES["glasses"]],
		["scarf", ContentDB.LOOK_NAMES["scarf"]],
		["goggles", ContentDB.LOOK_NAMES["goggles"]],
	], "none", func(v): accessory = v))

	var age_row := HBoxContainer.new()
	age_row.add_theme_constant_override("separation", 12)
	left.add_child(age_row)
	age_row.add_child(Ui.label(UiText.t("create.age"), 16, Ui.COL_MUTED))
	var slider := HSlider.new()
	slider.min_value = 0
	slider.max_value = 18
	slider.step = 1
	slider.value = 0
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size = Vector2(0, 28)
	age_row.add_child(slider)
	age_label = Ui.label(UiText.t("create.age_value") % 0, 18, Ui.COL_BRASS)
	age_row.add_child(age_label)
	slider.value_changed.connect(func(v):
		age = int(v)
		age_label.text = UiText.t("create.age_value") % age
	)
	left.add_child(Ui.wrap_label(UiText.t("create.start_info"), 16, Ui.COL_MUTED))
	left.add_child(Ui.spacer(true))

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	left.add_child(buttons)
	var b_back := Ui.button(UiText.t("create.back"))
	b_back.custom_minimum_size = Vector2(150, 52)
	b_back.pressed.connect(func(): main.show_main_menu())
	buttons.add_child(b_back)
	var b_begin := Ui.button(UiText.t("create.begin"), true)
	b_begin.custom_minimum_size = Vector2(0, 52)
	b_begin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_begin.pressed.connect(_on_begin)
	buttons.add_child(b_begin)

	# ---------------- right: preview ----------------
	var right_panel := Ui.panel()
	right_panel.custom_minimum_size = Vector2(440, 0)
	root.add_child(right_panel)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	right_panel.add_child(right)
	right.add_child(Ui.label(UiText.t("create.look_preview"), 16, Ui.COL_MUTED))
	preview = AvatarPreview.new()
	right.add_child(preview)
	look_caption = Ui.label("", 18, Ui.COL_TEXT)
	look_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	right.add_child(look_caption)
	right.add_child(Ui.wrap_label(UiText.t("create.preview_note"), 15, Ui.COL_MUTED))
	_update_preview()


func _on_begin() -> void:
	main.start_new_game({
		"name": name_edit.text,
		"gender": gender,
		"skin": skin,
		"hair_style": hair_style,
		"hair_color": hair_color,
		"accessory": accessory,
		"age": age,
	})


func _toggle_row(items: Array, current: String, on_pick: Callable) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	var group := ButtonGroup.new()
	for it in items:
		var key: String = String(it[0])
		var b := Button.new()
		b.text = String(it[1])
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = (key == current)
		b.custom_minimum_size = Vector2(0, 38)
		b.pressed.connect(func(): on_pick.call(key); _update_preview())
		hb.add_child(b)
	return hb


func _swatch_row(items: Array, colors: Dictionary, field: String, current: String, on_pick: Callable) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	var group := ButtonGroup.new()
	for it in items:
		var key: String = String(it)
		var col: Color = colors.get(key, Color.WHITE)
		var b := Button.new()
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = (key == current)
		b.custom_minimum_size = Vector2(62, 36)
		b.tooltip_text = ContentDB.LOOK_NAMES.get(key, key)
		b.add_theme_stylebox_override("normal", Ui.stylebox(col, Ui.COL_BORDER, 6, 4, 4, 2))
		b.add_theme_stylebox_override("hover", Ui.stylebox(col.lightened(0.1), Ui.COL_BRASS_DIM, 6, 4, 4, 2))
		b.add_theme_stylebox_override("pressed", Ui.stylebox(col, Ui.COL_BRASS, 6, 4, 4, 4))
		b.pressed.connect(func(): on_pick.call(key); _update_preview())
		hb.add_child(b)
	return hb


func _update_preview() -> void:
	if preview == null:
		return
	preview.set_look(skin, hair_style, hair_color, accessory)
	look_caption.text = UiText.t("create.look_summary") % [
		ContentDB.LOOK_NAMES.get(skin, skin),
		ContentDB.LOOK_NAMES.get(hair_color, hair_color),
		ContentDB.LOOK_NAMES.get(hair_style, hair_style),
		ContentDB.LOOK_NAMES.get(accessory, accessory),
	]
