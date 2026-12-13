extends RefCounted
## The Mini Warriors logo: the round emblem (from the app icon art) and the title in
## custom block letters drawn in code (3D extrusion, outline, gradient, gloss).
## Every function takes a CanvasItem and draws with its draw_* calls.

const INK := Color(0.09, 0.06, 0.08)          # outline color
const FILL_TOP := Color(1.0, 0.86, 0.32)      # title gradient
const FILL_MID := Color(1.0, 0.6, 0.12)
const FILL_BOT := Color(0.86, 0.3, 0.06)
const EXTRUDE := Color(0.42, 0.12, 0.05)

# ---------------------------------------------------------------------------
# Block letters on a 12-unit-tall grid. Each letter is [width, [pieces]]; a piece is a
# flat [x, y, x, y, ...] polygon. Pieces overlap freely: outlines are drawn under all fills.
const H := 12.0
const LETTERS := {
	"I": [2.8, [[0, 0, 2.8, 0, 2.8, 12, 0, 12]]],
	"M": [11.0, [[0, 0, 2.8, 0, 2.8, 12, 0, 12], [8.2, 0, 11, 0, 11, 12, 8.2, 12],
		[0, 0, 3.0, 0, 6.9, 7.8, 4.1, 7.8], [8.0, 0, 11, 0, 6.9, 7.8, 4.1, 7.8]]],
	"N": [9.0, [[0, 0, 2.8, 0, 2.8, 12, 0, 12], [6.2, 0, 9, 0, 9, 12, 6.2, 12],
		[0, 0, 3.0, 0, 9, 12, 6.0, 12]]],
	"W": [11.0, [[0, 0, 2.8, 0, 2.8, 12, 0, 12], [8.2, 0, 11, 0, 11, 12, 8.2, 12],
		[0, 12, 3.0, 12, 6.9, 4.2, 4.1, 4.2], [8.0, 12, 11, 12, 6.9, 4.2, 4.1, 4.2]]],
	"A": [10.0, [[0, 12, 3.3, 0, 6.1, 0, 2.9, 12], [7.1, 12, 3.9, 0, 6.7, 0, 10, 12],
		[1.5, 7.2, 8.5, 7.2, 8.5, 9.6, 1.5, 9.6]]],
	"R": [9.2, [[0, 0, 2.8, 0, 2.8, 12, 0, 12], [0, 0, 6.6, 0, 6.6, 2.8, 0, 2.8],
		[6.2, 0, 7.4, 0, 9, 1.6, 9, 5.6, 7.4, 7.2, 6.2, 7.2], [0, 4.6, 7, 4.6, 7, 7.2, 0, 7.2],
		[3.6, 7.2, 6.6, 7.2, 9.2, 12, 6.2, 12]]],
	"O": [9.4, [[1.8, 0, 7.6, 0, 9.4, 1.8, 9.4, 2.8, 0, 2.8, 0, 1.8],
		[0, 9.2, 9.4, 9.2, 9.4, 10.2, 7.6, 12, 1.8, 12, 0, 10.2],
		[0, 2.6, 2.8, 2.6, 2.8, 9.4, 0, 9.4], [6.6, 2.6, 9.4, 2.6, 9.4, 9.4, 6.6, 9.4]]],
	"S": [8.8, [[1.6, 0, 8.8, 0, 8.8, 2.8, 0, 2.8, 0, 1.6], [0, 1, 2.8, 1, 2.8, 6.6, 0, 6.6],
		[0, 4.6, 8.8, 4.6, 8.8, 7.4, 0, 7.4], [6.0, 5.4, 8.8, 5.4, 8.8, 11, 6.0, 11],
		[0, 9.2, 8.8, 9.2, 8.8, 10.4, 7.2, 12, 0, 12]]],
}
const GAP := 1.0
const SPACE := 4.0
const SLANT := 0.16   # forward lean

## Width of a word in letter units (multiply by the unit size for pixels).
static func text_width(text: String) -> float:
	var w := 0.0
	for i in text.length():
		var ch := text[i]
		if ch == " ":
			w += SPACE
		elif LETTERS.has(ch):
			w += LETTERS[ch][0] + (GAP if i < text.length() - 1 else 0.0)
	return w + H * SLANT

