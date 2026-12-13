extends RefCounted
## Scenery props drawn in code: trees, bushes, grass, rocks, lamps, barrels, torches...
## Each function draws at a base point (where the object touches the ground), so props are
## easy to stand on a surface. The rng gives every copy its own shape.

# ---------------------------------------------------------------- shape helpers

## A tapered stick from a (width wa) to b (width wb): trunks, branches, roots.
static func tapered(ci: CanvasItem, a: Vector2, b: Vector2, wa: float, wb: float, col: Color) -> void:
	var d := (b - a).normalized()
	var n := Vector2(-d.y, d.x)
	ci.draw_colored_polygon(PackedVector2Array([a + n * wa * 0.5, b + n * wb * 0.5, b - n * wb * 0.5, a - n * wa * 0.5]), col)
	ci.draw_circle(b, wb * 0.5, col)

## A soft, bumpy circle (leaf clusters, bushes, clouds, smoke).
static func blob(ci: CanvasItem, c: Vector2, r: float, col: Color, rng: RandomNumberGenerator, bumps: float = 9.0, sy: float = 1.0) -> void:
	var pts := PackedVector2Array()
	var n := 26
	var ph := rng.randf() * TAU
	for i in n:
		var a := TAU * i / n
		var rr := r * (1.0 + 0.08 * sin(a * bumps + ph) + 0.05 * sin(a * bumps * 2.3 + ph * 2.0))
		pts.append(c + Vector2(cos(a) * rr, sin(a) * rr * sy))
	ci.draw_colored_polygon(pts, col)

## Quadratic curve points from a to b bending toward ctrl.
static func curve(a: Vector2, ctrl: Vector2, b: Vector2, n: int = 10) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n + 1:
		var t := float(i) / n
		pts.append(a.lerp(ctrl, t).lerp(ctrl.lerp(b, t), t))
	return pts

## Vertical gradient polygon: every point gets a color by its height.
static func grad_poly(ci: CanvasItem, pts: PackedVector2Array, y0: float, c0: Color, y1: float, c1: Color) -> void:
	var cols := PackedColorArray()
	for p in pts:
		cols.append(c0.lerp(c1, clampf((p.y - y0) / maxf(1.0, y1 - y0), 0.0, 1.0)))
	ci.draw_polygon(pts, cols)

## Horizontal band with a vertical color gradient (sky, haze, fog).
static func grad_rect(ci: CanvasItem, r: Rect2, top: Color, bottom: Color) -> void:
	ci.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([top, top, bottom, bottom]))

## A soft round glow (light sources, sun, moon).
static func glow(ci: CanvasItem, c: Vector2, r: float, col: Color, steps: int = 6) -> void:
	for i in steps:
		var k := 1.0 - float(i) / steps
		ci.draw_circle(c, r * k, Color(col.r, col.g, col.b, col.a / steps))

# ---------------------------------------------------------------- trees

## Leafy crown: dark shadow layer, mid layer, sunlit highlights and a few loose leaves.
static func _canopy(ci: CanvasItem, clusters: Array, rng: RandomNumberGenerator, pal: Dictionary, h: float) -> void:
	for c in clusters:
		blob(ci, c[0] + Vector2(c[1] * 0.1, c[1] * 0.14), c[1], pal["leaf_dark"], rng, 9.0, 0.9)
	for c in clusters:
		blob(ci, c[0] + Vector2(-c[1] * 0.08, -c[1] * 0.1), c[1] * 0.8, pal["leaf_mid"], rng, 11.0, 0.88)
	for c in clusters:
		blob(ci, c[0] + Vector2(-c[1] * 0.3, -c[1] * 0.36), c[1] * 0.42, pal["leaf_light"], rng, 7.0, 0.85)
	var spots := 10 + int(h / 40.0)
	for i in spots:
		var c: Array = clusters[rng.randi() % clusters.size()]
		var p: Vector2 = c[0] + Vector2.from_angle(rng.randf() * TAU) * c[1] * rng.randf_range(0.2, 0.95)
		var col: Color = pal["leaf_light"] if p.y < c[0].y else pal["leaf_dark"]
		ci.draw_circle(p, h * rng.randf_range(0.012, 0.022), col)

