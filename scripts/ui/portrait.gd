class_name Portrait
extends Control

# Small drawn character portrait for contact cards and popups.

const SKIN_COLORS := {
	"pale": Color("f0d2bc"), "fair": Color("e2b696"), "olive": Color("c49a6c"),
	"brown": Color("9c6b45"), "dark": Color("6a4630"),
}
const HAIR_COLORS := {
	"black": Color("1f1c1a"), "brown": Color("5b3b24"), "blond": Color("c9a35a"),
	"red": Color("9a4a2a"), "grey": Color("9b9891"),
}
const BG := Color("1b1712")
const FRAME := Color("5a4a2c")
const COAT := Color("3a3128")
const COAT_DARK := Color("2a231b")
const SCARF := Color("8a3a2a")
const BRASS := Color("c9a24a")
const GLASS := Color("14110d")
const INK := Color("241f18")

var skin_id := "fair"
var hair_style := "short"
var hair_color := "brown"
var accessory := "none"


func _init() -> void:
	custom_minimum_size = Vector2(92, 108)
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_look(look: Dictionary) -> void:
	skin_id = String(look.get("skin", "fair"))
	hair_style = String(look.get("hair_style", "short"))
	hair_color = String(look.get("hair_color", "brown"))
	accessory = String(look.get("accessory", "none"))
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var k: float = w / 92.0
	var cx: float = w * 0.5
	var skin: Color = SKIN_COLORS.get(skin_id, SKIN_COLORS["fair"])
	var hair: Color = HAIR_COLORS.get(hair_color, HAIR_COLORS["brown"])

	draw_rect(Rect2(0, 0, w, h), BG)
	draw_rect(Rect2(3, 3, w - 6, h - 6), FRAME, false, 2.0)

	# Shoulders and coat
	draw_rect(Rect2(cx - 30 * k, h - 26 * k, 60 * k, 26 * k), COAT)
	draw_rect(Rect2(cx - 30 * k, h - 26 * k, 60 * k, 5 * k), COAT_DARK)
	# Neck
	draw_rect(Rect2(cx - 6 * k, h - 34 * k, 12 * k, 9 * k), skin.darkened(0.12))

	# Hair behind the head for long styles
	if hair_style == "long" or hair_style == "braided":
		draw_rect(Rect2(cx - 22 * k, 26 * k, 44 * k, 44 * k), hair.darkened(0.15))

	var hy: float = 42.0 * k
	var r: float = 21.0 * k
	draw_circle(Vector2(cx, hy), r, skin)
	match hair_style:
		"short":
			draw_circle(Vector2(cx, hy - 6 * k), r, hair)
			draw_circle(Vector2(cx, hy + 7 * k), r - 3 * k, skin)
		"long":
			draw_circle(Vector2(cx, hy - 4 * k), r + 1 * k, hair)
			draw_circle(Vector2(cx, hy + 8 * k), r - 3 * k, skin)
		"braided":
			draw_circle(Vector2(cx, hy - 6 * k), r, hair)
			draw_circle(Vector2(cx, hy + 7 * k), r - 3 * k, skin)
			draw_rect(Rect2(cx + 17 * k, hy + 4 * k, 8 * k, 40 * k), hair)
		"curly":
			for i in 7:
				var ang: float = PI + float(i) / 6.0 * PI
				draw_circle(Vector2(cx + cos(ang) * 16 * k, hy - 2 * k + sin(ang) * 15 * k), 8 * k, hair)
			draw_circle(Vector2(cx, hy + 7 * k), r - 3 * k, skin)

	# Eyes and mouth
	draw_circle(Vector2(cx - 7 * k, hy + 2 * k), 2.2 * k, INK)
	draw_circle(Vector2(cx + 7 * k, hy + 2 * k), 2.2 * k, INK)
	draw_line(Vector2(cx - 4 * k, hy + 11 * k), Vector2(cx + 4 * k, hy + 11 * k), skin.darkened(0.35), 2.0 * k)

	# Accessory
	match accessory:
		"glasses":
			draw_arc(Vector2(cx - 7 * k, hy + 2 * k), 5 * k, 0.0, TAU, 16, BRASS, 1.6 * k)
			draw_arc(Vector2(cx + 7 * k, hy + 2 * k), 5 * k, 0.0, TAU, 16, BRASS, 1.6 * k)
		"scarf":
			draw_rect(Rect2(cx - 14 * k, h - 36 * k, 28 * k, 10 * k), SCARF)
		"goggles":
			draw_circle(Vector2(cx - 8 * k, hy - 11 * k), 6 * k, GLASS)
			draw_circle(Vector2(cx + 8 * k, hy - 11 * k), 6 * k, GLASS)
			draw_arc(Vector2(cx - 8 * k, hy - 11 * k), 6 * k, 0.0, TAU, 16, BRASS, 1.6 * k)
			draw_arc(Vector2(cx + 8 * k, hy - 11 * k), 6 * k, 0.0, TAU, 16, BRASS, 1.6 * k)
