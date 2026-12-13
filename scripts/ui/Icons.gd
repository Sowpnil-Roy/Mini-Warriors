extends RefCounted
## Simple line/solid icons drawn in code. draw(ci, name, center, size, color).
## Sizes are in pixels for the whole icon box; strokes scale with it. hole is the color
## used for cutouts in solid icons (pass the background behind the icon).

static func draw(ci: CanvasItem, name: String, c: Vector2, s: float, col: Color, hole: Color = Color(0.08, 0.09, 0.13)) -> void:
	var w := maxf(1.5, s * 0.11)   # stroke width
	var h := s * 0.5
	match name:
		"wifi":
			for i in 3:
				var r := h * (0.35 + i * 0.32)
				ci.draw_arc(c + Vector2(0, h * 0.55), r, -PI * 0.78, -PI * 0.22, 14, col, w, true)
			ci.draw_circle(c + Vector2(0, h * 0.55), w * 0.95, col)
		"signal":
			for i in 4:
				var bh := h * (0.45 + i * 0.42)
				ci.draw_rect(Rect2(c.x - h * 0.9 + i * h * 0.5, c.y + h * 0.85 - bh, h * 0.32, bh), col)
		"target":
			ci.draw_arc(c, h * 0.78, 0, TAU, 28, col, w, true)
			ci.draw_arc(c, h * 0.36, 0, TAU, 20, col, w, true)
			for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				ci.draw_line(c + d * h * 0.55, c + d * h * 1.0, col, w)
			ci.draw_circle(c, w * 0.8, col)
		"gear":
			var pts := PackedVector2Array()
			for i in 32:
				var a := i * TAU / 32.0
				var tooth := 1.0 if (i / 2) % 2 == 0 else 0.76
				pts.append(c + Vector2.from_angle(a) * h * 0.92 * tooth)
			ci.draw_colored_polygon(pts, col)
			ci.draw_circle(c, h * 0.3, hole)
		"power":
			ci.draw_arc(c + Vector2(0, h * 0.08), h * 0.7, -PI / 3.0, PI * 4.0 / 3.0, 24, col, w, true)
			ci.draw_line(c + Vector2(0, -h * 0.9), c + Vector2(0, -h * 0.05), col, w)
		"back":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-h * 0.85, 0), c + Vector2(-h * 0.1, -h * 0.7),
				c + Vector2(-h * 0.1, -h * 0.28), c + Vector2(h * 0.85, -h * 0.28), c + Vector2(h * 0.85, h * 0.28),
				c + Vector2(-h * 0.1, h * 0.28), c + Vector2(-h * 0.1, h * 0.7)]), col)
		"play":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-h * 0.55, -h * 0.75), c + Vector2(h * 0.8, 0), c + Vector2(-h * 0.55, h * 0.75)]), col)
		"bot":
			ci.draw_rect(Rect2(c + Vector2(-h * 0.75, -h * 0.45), Vector2(h * 1.5, h * 1.15)), col)
			ci.draw_line(c + Vector2(0, -h * 0.45), c + Vector2(0, -h * 0.8), col, w)
			ci.draw_circle(c + Vector2(0, -h * 0.85), w * 1.1, col)
			for sx in [-1.0, 1.0]:
				ci.draw_circle(c + Vector2(h * 0.35 * sx, 0), h * 0.18, hole)
				ci.draw_rect(Rect2(c + Vector2(h * 0.78 * sx - (h * 0.18 if sx > 0 else 0.0), -h * 0.15), Vector2(h * 0.18, h * 0.45)), col)
			ci.draw_rect(Rect2(c + Vector2(-h * 0.35, h * 0.35), Vector2(h * 0.7, h * 0.12)), hole)
		"user":
			ci.draw_circle(c + Vector2(0, -h * 0.35), h * 0.38, col)
			ci.draw_colored_polygon(_arc_poly(c + Vector2(0, h * 0.95), h * 0.8, h * 0.85, PI, TAU, 16), col)
		"users":
			for k in [[-0.38, 0.75], [0.38, 1.0]]:
				var o := Vector2(h * k[0], 0)
				var col2: Color = col if k[1] == 1.0 else Color(col.r, col.g, col.b, col.a * 0.6)
				ci.draw_circle(c + o + Vector2(0, -h * 0.35), h * 0.3, col2)
				ci.draw_colored_polygon(_arc_poly(c + o + Vector2(0, h * 0.85), h * 0.55, h * 0.75, PI, TAU, 14), col2)
		"map":
			ci.draw_circle(c + Vector2(0, -h * 0.25), h * 0.55, col)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-h * 0.47, -h * 0.0), c + Vector2(h * 0.47, -h * 0.0), c + Vector2(0, h * 0.9)]), col)
			ci.draw_circle(c + Vector2(0, -h * 0.25), h * 0.22, hole)
		"clock":
			ci.draw_arc(c, h * 0.8, 0, TAU, 28, col, w, true)
			ci.draw_line(c, c + Vector2(0, -h * 0.5), col, w)
			ci.draw_line(c, c + Vector2(h * 0.38, h * 0.12), col, w)
		"skull":
			ci.draw_circle(c + Vector2(0, -h * 0.15), h * 0.7, col)
			ci.draw_rect(Rect2(c + Vector2(-h * 0.4, h * 0.25), Vector2(h * 0.8, h * 0.5)), col)
			for sx in [-1.0, 1.0]:
				ci.draw_circle(c + Vector2(h * 0.28 * sx, -h * 0.1), h * 0.18, hole)
			for i in 3:
				ci.draw_line(c + Vector2(-h * 0.2 + i * h * 0.2, h * 0.45), c + Vector2(-h * 0.2 + i * h * 0.2, h * 0.75), hole, w * 0.6)
		"trophy":
			ci.draw_colored_polygon(_arc_poly(c + Vector2(0, -h * 0.75), h * 0.62, h * 0.95, 0, PI, 14), col)
			for sx in [-1.0, 1.0]:
				ci.draw_arc(c + Vector2(h * 0.62 * sx, -h * 0.4), h * 0.22, 0, TAU, 12, col, w * 0.8, true)
			ci.draw_rect(Rect2(c + Vector2(-h * 0.1, h * 0.15), Vector2(h * 0.2, h * 0.4)), col)
			ci.draw_rect(Rect2(c + Vector2(-h * 0.5, h * 0.55), Vector2(h, h * 0.25)), col)
		"star":
			ci.draw_colored_polygon(star(c, h * 0.95), col)
		"flag":
			ci.draw_line(c + Vector2(-h * 0.6, -h * 0.9), c + Vector2(-h * 0.6, h * 0.9), col, w)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-h * 0.6, -h * 0.85), c + Vector2(h * 0.8, -h * 0.55),
				c + Vector2(-h * 0.6, -h * 0.05)]), col)
		"sound", "mute":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-h * 0.85, -h * 0.3), c + Vector2(-h * 0.45, -h * 0.3),
				c + Vector2(0, -h * 0.75), c + Vector2(0, h * 0.75), c + Vector2(-h * 0.45, h * 0.3), c + Vector2(-h * 0.85, h * 0.3)]), col)
			if name == "sound":
				ci.draw_arc(c + Vector2(h * 0.05, 0), h * 0.4, -0.9, 0.9, 10, col, w, true)
				ci.draw_arc(c + Vector2(h * 0.05, 0), h * 0.75, -0.9, 0.9, 12, col, w, true)
			else:
				ci.draw_line(c + Vector2(h * 0.25, -h * 0.35), c + Vector2(h * 0.85, h * 0.35), col, w)
				ci.draw_line(c + Vector2(h * 0.85, -h * 0.35), c + Vector2(h * 0.25, h * 0.35), col, w)
		"pause":
			ci.draw_rect(Rect2(c + Vector2(-h * 0.6, -h * 0.75), Vector2(h * 0.4, h * 1.5)), col)
			ci.draw_rect(Rect2(c + Vector2(h * 0.2, -h * 0.75), Vector2(h * 0.4, h * 1.5)), col)
		"list":
			for i in 3:
				var y := c.y + (i - 1) * h * 0.6
				ci.draw_circle(Vector2(c.x - h * 0.7, y), w * 0.9, col)
				ci.draw_line(Vector2(c.x - h * 0.35, y), Vector2(c.x + h * 0.85, y), col, w)
		"swap":
			ci.draw_line(c + Vector2(-h * 0.8, -h * 0.3), c + Vector2(h * 0.6, -h * 0.3), col, w)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(h * 0.9, -h * 0.3), c + Vector2(h * 0.4, -h * 0.65), c + Vector2(h * 0.4, h * 0.05)]), col)
			ci.draw_line(c + Vector2(h * 0.8, h * 0.35), c + Vector2(-h * 0.6, h * 0.35), col, w)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-h * 0.9, h * 0.35), c + Vector2(-h * 0.4, 0), c + Vector2(-h * 0.4, h * 0.7)]), col)
		"reload":
			ci.draw_arc(c, h * 0.65, -PI * 0.35, PI * 1.45, 22, col, w, true)
			var tip := c + Vector2.from_angle(-PI * 0.35) * h * 0.65
			ci.draw_colored_polygon(PackedVector2Array([tip + Vector2(-h * 0.3, -h * 0.15), tip + Vector2(h * 0.25, -h * 0.35), tip + Vector2(h * 0.15, h * 0.25)]), col)
		"knife":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-h * 0.25, h * 0.15), c + Vector2(h * 0.85, -h * 0.85),
				c + Vector2(h * 0.35, h * 0.05), c + Vector2(h * 0.05, h * 0.35)]), col)
			ci.draw_line(c + Vector2(-h * 0.45, -h * 0.05), c + Vector2(h * 0.15, h * 0.55), col, w * 1.2)
			ci.draw_line(c + Vector2(-h * 0.1, h * 0.3), c + Vector2(-h * 0.75, h * 0.9), col, w * 2.0)
		"hand":
			ci.draw_rect(Rect2(c + Vector2(-h * 0.55, -h * 0.1), Vector2(h * 1.1, h * 0.9)), col)
			for i in 4:
				ci.draw_rect(Rect2(c + Vector2(-h * 0.55 + i * h * 0.29, -h * 0.75 + absf(i - 1.5) * h * 0.12), Vector2(h * 0.22, h * 0.8)), col)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-h * 0.55, h * 0.1), c + Vector2(-h * 0.95, -h * 0.25), c + Vector2(-h * 0.8, -h * 0.4), c + Vector2(-h * 0.45, -h * 0.1)]), col)
		"grenade":
			ci.draw_circle(c + Vector2(0, h * 0.15), h * 0.62, col)
			ci.draw_rect(Rect2(c + Vector2(-h * 0.25, -h * 0.65), Vector2(h * 0.5, h * 0.3)), col)
			ci.draw_arc(c + Vector2(h * 0.45, -h * 0.55), h * 0.22, 0, TAU, 10, col, w * 0.8, true)
		"check":
			ci.draw_polyline(PackedVector2Array([c + Vector2(-h * 0.7, 0), c + Vector2(-h * 0.2, h * 0.5), c + Vector2(h * 0.75, -h * 0.55)]), col, w * 1.4)
		"plus":
			ci.draw_line(c + Vector2(-h * 0.6, 0), c + Vector2(h * 0.6, 0), col, w * 1.4)
			ci.draw_line(c + Vector2(0, -h * 0.6), c + Vector2(0, h * 0.6), col, w * 1.4)
		"minus":
			ci.draw_line(c + Vector2(-h * 0.6, 0), c + Vector2(h * 0.6, 0), col, w * 1.4)
		"left", "right":
			var d := -1.0 if name == "left" else 1.0
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(h * 0.5 * d, 0), c + Vector2(-h * 0.35 * d, -h * 0.65), c + Vector2(-h * 0.35 * d, h * 0.65)]), col)
		"radar":
			for i in 3:
				ci.draw_arc(c, h * (0.3 + i * 0.3), 0, TAU, 24, Color(col.r, col.g, col.b, col.a * (0.9 - i * 0.25)), w * 0.7, true)
			ci.draw_circle(c, w, col)
		"edit":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-h * 0.75, h * 0.75), c + Vector2(-h * 0.65, h * 0.3), c + Vector2(h * 0.4, -h * 0.75),
				c + Vector2(h * 0.75, -h * 0.4), c + Vector2(-h * 0.3, h * 0.65)]), col)
		"shirt":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-h * 0.35, -h * 0.75), c + Vector2(h * 0.35, -h * 0.75), c + Vector2(h * 0.95, -h * 0.35),
				c + Vector2(h * 0.7, h * 0.05), c + Vector2(h * 0.5, -h * 0.1), c + Vector2(h * 0.5, h * 0.8), c + Vector2(-h * 0.5, h * 0.8),
				c + Vector2(-h * 0.5, -h * 0.1), c + Vector2(-h * 0.7, h * 0.05), c + Vector2(-h * 0.95, -h * 0.35)]), col)
		"joystick":
			ci.draw_arc(c + Vector2(0, h * 0.2), h * 0.75, 0, TAU, 24, col, w, true)
			ci.draw_circle(c + Vector2(h * 0.2, 0), h * 0.35, col)
		"fire":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -h * 0.9), c + Vector2(h * 0.6, 0), c + Vector2(h * 0.45, h * 0.6),
				c + Vector2(0, h * 0.85), c + Vector2(-h * 0.45, h * 0.6), c + Vector2(-h * 0.6, 0), c + Vector2(-h * 0.2, -h * 0.25)]), col)
			ci.draw_circle(c + Vector2(0, h * 0.4), h * 0.25, hole)
		"copy":
			ci.draw_rect(Rect2(c + Vector2(-h * 0.7, -h * 0.4), Vector2(h * 1.0, h * 1.15)), col, false, w)
			ci.draw_rect(Rect2(c + Vector2(-h * 0.3, -h * 0.8), Vector2(h * 1.0, h * 1.15)), col)
		_:
			ci.draw_circle(c, h * 0.5, col)

static func _arc_poly(c: Vector2, rx: float, ry: float, a0: float, a1: float, n: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n + 1:
		var a := lerpf(a0, a1, float(i) / n)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts

static func star(c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 10:
		pts.append(c + Vector2.from_angle(-PI * 0.5 + i * PI / 5.0) * (r if i % 2 == 0 else r * 0.45))
	return pts