## A broadleaf tree (oak / banyan style). h = total height.
static func tree_broad(ci: CanvasItem, base: Vector2, h: float, rng: RandomNumberGenerator, pal: Dictionary) -> void:
	var trunk: Color = pal["trunk"]
	var lean := rng.randf_range(-0.06, 0.06) * h
	var top := base + Vector2(lean, -h * 0.6)
	ci.draw_colored_polygon(PackedVector2Array([base + Vector2(-h * 0.1, 0), base + Vector2(-h * 0.035, -h * 0.09),
		base + Vector2(h * 0.035, -h * 0.09), base + Vector2(h * 0.1, 0)]), trunk)
	tapered(ci, base, top, h * 0.1, h * 0.045, trunk)
	tapered(ci, base + Vector2(h * 0.022, 0), top + Vector2(h * 0.01, 0), h * 0.045, h * 0.018, trunk.darkened(0.28))
	for i in 3:
		var y := base.lerp(top, rng.randf_range(0.15, 0.8))
		ci.draw_line(y + Vector2(-h * 0.02, 0), y + Vector2(-h * 0.01, -h * 0.05), trunk.darkened(0.35), maxf(1.0, h * 0.006))
	var crown := base + Vector2(lean, -h * 0.74)
	var cr := h * 0.25
	var clusters := [[crown, cr]]
	var n := rng.randi_range(4, 6)
	for i in n:
		var ang := lerpf(-PI * 0.97, -PI * 0.03, (i + 0.5) / n) + rng.randf_range(-0.15, 0.15)
		var dist := cr * rng.randf_range(0.75, 1.05)
		var c := crown + Vector2(cos(ang) * dist * 1.35, sin(ang) * dist * 0.8 + cr * 0.3)
		clusters.append([c, cr * rng.randf_range(0.55, 0.78)])
		tapered(ci, base.lerp(top, rng.randf_range(0.7, 0.97)), c, h * 0.035, h * 0.012, trunk.darkened(0.12))
	_canopy(ci, clusters, rng, pal, h)

## A conifer with jagged tiers; snow = snow on the branches.
static func tree_pine(ci: CanvasItem, base: Vector2, h: float, rng: RandomNumberGenerator, pal: Dictionary, snow: bool = false) -> void:
	tapered(ci, base, base + Vector2(0, -h * 0.55), h * 0.07, h * 0.025, pal["trunk"])
	var tiers := rng.randi_range(5, 7)
	var foot := h * 0.12
	var w0 := h * 0.27
	for i in tiers:
		var k := float(i) / tiers
		var yb := base.y - foot - (h - foot) * k * 0.86
		var yt := yb - (h - foot) * 0.34
		if i == tiers - 1:
			yt = base.y - h
		var w := w0 * (1.0 - k * 0.78)
		var apex := Vector2(base.x + rng.randf_range(-1.5, 1.5), yt)
		var pts := PackedVector2Array([apex])
		var jag := 6
		for j in jag + 1:
			var x := lerpf(-w, w, float(j) / jag)
			# Points between the tips stay a little below the tier line, inside its edges.
			var drop := (rng.randf_range(0.04, 0.12) if j % 2 == 0 else 0.01) * h
			pts.append(Vector2(base.x - x, yb + drop))
		ci.draw_colored_polygon(pts, pal["leaf_dark"])
		ci.draw_colored_polygon(PackedVector2Array([apex, Vector2(base.x - w, yb + h * 0.03), Vector2(base.x - w * 0.1, yb + h * 0.02)]), pal["leaf_mid"])
		ci.draw_colored_polygon(PackedVector2Array([apex, Vector2(base.x - w * 0.55, yb - (yb - yt) * 0.35), Vector2(base.x - w * 0.15, yb - (yb - yt) * 0.25)]), pal["leaf_light"])
		if snow:
			# Snow cap on the top part of the tier: from the apex down both edges to a
			# drippy lower line. Every point stays inside the tier's triangle so the
			# polygon never crosses itself.
			var th := yb - yt
			var s := PackedVector2Array([apex + Vector2(0, -1)])
			s.append(Vector2(apex.x - w * 0.6, yb - th * 0.4))
			for j in 5:
				var x := lerpf(-0.42, 0.42, float(j) / 4.0) * w
				s.append(Vector2(apex.x + x, yb - th * rng.randf_range(0.3, 0.44)))
			s.append(Vector2(apex.x + w * 0.6, yb - th * 0.4))
			ci.draw_colored_polygon(s, Color(0.95, 0.97, 1.0))