## The letter pieces as pixel polygons. pos is the top-left corner, u the pixels per unit.
static func text_polys(text: String, pos: Vector2, u: float) -> Array:
	var out := []
	var x := 0.0
	for i in text.length():
		var ch := text[i]
		if ch == " ":
			x += SPACE
			continue
		if not LETTERS.has(ch):
			continue
		var def: Array = LETTERS[ch]
		for piece in def[1]:
			var pts := PackedVector2Array()
			for k in range(0, piece.size(), 2):
				var px: float = x + piece[k] + (H - piece[k + 1]) * SLANT
				pts.append(pos + Vector2(px, piece[k + 1]) * u)
			out.append(pts)
		x += def[0] + GAP
	return out

static func _grow(pts: PackedVector2Array, d: float) -> Array:
	return Geometry2D.offset_polygon(pts, d, Geometry2D.JOIN_MITER)

## Polygon filled with a vertical two-color gradient between y0 and y1.
static func grad_poly(ci: CanvasItem, pts: PackedVector2Array, y0: float, c0: Color, y1: float, c1: Color) -> void:
	if pts.size() < 3:
		return
	var cols := PackedColorArray()
	for p in pts:
		cols.append(c0.lerp(c1, clampf((p.y - y0) / maxf(1.0, y1 - y0), 0.0, 1.0)))
	ci.draw_polygon(pts, cols)

## Draws a word in the logo style: drop shadow, 3D extrusion, outline, gradient fill, gloss.
## style keys (all optional): top, mid, bot, extrude, ink, depth, outline.
static func draw_text(ci: CanvasItem, text: String, pos: Vector2, u: float, style: Dictionary = {}) -> void:
	var top: Color = style.get("top", FILL_TOP)
	var mid: Color = style.get("mid", FILL_MID)
	var bot: Color = style.get("bot", FILL_BOT)
	var ext: Color = style.get("extrude", EXTRUDE)
	var ink: Color = style.get("ink", INK)
	var depth: float = style.get("depth", 0.9) * u
	var ow: float = style.get("outline", 0.42) * u
	var polys := text_polys(text, pos, u)
	var grown := []
	for p in polys:
		for g in _grow(p, ow):
			grown.append(g)
	# Drop shadow
	var sh := Vector2(depth * 0.9, depth * 1.6)
	for g in grown:
		ci.draw_colored_polygon(_shift(g, sh), Color(0, 0, 0, 0.35))
	# Extrusion, back to front
	var steps := maxi(2, int(depth / 1.5))
	for s in range(steps, 0, -1):
		var off := Vector2(depth * 0.45, depth) * (float(s) / steps)
		for g in grown:
			ci.draw_colored_polygon(_shift(g, off), ext.darkened(0.25 * float(s) / steps))
	for g in grown:
		ci.draw_colored_polygon(g, ink)
	# Fill: top half gold -> orange, bottom half orange -> deep orange
	var y0 := pos.y
	var ym := pos.y + H * u * 0.5
	var y1 := pos.y + H * u
	var upper := PackedVector2Array([Vector2(-1e5, y0 - 10), Vector2(1e5, y0 - 10), Vector2(1e5, ym), Vector2(-1e5, ym)])
	var lower := PackedVector2Array([Vector2(-1e5, ym), Vector2(1e5, ym), Vector2(1e5, y1 + 10), Vector2(-1e5, y1 + 10)])
	for p in polys:
		for part in Geometry2D.intersect_polygons(p, upper):
			grad_poly(ci, part, y0, top, ym, mid)
		for part in Geometry2D.intersect_polygons(p, lower):
			grad_poly(ci, part, ym, mid, y1, bot)
	# Gloss band near the top
	var gloss := PackedVector2Array([Vector2(-1e5, y0), Vector2(1e5, y0), Vector2(1e5, y0 + H * u * 0.2), Vector2(-1e5, y0 + H * u * 0.2)])
	for p in polys:
		for part in Geometry2D.intersect_polygons(p, gloss):
			ci.draw_colored_polygon(part, Color(1, 1, 1, 0.28))

