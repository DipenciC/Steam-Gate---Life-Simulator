class_name AvatarPreview
extends Control

# Simple drawn character portrait for the creation screen (no image files needed).

const SKIN_COLORS := {
	"pale": Color("f0d2bc"), "fair": Color("e2b696"), "olive": Color("c49a6c"),
	"brown": Color("9c6b45"), "dark": Color("6a4630"),
}
const HAIR_COLORS := {
	"black": Color("1f1c1a"), "brown": Color("5b3b24"), "blond": Color("c9a35a"),
	"red": Color("9a4a2a"), "grey": Color("9b9891"),
}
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
	custom_minimum_size = Vector2(360, 430)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL


func set_look(skin: String, style: String, color: String, acc: String) -> void:
	skin_id = skin
	hair_style = style
	hair_color = color
	accessory = acc
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var cx: float = w * 0.5
	var skin: Color = SKIN_COLORS.get(skin_id, SKIN_COLORS["fair"])
	var hair: Color = HAIR_COLORS.get(hair_color, HAIR_COLORS["brown"])

	# Frame background
	draw_rect(Rect2(0, 0, w, h), Color("1b1712"))
	draw_rect(Rect2(8, 8, w - 16, h - 16), Color("5a4a2c"), false, 2.0)

	# Shoulders and coat
	draw_rect(Rect2(cx - 118, h - 150, 236, 150), COAT)
	draw_rect(Rect2(cx - 118, h - 150, 236, 16), COAT_DARK)
	draw_line(Vector2(cx, h - 134), Vector2(cx, h), COAT_DARK, 4.0)

	# Neck
	draw_rect(Rect2(cx - 22, h - 204, 44, 64), skin.darkened(0.12))

	var head_y: float = h - 268.0
	var head_r: float = 74.0

	# Long hair falls behind the shoulders
	if hair_style == "long":
		draw_rect(Rect2(cx - 82, head_y + 10, 164, 200), hair.darkened(0.15))

	# Ears and head
	draw_circle(Vector2(cx - 72, head_y + 6), 13.0, skin.darkened(0.08))
	draw_circle(Vector2(cx + 72, head_y + 6), 13.0, skin.darkened(0.08))
	draw_circle(Vector2(cx, head_y), head_r, skin)

	# Hair by style
	match hair_style:
		"short":
			draw_circle(Vector2(cx, head_y - 20), head_r, hair)
			draw_circle(Vector2(cx, head_y + 24), head_r - 8.0, skin)
		"long":
			draw_circle(Vector2(cx, head_y - 14), head_r + 2.0, hair)
			draw_circle(Vector2(cx, head_y + 28), head_r - 8.0, skin)
		"braided":
			draw_circle(Vector2(cx, head_y - 20), head_r, hair)
			draw_circle(Vector2(cx, head_y + 24), head_r - 8.0, skin)
			draw_rect(Rect2(cx + 60, head_y + 8, 28, 158), hair)
			for i in 6:
				draw_line(
					Vector2(cx + 62, head_y + 30 + i * 22),
					Vector2(cx + 86, head_y + 42 + i * 22),
					hair.darkened(0.25), 3.0
				)
		"curly":
			for i in 9:
				var ang: float = PI + float(i) / 8.0 * PI
				draw_circle(Vector2(cx + cos(ang) * 54.0, head_y - 10 + sin(ang) * 52.0), 26.0, hair)
			draw_circle(Vector2(cx, head_y + 24), head_r - 8.0, skin)

	# Eyes and mouth
	draw_circle(Vector2(cx - 26, head_y + 8), 7.0, INK)
	draw_circle(Vector2(cx + 26, head_y + 8), 7.0, INK)
	draw_line(Vector2(cx - 14, head_y + 38), Vector2(cx + 14, head_y + 38), skin.darkened(0.35), 4.0)

	# Accessory
	match accessory:
		"glasses":
			draw_arc(Vector2(cx - 26, head_y + 8), 17.0, 0.0, TAU, 20, BRASS, 4.0)
			draw_arc(Vector2(cx + 26, head_y + 8), 17.0, 0.0, TAU, 20, BRASS, 4.0)
			draw_line(Vector2(cx - 9, head_y + 8), Vector2(cx + 9, head_y + 8), BRASS, 4.0)
		"scarf":
			draw_rect(Rect2(cx - 48, h - 210, 96, 34), SCARF)
			draw_rect(Rect2(cx + 14, h - 190, 26, 92), SCARF.darkened(0.15))
		"goggles":
			draw_circle(Vector2(cx - 30, head_y - 40), 24.0, GLASS)
			draw_circle(Vector2(cx + 30, head_y - 40), 24.0, GLASS)
			draw_arc(Vector2(cx - 30, head_y - 40), 24.0, 0.0, TAU, 20, BRASS, 6.0)
			draw_arc(Vector2(cx + 30, head_y - 40), 24.0, 0.0, TAU, 20, BRASS, 6.0)
			draw_line(Vector2(cx - 6, head_y - 40), Vector2(cx + 6, head_y - 40), BRASS, 6.0)