## A mangrove (Sundari) tree: arching stilt roots, slim trunk, wide flat crown.
static func tree_mangrove(ci: CanvasItem, base: Vector2, h: float, rng: RandomNumberGenerator, pal: Dictionary) -> void:
	var trunk: Color = pal["trunk"]
	var tb := base + Vector2(0, -h * 0.2)
	var roots := rng.randi_range(5, 8)
	for i in roots:
		var a := lerpf(-1.0, 1.0, float(i) / (roots - 1)) + rng.randf_range(-0.1, 0.1)
		var foot := base + Vector2(a * h * 0.3, rng.randf_range(0, 6))
		var ctrl := tb + Vector2(a * h * 0.24, -h * 0.02)
		ci.draw_polyline(curve(tb + Vector2(a * h * 0.03, 0), ctrl, foot), trunk.darkened(0.15 if i % 2 else 0.0), maxf(2.0, h * 0.018))
	var top := base + Vector2(rng.randf_range(-0.05, 0.05) * h, -h * 0.68)
	tapered(ci, tb, top, h * 0.065, h * 0.035, trunk)
	tapered(ci, tb + Vector2(h * 0.015, 0), top + Vector2(h * 0.008, 0), h * 0.025, h * 0.012, trunk.darkened(0.3))
	var crown := top + Vector2(0, -h * 0.1)
	var cr := h * 0.2
	var clusters := [[crown, cr]]
	for i in 6:
		var x := lerpf(-1.0, 1.0, i / 5.0)
		var c := crown + Vector2(x * cr * 1.9, absf(x) * cr * 0.35 + rng.randf_range(-cr * 0.25, cr * 0.1))
		clusters.append([c, cr * rng.randf_range(0.55, 0.75)])
		if absf(x) > 0.5:
			tapered(ci, top + Vector2(0, h * 0.06), c, h * 0.025, h * 0.01, trunk)
	_canopy(ci, clusters, rng, pal, h)

## A bare dead tree (ruins, snow edges).
static func tree_dead(ci: CanvasItem, base: Vector2, h: float, rng: RandomNumberGenerator, col: Color) -> void:
	var top := base + Vector2(rng.randf_range(-0.08, 0.08) * h, -h)
	tapered(ci, base, top, h * 0.07, h * 0.012, col)
	for i in 5:
		var from := base.lerp(top, rng.randf_range(0.35, 0.85))
		var side := -1.0 if i % 2 == 0 else 1.0
		var to := from + Vector2(side * h * rng.randf_range(0.15, 0.3), -h * rng.randf_range(0.12, 0.25))
		tapered(ci, from, to, h * 0.025, h * 0.006, col)
		tapered(ci, from.lerp(to, 0.6), to + Vector2(side * h * 0.08, -h * 0.12), h * 0.012, h * 0.004, col)

# ---------------------------------------------------------------- small plants and rocks

static func bush(ci: CanvasItem, base: Vector2, w: float, rng: RandomNumberGenerator, pal: Dictionary) -> void:
	var cl := []
	for i in 4:
		cl.append([base + Vector2(lerpf(-w * 0.35, w * 0.35, i / 3.0) + rng.randf_range(-4, 4), -w * rng.randf_range(0.12, 0.28)), w * rng.randf_range(0.2, 0.3)])
	for c in cl:
		blob(ci, c[0] + Vector2(2, 3), c[1], pal["leaf_dark"], rng, 10.0, 0.85)
	for c in cl:
		blob(ci, c[0] + Vector2(-2, -2), c[1] * 0.75, pal["leaf_mid"], rng, 12.0, 0.85)
	for c in cl:
		ci.draw_circle(c[0] + Vector2(-c[1] * 0.35, -c[1] * 0.35), c[1] * 0.3, pal["leaf_light"])
	ci.draw_rect(Rect2(base.x - w * 0.5, base.y - 2, w, 4), pal["leaf_dark"].darkened(0.3))

## A tuft of grass blades.
static func tuft(ci: CanvasItem, base: Vector2, h: float, rng: RandomNumberGenerator, cols: Array) -> void:
	var n := rng.randi_range(5, 9)
	for i in n:
		var x := rng.randf_range(-h * 0.45, h * 0.45)
		var bh := h * rng.randf_range(0.45, 1.0)
		var lean := rng.randf_range(-0.45, 0.45) * bh + x * 0.4
		var col: Color = cols[rng.randi() % cols.size()]
		ci.draw_colored_polygon(PackedVector2Array([base + Vector2(x - 1.7, 1), base + Vector2(x + 1.7, 1), base + Vector2(x + lean, -bh)]), col)

static func flowers(ci: CanvasItem, base: Vector2, rng: RandomNumberGenerator, col: Color) -> void:
	for i in rng.randi_range(2, 4):
		var p := base + Vector2(rng.randf_range(-10, 10), -rng.randf_range(6, 14))
		ci.draw_line(p, Vector2(p.x, base.y), Color(0.25, 0.45, 0.18), 1.2)
		ci.draw_circle(p, 2.6, col)
		ci.draw_circle(p, 1.0, Color(1, 0.9, 0.4))