static func _shift(pts: PackedVector2Array, off: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(p + off)
	return out

# ---------------------------------------------------------------------------
# Lockup: the round emblem (assets/logo/emblem.png, made by art/make_icons.gd from the
# icon art) on the left, "MINI" on a red tag above a big "WARRIORS".

const EMBLEM := preload("res://assets/logo/emblem.png")

## Size of the lockup at scale s.
static func lockup_size(s: float) -> Vector2:
	return Vector2(200.0 + 20.0 + text_width("WARRIORS") * 7.0 + 8.0, 200.0) * s

## pos = top-left corner. t (seconds) drives a small bob and a shine on the emblem.
static func draw_lockup(ci: CanvasItem, pos: Vector2, s: float, t: float = 0.0) -> void:
	var c := pos + Vector2(100, 100 + sin(t * 2.0) * 2.5) * s
	var r := 100.0 * s
	ci.draw_circle(c + Vector2(4, 8) * s, r, Color(0, 0, 0, 0.3))
	ci.draw_texture_rect(EMBLEM, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false)
	_shine(ci, c, r * 0.94, t)
	var tx := pos.x + 220.0 * s
	var u := 7.0 * s
	# "MINI" tag
	var mu := 3.6 * s
	var mw := text_width("MINI") * mu
	var tag := Rect2(tx + 6 * s, pos.y + 22 * s, mw + 36 * s, H * mu + 18 * s)
	var tag_pts := PackedVector2Array([tag.position + Vector2(10 * s, 0), Vector2(tag.end.x, tag.position.y),
		tag.end - Vector2(10 * s, 0), Vector2(tag.position.x, tag.end.y)])
	for g in _grow(tag_pts, 3.0 * s):
		ci.draw_colored_polygon(_shift(g, Vector2(3, 5) * s), Color(0, 0, 0, 0.35))
		ci.draw_colored_polygon(g, INK)
	grad_poly(ci, tag_pts, tag.position.y, Color(0.92, 0.22, 0.18), tag.end.y, Color(0.62, 0.08, 0.1))
	draw_text(ci, "MINI", tag.position + Vector2(18 * s, 9 * s), mu,
		{"top": Color(1, 1, 1), "mid": Color(1, 0.95, 0.88), "bot": Color(0.95, 0.85, 0.75),
		"extrude": Color(0.35, 0.05, 0.05), "depth": 0.5, "outline": 0.5})
	for i in 3:
		_star(ci, Vector2(tag.end.x + (22 + i * 24) * s, tag.get_center().y), 8.0 * s, 2.5 * s)
	draw_text(ci, "WARRIORS", Vector2(tx, pos.y + 84.0 * s), u)

## A soft light band that sweeps across the emblem every few seconds.
static func _shine(ci: CanvasItem, c: Vector2, r: float, t: float) -> void:
	var k := fmod(t * 0.45, 2.2) - 0.6
	if k > 1.0:
		return
	var x := lerpf(-1.4, 1.4, k) * r
	var band := PackedVector2Array([c + Vector2(x - r * 0.25, -r * 1.2), c + Vector2(x, -r * 1.2),
		c + Vector2(x - r * 0.45, r * 1.2), c + Vector2(x - r * 0.7, r * 1.2)])
	var disc := PackedVector2Array()
	for i in 40:
		disc.append(c + Vector2.from_angle(i * TAU / 40.0) * r)
	for part in Geometry2D.intersect_polygons(band, disc):
		ci.draw_colored_polygon(part, Color(1, 1, 1, 0.16))

static func _star(ci: CanvasItem, c: Vector2, r: float, ow: float) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI * 0.5 + i * PI / 5.0
		pts.append(c + Vector2.from_angle(a) * (r if i % 2 == 0 else r * 0.45))
	for g in _grow(pts, ow):
		ci.draw_colored_polygon(g, INK)
	ci.draw_colored_polygon(pts, FILL_TOP)
