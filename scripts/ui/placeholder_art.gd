class_name PlaceholderArt
extends Control

# Picture area for the event card.
# If res://assets/images/events/<kind>.jpg (or .png) exists, it is shown.
# Otherwise a simple drawn scene acts as a placeholder illustration.

const PALETTES := {
	"street": [Color("39322a"), Color("8a6a3f"), Color("221b13")],
	"workshop": [Color("2a241d"), Color("6f4c2a"), Color("1c1711")],
	"home": [Color("30271c"), Color("7c5a34"), Color("21190f")],
	"news": [Color("3e3b36"), Color("7a6f5c"), Color("1f1b16")],
}

var kind: String = "street"
var built_in: Texture2D = null


func _init(image_id: String = "street") -> void:
	kind = image_id
	custom_minimum_size = Vector2(0, 250)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clip_contents = true
	for ext in ["jpg", "png", "webp"]:
		var p: String = "res://assets/images/events/%s.%s" % [kind, ext]
		if ResourceLoader.exists(p):
			var tex = load(p)
			if tex is Texture2D:
				built_in = tex
				break


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w <= 1.0 or h <= 1.0:
		return
	if built_in != null:
		var tw: float = float(built_in.get_width())
		var th: float = float(built_in.get_height())
		var sc: float = maxf(w / tw, h / th)
		var dw: float = tw * sc
		var dh: float = th * sc
		draw_texture_rect(built_in, Rect2((w - dw) / 2.0, (h - dh) / 2.0, dw, dh), false)
		return

	var pal: Array = PALETTES.get(kind, PALETTES["street"])
	var top: Color = pal[0]
	var mid: Color = pal[1]
	var ground: Color = pal[2]
	var bands: int = 20
	for i in bands:
		var t: float = float(i) / float(bands - 1)
		var c: Color
		if t < 0.62:
			c = top.lerp(mid, t / 0.62)
		else:
			c = mid.lerp(ground, (t - 0.62) / 0.38)
		draw_rect(Rect2(0.0, t * h, w, h / float(bands) + 2.0), c)

	var horizon: float = h * 0.64
	var dark := Color("1b1611")
	var warm := Color("e8b45a")

	match kind:
		"street":
			# Roof line with pipes, windows, and a hanging lantern
			var roofs := [[0.02, 0.16, 0.18], [0.17, 0.12, 0.28], [0.30, 0.20, 0.14], [0.49, 0.10, 0.30], [0.58, 0.16, 0.20], [0.73, 0.12, 0.26], [0.84, 0.16, 0.16]]
			for r in roofs:
				var rx: float = float(r[0]) * w
				var rw: float = float(r[1]) * w
				var rh: float = float(r[2]) * h
				draw_rect(Rect2(rx, horizon - rh, rw, rh), dark)
				draw_rect(Rect2(rx + rw * 0.25, horizon - rh * 0.62, 10, 14), warm.darkened(0.25))
				draw_rect(Rect2(rx + rw * 0.62, horizon - rh * 0.42, 10, 14), warm.darkened(0.4))
			draw_rect(Rect2(0, horizon, w, h - horizon), dark.lightened(0.05))
			for i in 5:
				draw_line(Vector2(w * (0.15 + i * 0.18), horizon), Vector2(w * (0.19 + i * 0.18), h), Color("2c241a"), 3.0)
		"workshop":
			# Bench, furnace glow, pipes
			draw_rect(Rect2(0, h * 0.12, w, 14), dark)
			draw_rect(Rect2(w * 0.08, h * 0.12, 16, h * 0.5), dark)
			draw_rect(Rect2(w * 0.78, h * 0.12, 16, h * 0.5), dark)
			draw_circle(Vector2(w * 0.38, h * 0.62), h * 0.22, Color("c46a2a").lerp(mid, 0.35))
			draw_circle(Vector2(w * 0.38, h * 0.62), h * 0.13, Color("e8a549"))
			draw_rect(Rect2(w * 0.52, h * 0.62, w * 0.42, h * 0.1), dark)
			draw_rect(Rect2(w * 0.55, h * 0.72, 18, h * 0.28), dark)
			draw_rect(Rect2(w * 0.86, h * 0.72, 18, h * 0.28), dark)
			draw_circle(Vector2(w * 0.62, h * 0.58), 16.0, Color("c9a24a"))
			draw_circle(Vector2(w * 0.68, h * 0.60), 11.0, Color("a8833a"))
		"home":
			# Window, lamp, bed
			draw_rect(Rect2(w * 0.68, h * 0.16, w * 0.18, h * 0.34), Color("8d8168"))
			draw_rect(Rect2(w * 0.68 + w * 0.09 - 4, h * 0.16, 8, h * 0.34), dark)
			draw_rect(Rect2(w * 0.68, h * 0.16 + h * 0.17 - 4, w * 0.18, 8), dark)
			draw_circle(Vector2(w * 0.28, h * 0.46), h * 0.2, Color("d8a24a").lerp(mid, 0.45))
			draw_circle(Vector2(w * 0.28, h * 0.46), h * 0.08, Color("f0c064"))
			draw_rect(Rect2(w * 0.20, h * 0.62, w * 0.30, h * 0.06), dark)
			draw_rect(Rect2(w * 0.23, h * 0.68, 14, h * 0.32), dark)
			draw_rect(Rect2(w * 0.46, h * 0.68, 14, h * 0.32), dark)
			draw_rect(Rect2(w * 0.56, h * 0.74, w * 0.42, h * 0.26), dark)
			draw_rect(Rect2(w * 0.56, h * 0.68, w * 0.10, h * 0.12), Color("3d3326"))
		"news":
			# Skyline and a smoke plume
			var roofs2 := [[0.0, 0.18, 0.14], [0.15, 0.14, 0.22], [0.27, 0.22, 0.12], [0.47, 0.16, 0.26], [0.62, 0.18, 0.16], [0.78, 0.22, 0.20]]
			for r in roofs2:
				var rx2: float = float(r[0]) * w
				var rw2: float = float(r[1]) * w
				var rh2: float = float(r[2]) * h
				draw_rect(Rect2(rx2, horizon - rh2, rw2, rh2 + 4), dark)
			draw_rect(Rect2(0, horizon, w, h - horizon), dark.lightened(0.04))
			for i in 7:
				draw_circle(Vector2(w * 0.54 + i * 22.0, horizon - h * 0.28 - i * h * 0.075), 34.0 - i * 2.5, Color(0.13, 0.12, 0.11, 0.35 + i * 0.05))
			draw_rect(Rect2(w * 0.47, horizon - h * 0.28, 0.06 * w, 8), dark)

	# Caption strip
	draw_rect(Rect2(0, h - 34, w, 34), Color(0.05, 0.04, 0.03, 0.55))
	draw_string(ThemeDB.fallback_font, Vector2(14, h - 11), UiText.t("art." + kind), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("c9bd9f"))