## An irregular boulder with a lit face and a crack.
static func rock(ci: CanvasItem, base: Vector2, w: float, rng: RandomNumberGenerator, col: Color) -> void:
	var pts := PackedVector2Array()
	var n := 8
	var hh := w * rng.randf_range(0.45, 0.7)
	for i in n + 1:
		var a := PI + PI * i / n
		var r := rng.randf_range(0.85, 1.08)
		pts.append(base + Vector2(cos(a) * w * 0.5 * r, sin(a) * hh * r))
	ci.draw_colored_polygon(pts, col)
	ci.draw_colored_polygon(PackedVector2Array([pts[2], pts[3], pts[4], base + Vector2(-w * 0.05, -hh * 0.45)]), col.lightened(0.18))
	ci.draw_colored_polygon(PackedVector2Array([pts[6], pts[7], pts[8], base + Vector2(w * 0.1, 0)]), col.darkened(0.2))
	ci.draw_line(base + Vector2(w * 0.05, -hh * 0.7), base + Vector2(w * 0.12, -hh * 0.3), col.darkened(0.35), 1.5)

# ---------------------------------------------------------------- man-made props

static func lamp(ci: CanvasItem, base: Vector2, h: float, light: Color) -> void:
	var pole := Color(0.18, 0.19, 0.22)
	ci.draw_rect(Rect2(base.x - 7, base.y - 8, 14, 8), pole)
	ci.draw_line(base, base + Vector2(0, -h), pole, 4.0)
	ci.draw_polyline(curve(base + Vector2(0, -h), base + Vector2(4, -h - 22), base + Vector2(30, -h - 14)), pole, 3.0)
	var head := base + Vector2(32, -h - 12)
	ci.draw_colored_polygon(PackedVector2Array([head + Vector2(-10, -4), head + Vector2(10, -4), head + Vector2(7, 3), head + Vector2(-7, 3)]), pole)
	glow(ci, head + Vector2(0, 6), 70.0, Color(light.r, light.g, light.b, 0.5))
	ci.draw_colored_polygon(PackedVector2Array([head + Vector2(-6, 3), head + Vector2(6, 3), head + Vector2(42, h + 10), head + Vector2(-42, h + 10)]),
		Color(light.r, light.g, light.b, 0.06))
	ci.draw_circle(head + Vector2(0, 4), 3.5, light.lightened(0.5))

static func barrel(ci: CanvasItem, base: Vector2, col: Color) -> void:
	var r := Rect2(base.x - 13, base.y - 36, 26, 36)
	ci.draw_rect(r, col)
	ci.draw_rect(Rect2(r.position.x, r.position.y, 7, 36), col.lightened(0.15))
	ci.draw_rect(Rect2(r.end.x - 6, r.position.y, 6, 36), col.darkened(0.25))
	for y in [4.0, 17.0, 30.0]:
		ci.draw_rect(Rect2(r.position.x, r.position.y + y, 26, 3), col.darkened(0.35))
	ci.draw_rect(Rect2(r.position.x - 1, r.position.y - 2, 28, 3), col.darkened(0.4))

static func sandbags(ci: CanvasItem, base: Vector2, w: float) -> void:
	var c := Color(0.66, 0.58, 0.42)
	var rows := 3
	for r in rows:
		var n := int(w / 26.0) - r
		var x0 := base.x - n * 13.0
		for i in n:
			var p := Vector2(x0 + i * 26.0 + 13.0, base.y - 8.0 - r * 13.0)
			ci.draw_colored_polygon(ellipse(p, 14.0, 8.0), c.darkened(0.25))
			ci.draw_colored_polygon(ellipse(p + Vector2(-1, -1), 12.5, 6.5), c)
			ci.draw_line(p + Vector2(-8, -2), p + Vector2(6, -3), c.lightened(0.15), 1.5)

static func ellipse(c: Vector2, rx: float, ry: float, n: int = 16) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts

## A wall-mounted torch. t = time (flicker).
static func torch(ci: CanvasItem, pos: Vector2, t: float, seed_v: float) -> void:
	var fl := 0.85 + 0.15 * sin(t * 13.0 + seed_v) + 0.08 * sin(t * 29.0 + seed_v * 2.0)
	glow(ci, pos + Vector2(0, -14), 150.0 * fl, Color(1, 0.6, 0.25, 0.32), 7)
	ci.draw_rect(Rect2(pos.x - 3, pos.y - 4, 6, 20), Color(0.3, 0.2, 0.12))
	ci.draw_rect(Rect2(pos.x - 6, pos.y - 8, 12, 5), Color(0.22, 0.2, 0.2))
	var tip := pos + Vector2(sin(t * 7.0 + seed_v) * 3.0, -26.0 * fl)
	ci.draw_colored_polygon(PackedVector2Array([pos + Vector2(-7, -8), pos + Vector2(7, -8), tip]), Color(1, 0.45, 0.1))
	ci.draw_colored_polygon(PackedVector2Array([pos + Vector2(-4, -8), pos + Vector2(4, -8), pos.lerp(tip, 0.7)]), Color(1, 0.85, 0.35))
