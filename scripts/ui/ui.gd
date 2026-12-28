class_name Ui
extends RefCounted

# Shared look and small UI helpers for every screen.
# Colours: dark iron backgrounds, brass accents, parchment text.

const COL_BG := Color("16130f")
const COL_PANEL := Color("241f18")
const COL_PANEL_2 := Color("2f2820")
const COL_PANEL_3 := Color("3b3226")
const COL_BRASS := Color("d4ad55")
const COL_BRASS_DIM := Color("8f7437")
const COL_TEXT := Color("eadfc6")
const COL_MUTED := Color("a99e88")
const COL_RED := Color("c8634a")
const COL_GREEN := Color("93b268")
const COL_BORDER := Color("5a4a2c")
const COL_DARK := Color("201a13")

static var _heading_font: Font = null
static var _body_font: Font = null
static var _theme: Theme = null


static func heading_font() -> Font:
	if _heading_font == null and ResourceLoader.exists("res://assets/fonts/Cinzel.ttf"):
		_heading_font = load("res://assets/fonts/Cinzel.ttf")
	return _heading_font


static func body_font() -> Font:
	if _body_font == null and ResourceLoader.exists("res://assets/fonts/Lora.ttf"):
		_body_font = load("res://assets/fonts/Lora.ttf")
	return _body_font


static func stylebox(bg: Color, border: Color, radius: int = 6, margin_h: int = 14, margin_v: int = 10, border_width: int = 1) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = margin_h
	sb.content_margin_right = margin_h
	sb.content_margin_top = margin_v
	sb.content_margin_bottom = margin_v
	return sb


static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	var bf := body_font()
	if bf != null:
		t.default_font = bf
	t.default_font_size = 18
	t.set_color("font_color", "Label", COL_TEXT)
	t.set_stylebox("normal", "Button", stylebox(COL_PANEL_2, COL_BORDER, 6, 16, 8))
	t.set_stylebox("hover", "Button", stylebox(COL_PANEL_3, COL_BRASS_DIM, 6, 16, 8))
	t.set_stylebox("pressed", "Button", stylebox(Color("4a3d26"), COL_BRASS, 6, 16, 8))
	t.set_stylebox("disabled", "Button", stylebox(COL_DARK, Color("3a332a"), 6, 16, 8))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", COL_TEXT)
	t.set_color("font_hover_color", "Button", Color("fff2cf"))
	t.set_color("font_pressed_color", "Button", COL_BRASS)
	t.set_color("font_focus_color", "Button", COL_TEXT)
	t.set_color("font_disabled_color", "Button", Color("6f6655"))
	t.set_font_size("font_size", "Button", 18)
	var p := stylebox(COL_PANEL, COL_BORDER, 8, 16, 12)
	t.set_stylebox("panel", "PanelContainer", p)
	t.set_stylebox("panel", "Panel", p)
	t.set_stylebox("normal", "LineEdit", stylebox(COL_DARK, COL_BORDER, 6, 10, 8))
	t.set_stylebox("focus", "LineEdit", stylebox(COL_DARK, COL_BRASS, 6, 10, 8))
	t.set_color("font_color", "LineEdit", COL_TEXT)
	t.set_color("font_placeholder_color", "LineEdit", Color("7d7462"))
	t.set_color("caret_color", "LineEdit", COL_BRASS)
	t.set_stylebox("background", "ProgressBar", stylebox(Color("14110d"), COL_BORDER, 4, 0, 0))
	t.set_stylebox("fill", "ProgressBar", stylebox(COL_BRASS, COL_BRASS, 4, 0, 0))
	t.set_stylebox("slider", "HSlider", stylebox(COL_DARK, COL_BORDER, 4, 0, 4))
	t.set_stylebox("grabber_area", "HSlider", stylebox(COL_BRASS_DIM, COL_BRASS_DIM, 4, 0, 4))
	t.set_stylebox("grabber_area_highlight", "HSlider", stylebox(COL_BRASS, COL_BRASS, 4, 0, 4))
	_theme = t
	return t


static func label(text: String, size: int = 18, color: Color = COL_TEXT, heading: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if heading:
		var hf := heading_font()
		if hf != null:
			l.add_theme_font_override("font", hf)
	return l


static func wrap_label(text: String, size: int = 18, color: Color = COL_TEXT) -> Label:
	var l := label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func button(text: String, primary: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	if primary:
		primary_button(b)
	return b


static func primary_button(b: Button) -> void:
	b.add_theme_stylebox_override("normal", stylebox(COL_BRASS, COL_BRASS, 6, 18, 10))
	b.add_theme_stylebox_override("hover", stylebox(Color("e6c169"), Color("e6c169"), 6, 18, 10))
	b.add_theme_stylebox_override("pressed", stylebox(COL_BRASS_DIM, COL_BRASS_DIM, 6, 18, 10))
	b.add_theme_stylebox_override("disabled", stylebox(Color("3b342a"), Color("3b342a"), 6, 18, 10))
	b.add_theme_color_override("font_color", COL_DARK)
	b.add_theme_color_override("font_hover_color", COL_DARK)
	b.add_theme_color_override("font_pressed_color", COL_DARK)
	b.add_theme_color_override("font_focus_color", COL_DARK)
	b.add_theme_color_override("font_disabled_color", Color("7d7462"))


static func selected_button(b: Button) -> void:
	b.add_theme_stylebox_override("normal", stylebox(Color("4a3d26"), COL_BRASS, 6, 16, 8))
	b.add_theme_color_override("font_color", COL_BRASS)


static func panel() -> PanelContainer:
	return PanelContainer.new()


static func spacer(expand: bool = true, height: int = 0) -> Control:
	var c := Control.new()
	if expand:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if height > 0:
		c.custom_minimum_size = Vector2(0, height)
	return c


static func expand_h(c: Control) -> Control:
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c


static func slot_detail(s: Dictionary) -> String:
	var m := int(s.get("month", 1))
	var month_name: String = ContentDB.MONTH_NAMES[clampi(m - 1, 0, 11)]
	return UiText.t("menu.slot_detail") % [String(s.get("name", "?")), int(s.get("age", 0)), month_name, int(s.get("year", 600))]
