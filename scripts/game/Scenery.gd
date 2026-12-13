extends RefCounted
## Map scenery: everything you see except players, items and effects.
##
## build() makes a stack of drawing layers:
##   back:  sky, far / mid / near parallax backgrounds, sky animation, props (trees...),
##          solids (ground, platforms...), animated back props (torches, cars...)
##   front: grass fringe and water in front of players, weather (snow, leaves, embers)
## Parallax layers move with the camera by a factor (0 = fixed in the world, 1 = fixed on screen):
## call update(camera_center) every frame.
## Each style (map["style"]) has its own palette and painters: mangrove, ruins, factory, snow, city.

const Props = preload("res://scripts/game/Props.gd")
const DrawLayer = preload("res://scripts/game/DrawLayer.gd")
const Shapes = preload("res://scripts/game/Shapes.gd")

const F_FAR := 0.82
const F_MID := 0.6
const F_NEAR := 0.32

var map: Dictionary
var sz: Vector2
var style: String
var ref: Vector2          # camera position at which parallax layers line up with the world
var gy := 0.0             # highest point of the ground (horizon reference)
var pal := {}
var layers := []          # [node, factor]
var cam := Vector2.ZERO
var surfs := []           # top edges of ground + platforms: [a, b, kind]
var ground_surfs := []    # top edges of the ground only
var torches := []         # ruins: torch positions
var furnaces := []        # factory: furnace mouths
var far_lights := []      # city: blinking lights on far towers
var chimneys := []        # factory / snow: smoke sources (far layer coords)
var water_poly := PackedVector2Array()
var water := Vector3.ZERO

func _init(m: Dictionary) -> void:
	map = m
	sz = m["size"]
	style = m.get("style", "mangrove")
	ref = Vector2(sz.x * 0.5, sz.y * 0.62)
	water = m.get("water", Vector3.ZERO)
	gy = sz.y
	for s in map["solids"]:
		var kind: String = s["kind"]
		for i in s["poly"].size():
			var a: Vector2 = s["poly"][i]
			var b: Vector2 = s["poly"][(i + 1) % s["poly"].size()]
			if b.x > a.x + 1.0 and absf(b.y - a.y) < (b.x - a.x) * 1.3 and a.y < sz.y + 50.0 and kind != "wall":
				surfs.append([a, b, kind])
				if kind == "ground":
					ground_surfs.append([a, b, kind])
					gy = minf(gy, minf(a.y, b.y))
	_theme()
	_plan()

func build() -> Dictionary:
	var back := [
		_layer(_paint_sky, 1.0),
		_layer(_paint_far, F_FAR),
		_layer(_paint_far_anim, F_FAR, true),
		_layer(_paint_mid, F_MID),
		_layer(_paint_near, F_NEAR),
		_layer(_paint_near_anim, F_NEAR, true),
		_layer(_paint_props, 0.0),
		_layer(_paint_solids, 0.0),
		_layer(_paint_back_anim, 0.0, true),
	]
	var front := [_layer(_paint_front, 0.0), _layer(_paint_front_anim, 0.0, true), _layer(_paint_weather, 1.0, true)]
	return {"back": back, "front": front}

func update(cam_center: Vector2) -> void:
	cam = cam_center
	for l in layers:
		if is_instance_valid(l[0]):
			l[0].position = (cam_center - ref) * float(l[1])

func _layer(cb: Callable, factor: float, animate: bool = false) -> Node2D:
	var n = DrawLayer.new()
	n.draw_cb = cb
	n.animate = animate
	if factor > 0.0:
		layers.append([n, factor])
	return n

func _now() -> float:
	return Time.get_ticks_msec() / 1000.0

func _rng(seed_v: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	return r

# ================================================================ palettes

func _theme() -> void:
	match style:
		"ruins":
			pal = {"sky": [[-1300, Color(0.02, 0.03, 0.09)], [-200, Color(0.06, 0.07, 0.19)], [450, Color(0.24, 0.17, 0.32)], [2600, Color(0.24, 0.17, 0.32)]],
				"far": Color(0.12, 0.12, 0.24), "far2": Color(0.18, 0.15, 0.3), "mid": Color(0.1, 0.09, 0.19), "near": Color(0.06, 0.06, 0.12),
				"g_top": Color(0.33, 0.25, 0.2), "g_deep": Color(0.1, 0.07, 0.07), "mud": Color(0.24, 0.17, 0.13),
				"grass": [Color(0.24, 0.33, 0.17), Color(0.3, 0.4, 0.2), Color(0.19, 0.27, 0.14)], "stone": Color(0.4, 0.33, 0.3),
				"leaf": {"trunk": Color(0.27, 0.2, 0.17), "leaf_dark": Color(0.07, 0.15, 0.11), "leaf_mid": Color(0.11, 0.24, 0.15), "leaf_light": Color(0.2, 0.35, 0.22)}}
		"factory":
			pal = {"sky": [[-1300, Color(0.16, 0.13, 0.17)], [-150, Color(0.42, 0.26, 0.24)], [420, Color(0.95, 0.56, 0.26)], [2600, Color(0.95, 0.56, 0.26)]],
				"far": Color(0.4, 0.27, 0.26), "far2": Color(0.55, 0.36, 0.3), "mid": Color(0.27, 0.2, 0.21), "near": Color(0.16, 0.13, 0.15),
				"g_top": Color(0.38, 0.38, 0.4), "g_deep": Color(0.14, 0.14, 0.16), "mud": Color(0.3, 0.3, 0.32),
				"grass": [], "stone": Color(0.3, 0.3, 0.33),
				"leaf": {}}
		"snow":
			pal = {"sky": [[-1300, Color(0.26, 0.46, 0.8)], [-200, Color(0.52, 0.7, 0.92)], [380, Color(0.88, 0.93, 0.98)], [2600, Color(0.88, 0.93, 0.98)]],
				"far": Color(0.66, 0.74, 0.87), "far2": Color(0.78, 0.84, 0.93), "mid": Color(0.46, 0.56, 0.66), "near": Color(0.28, 0.37, 0.45),
				"g_top": Color(0.95, 0.97, 1.0), "g_deep": Color(0.42, 0.48, 0.6), "mud": Color(0.5, 0.45, 0.42),
				"grass": [], "stone": Color(0.56, 0.6, 0.68),
				"leaf": {"trunk": Color(0.36, 0.25, 0.18), "leaf_dark": Color(0.1, 0.26, 0.22), "leaf_mid": Color(0.15, 0.36, 0.29), "leaf_light": Color(0.25, 0.47, 0.37)}}
		"city":
			pal = {"sky": [[-1300, Color(0.1, 0.08, 0.26)], [-350, Color(0.36, 0.2, 0.44)], [120, Color(0.86, 0.42, 0.42)], [430, Color(1.0, 0.68, 0.4)], [2600, Color(1.0, 0.68, 0.4)]],
				"far": Color(0.36, 0.25, 0.44), "far2": Color(0.48, 0.32, 0.5), "mid": Color(0.24, 0.17, 0.32), "near": Color(0.15, 0.11, 0.21),
				"g_top": Color(0.22, 0.22, 0.25), "g_deep": Color(0.1, 0.1, 0.12), "mud": Color(0.2, 0.2, 0.23),
				"grass": [], "stone": Color(0.3, 0.3, 0.34),
				"leaf": {"trunk": Color(0.3, 0.22, 0.18), "leaf_dark": Color(0.12, 0.2, 0.16), "leaf_mid": Color(0.18, 0.3, 0.2), "leaf_light": Color(0.3, 0.42, 0.26)}}
		_:  # mangrove
			pal = {"sky": [[-1300, Color(0.28, 0.52, 0.82)], [-250, Color(0.54, 0.73, 0.9)], [380, Color(0.86, 0.91, 0.85)], [2600, Color(0.86, 0.91, 0.85)]],
				"far": Color(0.55, 0.68, 0.68), "far2": Color(0.68, 0.78, 0.76), "mid": Color(0.33, 0.48, 0.37), "near": Color(0.2, 0.33, 0.22),
				"g_top": Color(0.4, 0.3, 0.2), "g_deep": Color(0.15, 0.1, 0.07), "mud": Color(0.27, 0.19, 0.12),
				"grass": [Color(0.3, 0.52, 0.17), Color(0.4, 0.62, 0.2), Color(0.23, 0.42, 0.14)], "stone": Color(0.45, 0.4, 0.34),
				"leaf": {"trunk": Color(0.37, 0.26, 0.17), "leaf_dark": Color(0.13, 0.29, 0.12), "leaf_mid": Color(0.21, 0.44, 0.16), "leaf_light": Color(0.42, 0.64, 0.24)}}

## Precomputes positions shared between static and animated layers.
func _plan() -> void:
	var r := _rng(99)
	match style:
		"ruins":
			for s in map["solids"]:
				var pr := Rect2(s["poly"][0], s["poly"][2] - s["poly"][0])
				if s["kind"] == "pillar":
					torches.append(Vector2(pr.get_center().x, pr.position.y - 4))
				elif s["kind"] == "temple" and pr.size.x < 500:
					torches.append(Vector2(pr.position.x + 30, pr.position.y + 50))
					torches.append(Vector2(pr.end.x - 30, pr.position.y + 50))
		"factory":
			for x in [260.0, sz.x - 260.0]:
				furnaces.append(Vector2(x, gy))
			for i in 6:
				chimneys.append(Vector2(-600 + i * (sz.x + 1200) / 5.0 + r.randf_range(-80, 80), gy - 560 - r.randf_range(0, 200)))
		"snow":
			# Cabin chimney tops on the near layer (see _paint_near / _cabin)
			chimneys.append(Vector2(sz.x * 0.3 + 43.0, gy - 170.0))
			chimneys.append(Vector2(sz.x * 0.78 + 38.7, gy - 155.0))
	if water != Vector3.ZERO:
		var rect := PackedVector2Array([Vector2(water.x, water.z), Vector2(water.y, water.z), Vector2(water.y, water.z + 200), Vector2(water.x, water.z + 200)])
		for s in map["solids"]:
			if s["kind"] == "ground":
				var cut := Geometry2D.clip_polygons(rect, s["poly"])
				if cut.size() > 0:
					water_poly = cut[0]

## Height of the top of the solids at x (the first surface at or below from_y).
func surface_y(x: float, from_y: float = -INF, only_ground: bool = false) -> float:
	var best := INF
	for e in (ground_surfs if only_ground else surfs):
		var a: Vector2 = e[0]
		var b: Vector2 = e[1]
		if x < a.x or x > b.x:
			continue
		var y := lerpf(a.y, b.y, (x - a.x) / (b.x - a.x))
		if y >= from_y and y < best:
			best = y
	return best

func _in_water(x: float) -> bool:
	return water != Vector3.ZERO and x > water.x + 60.0 and x < water.y - 60.0 and surface_y(x, -INF, true) > water.z

# ================================================================ sky

func _paint_sky(ci: CanvasItem) -> void:
	var stops: Array = pal["sky"]
	var x0 := ref.x - 4000.0
	var x1 := ref.x + 4000.0
	for i in stops.size() - 1:
		var ya: float = ref.y + float(stops[i][0])
		var yb: float = ref.y + float(stops[i + 1][0])
		Props.grad_rect(ci, Rect2(x0, ya, x1 - x0, yb - ya), stops[i][1], stops[i + 1][1])
	var r := _rng(5)
	match style:
		"ruins":
			for i in 260:
				var p := ref + Vector2(r.randf_range(-2600, 2600), r.randf_range(-1300, 250))
				var b := r.randf_range(0.3, 1.0)
				ci.draw_circle(p, r.randf_range(0.8, 2.2), Color(1, 1, 0.95, b * 0.8))
			var moon := ref + Vector2(380, -300)
			Props.glow(ci, moon, 330.0, Color(0.7, 0.75, 1.0, 0.35), 8)
			ci.draw_circle(moon, 70.0, Color(0.96, 0.94, 0.85))
			for c in [[Vector2(-20, -18), 14.0], [Vector2(22, 10), 10.0], [Vector2(-8, 28), 8.0], [Vector2(30, -26), 6.0]]:
				ci.draw_circle(moon + c[0], c[1], Color(0.85, 0.83, 0.74))
		"factory":
			var sun := ref + Vector2(260, 180)
			Props.glow(ci, sun, 520.0, Color(1, 0.6, 0.25, 0.5), 8)
			ci.draw_circle(sun, 95.0, Color(1, 0.78, 0.45))
			_clouds(ci, r, 7, Color(0.55, 0.38, 0.36, 0.55), Color(0.85, 0.55, 0.4, 0.5), -900, -350)
		"snow":
			var sun2 := ref + Vector2(-430, -300)
			Props.glow(ci, sun2, 380.0, Color(1, 1, 0.9, 0.5), 8)
			ci.draw_circle(sun2, 48.0, Color(1, 1, 0.95))
			_clouds(ci, r, 9, Color(0.9, 0.93, 0.98, 0.9), Color(1, 1, 1, 0.95), -950, -300)
		"city":
			var sun3 := ref + Vector2(-180, 170)
			Props.glow(ci, sun3, 650.0, Color(1, 0.55, 0.35, 0.55), 9)
			ci.draw_circle(sun3, 140.0, Color(1, 0.8, 0.5))
			_clouds(ci, r, 8, Color(0.5, 0.28, 0.48, 0.7), Color(0.98, 0.58, 0.48, 0.7), -1000, -250)
		_:
			var sun4 := ref + Vector2(-480, -300)
			Props.glow(ci, sun4, 420.0, Color(1, 1, 0.85, 0.55), 8)
			ci.draw_circle(sun4, 55.0, Color(1, 1, 0.92))
			_clouds(ci, r, 10, Color(0.82, 0.88, 0.94, 0.95), Color(1, 1, 1, 0.97), -1000, -200)

## Fluffy clouds: a shaded base with lit tops.
func _clouds(ci: CanvasItem, r: RandomNumberGenerator, n: int, shade: Color, lit: Color, y0: float, y1: float) -> void:
	for i in n:
		var c := ref + Vector2(lerpf(-2600, 2600, (i + r.randf()) / n), r.randf_range(y0, y1))
		var w := r.randf_range(160, 340)
		for k in 6:
			var p := c + Vector2(lerpf(-w * 0.5, w * 0.5, k / 5.0), -sin(k / 5.0 * PI) * w * 0.12)
			Props.blob(ci, p + Vector2(0, 10), w * r.randf_range(0.16, 0.24), shade, r, 6.0, 0.75)
		for k in 5:
			var p2 := c + Vector2(lerpf(-w * 0.4, w * 0.4, k / 4.0), -sin(k / 4.0 * PI) * w * 0.16 - 8.0)
			Props.blob(ci, p2, w * r.randf_range(0.13, 0.2), lit, r, 6.0, 0.75)
		ci.draw_rect(Rect2(c.x - w * 0.55, c.y + 6, w * 1.1, 18), Color(shade.r, shade.g, shade.b, shade.a * 0.6))

# ================================================================ parallax backgrounds

## A wavy ridge line from x0 to x1 around base_y; fills down with a gradient.
func _ridge(ci: CanvasItem, r: RandomNumberGenerator, base_y: float, amp: float, wl: float, top: Color, bottom: Color, jag: float = 0.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var x := -2800.0
	var ph := r.randf() * 10.0
	var ridge := PackedVector2Array()
	while x <= sz.x + 2800.0:
		var y := base_y - amp * (0.55 + 0.3 * sin(x / wl + ph) + 0.15 * sin(x / (wl * 0.37) + ph * 2.0))
		if jag > 0.0:
			y -= r.randf_range(0, jag)
		ridge.append(Vector2(x, y))
		x += 40.0 if jag == 0.0 else r.randf_range(60, 140)
	pts.append_array(ridge)
	pts.append(Vector2(sz.x + 2800, base_y + 2400))
	pts.append(Vector2(-2800, base_y + 2400))
	Props.grad_poly(ci, pts, base_y - amp, top, base_y + 500, bottom)
	return ridge

## Haze band at the foot of a layer: hides the hard edge and adds depth.
func _haze(ci: CanvasItem, y: float, h: float, col: Color) -> void:
	var clear := Color(col.r, col.g, col.b, 0.0)
	Props.grad_rect(ci, Rect2(-2800, y - h, sz.x + 5600, h), clear, col)
	ci.draw_rect(Rect2(-2800, y, sz.x + 5600, 2400), col)

func _paint_far(ci: CanvasItem) -> void:
	var r := _rng(11)
	var base := gy - 120.0
	match style:
		"ruins":
			_ridge(ci, r, base, 420.0, 600.0, pal["far2"], pal["far"])
			# Distant temple spires on the hills
			for i in 5:
				var x := -1500.0 + i * (sz.x + 3000.0) / 4.0 + r.randf_range(-200, 200)
				_spire(ci, Vector2(x, base - 150 - r.randf_range(0, 80)), r.randf_range(120, 200), (pal["far"] as Color).darkened(0.15))
			_haze(ci, base + 120.0, 260.0, Color(0.2, 0.15, 0.28, 0.75))
		"factory":
			_ridge(ci, r, base + 60.0, 160.0, 500.0, pal["far2"], pal["far"])
			var x2 := -2600.0
			while x2 < sz.x + 2600.0:
				var w := r.randf_range(220, 460)
				var h := r.randf_range(200, 480)
				var top := base + 40.0 - h
				ci.draw_rect(Rect2(x2, top, w, 2400), pal["far"])
				var rx := x2
				while rx < x2 + w - 1.0:
					ci.draw_colored_polygon(PackedVector2Array([Vector2(rx, top), Vector2(rx + 46, top - 34), Vector2(rx + 46, top)]), pal["far"])
					rx += 46.0
				if r.randf() < 0.4:
					# Cooling tower
					var cx := x2 + w * 0.5
					var tw := 140.0
					ci.draw_colored_polygon(PackedVector2Array([Vector2(cx - tw * 0.5, top), Vector2(cx - tw * 0.32, top - 220), Vector2(cx - tw * 0.38, top - 300),
						Vector2(cx + tw * 0.38, top - 300), Vector2(cx + tw * 0.32, top - 220), Vector2(cx + tw * 0.5, top)]), (pal["far"] as Color).lightened(0.05))
				x2 += w + r.randf_range(20, 120)
			for c in chimneys:
				ci.draw_rect(Rect2(c.x - 18, c.y, 36, 1500), (pal["far"] as Color).darkened(0.1))
				ci.draw_rect(Rect2(c.x - 22, c.y, 44, 14), (pal["far"] as Color).darkened(0.25))
				for k in 3:
					ci.draw_rect(Rect2(c.x - 18, c.y + 60 + k * 70, 36, 8), Color(0.75, 0.25, 0.2, 0.6))
			_haze(ci, base + 100.0, 300.0, Color(0.85, 0.5, 0.3, 0.55))
		"snow":
			var ridge := _ridge(ci, r, base - 80.0, 620.0, 520.0, pal["far2"], pal["far"], 140.0)
			# Snow caps and shaded faces on the peaks
			for i in range(1, ridge.size() - 1):
				var p: Vector2 = ridge[i]
				if p.y < base - 520.0 and ridge[i - 1].y > p.y and ridge[i + 1].y > p.y:
					var w := 90.0 + (base - 520.0 - p.y) * 0.5
					ci.draw_colored_polygon(PackedVector2Array([p, p + Vector2(w, w * 1.1), p + Vector2(w * 0.3, w * 0.8), p + Vector2(0, w * 1.0)]), (pal["far"] as Color).darkened(0.12))
					ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-w * 0.55, w * 0.5), p, p + Vector2(w * 0.45, w * 0.45), p + Vector2(w * 0.15, w * 0.6),
						p + Vector2(-w * 0.1, w * 0.42), p + Vector2(-w * 0.3, w * 0.62)]), Color(0.97, 0.98, 1.0))
			_haze(ci, base + 60.0, 320.0, Color(0.85, 0.9, 0.97, 0.85))
		"city":
			far_lights.clear()
			_skyline_row(ci, r, base + 60.0, 260.0, 700.0, pal["far"], 0.18, Color(1, 0.85, 0.55, 0.5), true)
			_haze(ci, base + 120.0, 220.0, Color(0.95, 0.55, 0.45, 0.45))
		_:
			_ridge(ci, r, base - 40.0, 380.0, 700.0, pal["far2"], pal["far"])
			_haze(ci, base + 80.0, 300.0, Color(0.82, 0.88, 0.84, 0.8))

## Animated things on the far layer: birds, chimney smoke, blinking tower lights.
func _paint_far_anim(ci: CanvasItem) -> void:
	var t := _now()
	match style:
		"factory":
			for c in chimneys:
				for k in 6:
					var age := fmod(t * 0.25 + k / 6.0 + c.x * 0.001, 1.0)
					var p: Vector2 = c + Vector2(age * 160.0 + sin(t + k) * 10.0, -age * 380.0)
					ci.draw_circle(p, 22.0 + age * 70.0, Color(0.35, 0.3, 0.32, 0.45 * (1.0 - age)))
		"city":
			for i in far_lights.size():
				if fmod(t * 0.7 + i * 0.37, 1.0) < 0.5:
					var lp: Vector2 = far_lights[i]
					ci.draw_circle(lp, 4.0, Color(1, 0.2, 0.2))
					Props.glow(ci, lp, 26.0, Color(1, 0.2, 0.2, 0.5), 3)
			# A plane crossing the sky
			var px := fmod(t * 60.0, sz.x + 5000.0) - 2500.0
			var pp := Vector2(px, gy - 900.0)
			ci.draw_line(pp, pp + Vector2(-26, 0), Color(0.15, 0.1, 0.2), 3.0)
			if fmod(t, 1.2) < 0.2:
				ci.draw_circle(pp + Vector2(-26, 0), 3.0, Color(1, 0.3, 0.3))
	if style == "mangrove" or style == "snow" or style == "ruins":
		var bird_col := Color(0.1, 0.1, 0.15, 0.75) if style != "ruins" else Color(0.03, 0.03, 0.06, 0.9)
		for i in 5:
			var bx := fmod(t * (45.0 + i * 6.0) + i * 700.0, sz.x + 4000.0) - 2000.0
			var by := gy - 820.0 + sin(t * 0.5 + i) * 40.0 + i * 35.0
			var flap := sin(t * 9.0 + i) * 6.0
			var bp := Vector2(bx, by)
			ci.draw_polyline(PackedVector2Array([bp + Vector2(-10, -flap), bp, bp + Vector2(10, -flap)]), bird_col, 2.0)

func _paint_mid(ci: CanvasItem) -> void:
	var r := _rng(21)
	var base := gy - 20.0
	match style:
		"ruins":
			_ridge(ci, r, base, 160.0, 400.0, (pal["mid"] as Color).lightened(0.05), pal["mid"])
			var x := -2500.0
			while x < sz.x + 2500.0:
				var kind := r.randi() % 3
				var p := Vector2(x, base - 100.0)
				if kind == 0:
					_stupa(ci, p, r.randf_range(160, 240), (pal["mid"] as Color).lightened(0.04))
				elif kind == 1:
					_spire(ci, p, r.randf_range(160, 260), (pal["mid"] as Color).lightened(0.03))
				else:
					_jungle_clump(ci, r, p, (pal["mid"] as Color).darkened(0.1))
				x += r.randf_range(300, 520)
			_haze(ci, base + 60.0, 160.0, Color(0.14, 0.11, 0.22, 0.6))
		"factory":
			var x2 := -2500.0
			while x2 < sz.x + 2500.0:
				var p2 := Vector2(x2, base)
				match r.randi() % 3:
					0:
						_tank(ci, p2, r.randf_range(110, 170), pal["mid"])
					1:
						_crane(ci, p2, r.randf_range(300, 420), pal["mid"])
					_:
						ci.draw_rect(Rect2(p2.x, p2.y - r.randf_range(150, 260), r.randf_range(160, 260), 2400), pal["mid"])
				x2 += r.randf_range(260, 420)
			# Pipe runs
			for k in 3:
				var py := base - 60.0 - k * 26.0
				ci.draw_line(Vector2(-2500, py), Vector2(sz.x + 2500, py), (pal["mid"] as Color).lightened(0.08), 10.0)
			ci.draw_rect(Rect2(-2500, base, sz.x + 5000, 2400), pal["mid"])
			_haze(ci, base + 40.0, 200.0, Color(0.7, 0.4, 0.28, 0.35))
		"snow":
			_ridge(ci, r, base - 20.0, 200.0, 450.0, (pal["mid"] as Color).lightened(0.25), pal["mid"])
			_forest_line(ci, r, base - 60.0, 110.0, (pal["mid"] as Color).darkened(0.05), true, 1.0)
			_haze(ci, base + 40.0, 220.0, Color(0.82, 0.88, 0.96, 0.55))
		"city":
			_skyline_row(ci, r, base + 20.0, 300.0, 560.0, pal["mid"], 0.25, Color(1, 0.82, 0.5, 0.7), false)
			_haze(ci, base + 80.0, 160.0, Color(0.8, 0.45, 0.45, 0.3))
		_:
			_ridge(ci, r, base - 30.0, 140.0, 500.0, (pal["mid"] as Color).lightened(0.15), pal["mid"])
			_forest_line(ci, r, base - 70.0, 120.0, pal["mid"], false, 1.0)
			_haze(ci, base + 30.0, 200.0, Color(0.78, 0.85, 0.8, 0.5))

func _paint_near(ci: CanvasItem) -> void:
	var r := _rng(31)
	var base := gy + 40.0
	match style:
		"ruins":
			_forest_line(ci, r, base - 60.0, 230.0, pal["near"], false, 1.4)
			ci.draw_rect(Rect2(-2500, base - 60.0, sz.x + 5000, 2400), pal["near"])
		"factory":
			# Big indoor frame: columns, a truss and dusty windows.
			var nc: Color = pal["near"]
			var x := -2500.0
			while x < sz.x + 2500.0:
				ci.draw_rect(Rect2(x, -1200, 46, 3800), nc)
				x += 520.0
			var ty := gy - 900.0
			ci.draw_rect(Rect2(-2500, ty, sz.x + 5000, 18), nc)
			ci.draw_rect(Rect2(-2500, ty + 110, sz.x + 5000, 12), nc)
			var tx := -2500.0
			while tx < sz.x + 2500.0:
				ci.draw_line(Vector2(tx, ty + 116), Vector2(tx + 65, ty + 9), nc, 7.0)
				ci.draw_line(Vector2(tx + 65, ty + 9), Vector2(tx + 130, ty + 116), nc, 7.0)
				tx += 130.0
			var wx := -2400.0
			while wx < sz.x + 2400.0:
				for k in 2:
					var wr := Rect2(wx + 60, ty - 330 + k * 150, 150, 120)
					ci.draw_rect(wr, Color(0.95, 0.62, 0.35, 0.22))
					ci.draw_rect(wr, nc, false, 5.0)
					ci.draw_line(wr.get_center() - Vector2(0, 60), wr.get_center() + Vector2(0, 60), nc, 4.0)
				wx += 520.0
		"snow":
			_forest_line(ci, r, base - 60.0, 260.0, pal["near"], true, 1.3)
			_cabin(ci, Vector2(sz.x * 0.3, base - 60.0), 1.0)
			_cabin(ci, Vector2(sz.x * 0.78, base - 60.0), 0.9)
			ci.draw_rect(Rect2(-2500, base - 60.0, sz.x + 5000, 2400), Color(0.85, 0.9, 0.97))
		"city":
			_skyline_row(ci, r, base + 40.0, 420.0, 300.0, pal["near"], 0.3, Color(1, 0.86, 0.55, 0.85), false)
			# Elevated railway
			var ry := base - 260.0
			ci.draw_rect(Rect2(-2500, ry, sz.x + 5000, 22), (pal["near"] as Color).darkened(0.2))
			var px := -2500.0
			while px < sz.x + 2500.0:
				ci.draw_rect(Rect2(px, ry, 26, 2400), (pal["near"] as Color).darkened(0.2))
				px += 380.0
		_:
			_forest_line(ci, r, base - 70.0, 240.0, pal["near"], false, 1.5)
			ci.draw_rect(Rect2(-2500, base - 70.0, sz.x + 5000, 2400), pal["near"])

## Animated things on the near layer: smoke from the cabin chimneys.
func _paint_near_anim(ci: CanvasItem) -> void:
	if style != "snow":
		return
	var t := _now()
	for c in chimneys:
		for k in 6:
			var age := fmod(t * 0.22 + k / 6.0, 1.0)
			var p: Vector2 = c + Vector2(age * 70.0 + sin(t * 0.8 + k) * 8.0, -age * 190.0)
			ci.draw_circle(p, 7.0 + age * 26.0, Color(0.92, 0.94, 0.98, 0.55 * (1.0 - age)))

## A row of tree silhouettes (rounded crowns or pines) with lighter tops.
func _forest_line(ci: CanvasItem, r: RandomNumberGenerator, base_y: float, h: float, col: Color, pines: bool, scale_k: float) -> void:
	var x := -2600.0
	var lit := col.lightened(0.12)
	while x < sz.x + 2600.0:
		var th := h * r.randf_range(0.6, 1.2)
		var p := Vector2(x, base_y + r.randf_range(0, 20))
		if pines:
			var w := th * 0.32
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-w, 0), p + Vector2(0, -th), p + Vector2(w, 0)]), col)
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-w * 0.5, -th * 0.5), p + Vector2(0, -th), p + Vector2(w * 0.15, -th * 0.55)]), Color(0.95, 0.97, 1.0, 0.75))
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-w * 0.8, -th * 0.12), p + Vector2(-w * 0.3, -th * 0.45), p + Vector2(0, -th * 0.2)]), Color(0.95, 0.97, 1.0, 0.6))
			x += r.randf_range(26, 60) * scale_k
		else:
			ci.draw_rect(Rect2(p.x - th * 0.03, p.y - th * 0.5, th * 0.06, th * 0.5 + 40), col)
			var cr := th * 0.3
			Props.blob(ci, p + Vector2(0, -th * 0.62), cr, col, r, 8.0, 0.85)
			Props.blob(ci, p + Vector2(-cr * 0.7, -th * 0.5), cr * 0.75, col, r, 8.0, 0.85)
			Props.blob(ci, p + Vector2(cr * 0.7, -th * 0.5), cr * 0.75, col, r, 8.0, 0.85)
			Props.blob(ci, p + Vector2(-cr * 0.25, -th * 0.72), cr * 0.45, lit, r, 8.0, 0.85)
			x += r.randf_range(60, 130) * scale_k
	ci.draw_rect(Rect2(-2600, base_y, sz.x + 5200, 60), col)

## Rows of buildings with window lights.
func _skyline_row(ci: CanvasItem, r: RandomNumberGenerator, base_y: float, hmin: float, hmax: float, col: Color, lit_p: float, lit: Color, antennas: bool) -> void:
	var x := -2600.0
	var i := 0
	while x < sz.x + 2600.0:
		var w := r.randf_range(110, 260)
		var h := r.randf_range(hmin, hmax)
		var top := base_y - h
		ci.draw_rect(Rect2(x, top, w, 2400), col)
		ci.draw_rect(Rect2(x + w - 10, top, 10, h), col.darkened(0.15))
		if r.randf() < 0.35:
			ci.draw_rect(Rect2(x + w * 0.2, top - 26, w * 0.6, 26), col)
		if antennas and r.randf() < 0.4:
			ci.draw_line(Vector2(x + w * 0.5, top), Vector2(x + w * 0.5, top - 90), col, 3.0)
			far_lights.append(Vector2(x + w * 0.5, top - 92))
		var wy := top + 18.0
		while wy < base_y - 10.0:
			var wx := x + 12.0
			while wx < x + w - 18.0:
				if r.randf() < lit_p:
					ci.draw_rect(Rect2(wx, wy, 9, 12), lit)
				wx += 20.0
			wy += 26.0
		x += w + r.randf_range(0, 30)
		i += 1

func _spire(ci: CanvasItem, base: Vector2, h: float, col: Color) -> void:
	var w := h * 0.28
	ci.draw_colored_polygon(PackedVector2Array([base + Vector2(-w, 0), base + Vector2(-w * 0.8, -h * 0.55), base + Vector2(-w * 0.35, -h * 0.85),
		base + Vector2(0, -h), base + Vector2(w * 0.35, -h * 0.85), base + Vector2(w * 0.8, -h * 0.55), base + Vector2(w, 0)]), col)
	for k in 4:
		ci.draw_line(base + Vector2(-w * (0.95 - k * 0.12), -h * (0.15 + k * 0.17)), base + Vector2(w * (0.95 - k * 0.12), -h * (0.15 + k * 0.17)), col.lightened(0.08), 3.0)
	ci.draw_rect(Rect2(base.x - w * 1.2, base.y - 10, w * 2.4, 400), col)

func _stupa(ci: CanvasItem, base: Vector2, w: float, col: Color) -> void:
	ci.draw_rect(Rect2(base.x - w * 0.6, base.y - w * 0.18, w * 1.2, 400), col)
	ci.draw_colored_polygon(Props.ellipse(base + Vector2(0, -w * 0.18), w * 0.42, w * 0.36, 24), col)
	ci.draw_rect(Rect2(base.x - w * 0.1, base.y - w * 0.68, w * 0.2, w * 0.2), col)
	ci.draw_line(base + Vector2(0, -w * 0.68), base + Vector2(0, -w * 0.9), col, 4.0)

func _jungle_clump(ci: CanvasItem, r: RandomNumberGenerator, base: Vector2, col: Color) -> void:
	for k in 3:
		Props.blob(ci, base + Vector2(r.randf_range(-70, 70), -r.randf_range(60, 140)), r.randf_range(50, 80), col, r, 8.0, 0.8)
	ci.draw_rect(Rect2(base.x - 90, base.y - 70, 180, 400), col)

func _tank(ci: CanvasItem, base: Vector2, w: float, col: Color) -> void:
	ci.draw_rect(Rect2(base.x - w * 0.5, base.y - w * 1.1, w, w * 1.1 + 400), col)
	ci.draw_colored_polygon(Props.ellipse(base + Vector2(0, -w * 1.1), w * 0.5, w * 0.14, 20), col.lightened(0.06))
	for k in 3:
		ci.draw_line(base + Vector2(-w * 0.5, -w * (0.3 + k * 0.28)), base + Vector2(w * 0.5, -w * (0.3 + k * 0.28)), col.lightened(0.05), 3.0)
	ci.draw_line(base + Vector2(w * 0.35, 0), base + Vector2(w * 0.35, -w * 1.1), col.lightened(0.08), 2.0)

func _crane(ci: CanvasItem, base: Vector2, h: float, col: Color) -> void:
	ci.draw_rect(Rect2(base.x - 10, base.y - h, 20, h + 400), col)
	for k in int(h / 40.0):
		ci.draw_line(base + Vector2(-10, -k * 40.0), base + Vector2(10, -k * 40.0 - 40.0), col.lightened(0.1), 2.0)
	ci.draw_rect(Rect2(base.x - 90, base.y - h - 14, 290, 14), col)
	ci.draw_line(base + Vector2(0, -h - 14), base + Vector2(0, -h - 60), col, 6.0)
	ci.draw_line(base + Vector2(0, -h - 60), base + Vector2(200, -h - 14), col, 2.0)
	ci.draw_line(base + Vector2(0, -h - 60), base + Vector2(-90, -h - 14), col, 2.0)
	ci.draw_line(base + Vector2(160, -h), base + Vector2(160, -h + 120), col, 1.5)
	ci.draw_rect(Rect2(base.x + 145, base.y - h + 120, 30, 20), col)

func _cabin(ci: CanvasItem, base: Vector2, k: float) -> void:
	var w := 170.0 * k
	var h := 90.0 * k
	var wood := Color(0.3, 0.22, 0.2)
	ci.draw_rect(Rect2(base.x - w * 0.5, base.y - h, w, h), wood)
	for i in 5:
		ci.draw_line(Vector2(base.x - w * 0.5, base.y - h + i * h / 5.0), Vector2(base.x + w * 0.5, base.y - h + i * h / 5.0), wood.darkened(0.25), 2.0)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(base.x - w * 0.62, base.y - h), Vector2(base.x, base.y - h - 70 * k), Vector2(base.x + w * 0.62, base.y - h)]), Color(0.22, 0.18, 0.2))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(base.x - w * 0.66, base.y - h + 4), Vector2(base.x, base.y - h - 74 * k), Vector2(base.x + w * 0.66, base.y - h + 4),
		Vector2(base.x + w * 0.5, base.y - h - 6), Vector2(base.x, base.y - h - 58 * k), Vector2(base.x - w * 0.5, base.y - h - 6)]), Color(0.96, 0.97, 1.0))
	ci.draw_rect(Rect2(base.x + w * 0.2, base.y - h - 60 * k, 18 * k, 40 * k), Color(0.3, 0.27, 0.28))
	var win := Rect2(base.x - w * 0.3, base.y - h * 0.7, 34 * k, 28 * k)
	Props.glow(ci, win.get_center(), 60.0 * k, Color(1, 0.75, 0.35, 0.35), 4)
	ci.draw_rect(win, Color(1, 0.8, 0.45))
	ci.draw_line(win.get_center() - Vector2(0, win.size.y * 0.5), win.get_center() + Vector2(0, win.size.y * 0.5), wood, 2.0)
	ci.draw_rect(Rect2(base.x + w * 0.05, base.y - h * 0.65, 30 * k, h * 0.65), wood.darkened(0.3))

# ================================================================ props in the play area (behind players)

func _paint_props(ci: CanvasItem) -> void:
	var r := _rng(41)
	var leaf: Dictionary = pal["leaf"]
	match style:
		"mangrove":
			# Giant tree-house trees behind the high left/right platforms.
			for gx in [250.0, sz.x - 250.0]:
				Props.tree_broad(ci, Vector2(gx, surface_y(gx, -INF, true) + 6), 1150.0, r, leaf)
			_stilts(ci, Color(0.3, 0.21, 0.13))
			for p in _spots(ground_surfs, 150.0, 300.0, r):
				if _in_water(p.x) or absf(p.x - 250.0) < 220.0 or absf(p.x - (sz.x - 250.0)) < 220.0:
					continue
				var h := r.randf_range(300, 540)
				if r.randf() < 0.6:
					Props.tree_mangrove(ci, p + Vector2(0, 8), h, r, leaf)
				else:
					Props.tree_broad(ci, p + Vector2(0, 6), h, r, leaf)
			for p in _spots(ground_surfs, 70.0, 160.0, r):
				if not _in_water(p.x):
					Props.bush(ci, p + Vector2(0, 4), r.randf_range(50, 90), r, leaf)
			# Breathing roots poking out of the mud near the river
			for p in _spots(ground_surfs, 12.0, 30.0, r):
				if water != Vector3.ZERO and p.x > water.x - 250.0 and p.x < water.y + 250.0:
					ci.draw_line(p + Vector2(0, 4), p + Vector2(r.randf_range(-2, 2), -r.randf_range(8, 22)), Color(0.3, 0.22, 0.15), 2.5)
		"ruins":
			for gx in [880.0, sz.x - 880.0]:
				_arch(ci, Vector2(gx - 140.0, surface_y(gx - 140.0, -INF, true)), 300.0, 330.0)
			Props.tree_broad(ci, Vector2(150, surface_y(150, -INF, true) + 6), 900.0, r, leaf)
			Props.tree_broad(ci, Vector2(sz.x - 150, surface_y(sz.x - 150, -INF, true) + 6), 900.0, r, leaf)
			for p in _spots(ground_surfs, 220.0, 420.0, r):
				if absf(p.x - sz.x * 0.5) > 650.0 and r.randf() < 0.5:
					Props.tree_dead(ci, p + Vector2(0, 4), r.randf_range(160, 260), r, Color(0.2, 0.16, 0.15))
			for p in _spots(ground_surfs, 120.0, 260.0, r):
				Props.rock(ci, p + Vector2(0, 6), r.randf_range(30, 60), r, Color(0.45, 0.3, 0.24))
			for p in _spots(ground_surfs, 90.0, 200.0, r):
				Props.bush(ci, p + Vector2(0, 4), r.randf_range(40, 70), r, leaf)
			# Vines hanging from stone ledges
			for e in surfs:
				if e[2] == "platform":
					var x: float = e[0].x + 20.0
					while x < e[1].x - 20.0:
						if r.randf() < 0.35:
							var len := r.randf_range(30, 110)
							var top := Vector2(x, e[0].y + 38.0)
							ci.draw_polyline(Props.curve(top, top + Vector2(8, len * 0.5), top + Vector2(-3, len), 6), Color(0.2, 0.32, 0.16), 2.5)
							for k in 4:
								ci.draw_circle(top + Vector2(r.randf_range(-5, 5), len * (k + 1) / 5.0), 3.5, Color(0.25, 0.4, 0.18))
						x += 24.0
		"factory":
			for f in furnaces:
				_furnace(ci, f)
			for p in _spots(ground_surfs, 260.0, 520.0, r):
				if absf(p.x - furnaces[0].x) < 250.0 or absf(p.x - furnaces[1].x) < 250.0:
					continue
				var n := r.randi_range(1, 3)
				var bc: Color = [Color(0.25, 0.4, 0.6), Color(0.7, 0.28, 0.18), Color(0.35, 0.45, 0.3)][r.randi() % 3]
				for k in n:
					Props.barrel(ci, p + Vector2(k * 28.0 - n * 14.0, 2), bc)
			# Chains hanging from the roof beams
			for k in 6:
				var cx := 300.0 + k * (sz.x - 600.0) / 5.0 + r.randf_range(-60, 60)
				var len2 := r.randf_range(200, 420)
				var y := 0.0
				while y < len2:
					ci.draw_arc(Vector2(cx, y), 5.0, 0, TAU, 8, Color(0.25, 0.24, 0.26), 2.5)
					y += 9.0
				ci.draw_polyline(PackedVector2Array([Vector2(cx, len2), Vector2(cx, len2 + 14), Vector2(cx + 10, len2 + 22), Vector2(cx + 14, len2 + 12)]), Color(0.3, 0.28, 0.3), 4.0)
			# Vertical pipes on the walls
			for x in [40.0, 70.0, sz.x - 40.0, sz.x - 70.0]:
				ci.draw_line(Vector2(x, 0), Vector2(x, gy), Color(0.35, 0.3, 0.3), 14.0)
				for k in 8:
					ci.draw_rect(Rect2(x - 10, k * 220.0, 20, 10), Color(0.25, 0.22, 0.22))
		"snow":
			for p in _spots(ground_surfs, 160.0, 320.0, r):
				Props.tree_pine(ci, p + Vector2(0, 6), r.randf_range(260, 460), r, leaf, true)
			for p in _spots(ground_surfs, 140.0, 300.0, r):
				_snow_bush(ci, p + Vector2(0, 4), r.randf_range(50, 90), r)
			for p in _spots(ground_surfs, 400.0, 700.0, r):
				_fence(ci, p, r.randf_range(90, 160))
		"city":
			for p in _spots(ground_surfs, 380.0, 460.0, r):
				Props.lamp(ci, p, 150.0, Color(1, 0.82, 0.5))
			for e in surfs:
				if e[2] != "building":
					continue
				var a: Vector2 = e[0]
				var b: Vector2 = e[1]
				# Rooftop details: water tower or antenna and a billboard.
				if b.x - a.x > 300.0 and r.randf() < 0.7:
					_water_tower(ci, Vector2(lerpf(a.x, b.x, r.randf_range(0.2, 0.8)), a.y))
				ci.draw_line(Vector2(a.x + 30, a.y), Vector2(a.x + 30, a.y - 120), Color(0.15, 0.13, 0.18), 3.0)
				ci.draw_line(Vector2(a.x + 20, a.y - 90), Vector2(a.x + 40, a.y - 90), Color(0.15, 0.13, 0.18), 2.0)
			for p in _spots(ground_surfs, 300.0, 500.0, r):
				_street_tree(ci, p, r, leaf)

## Evenly-ish spread points along surfaces.
func _spots(edges: Array, smin: float, smax: float, r: RandomNumberGenerator) -> Array:
	var out := []
	for e in edges:
		var a: Vector2 = e[0]
		var b: Vector2 = e[1]
		var x := a.x + r.randf_range(10, smin)
		while x < b.x - 10.0:
			if x > 20.0 and x < sz.x - 20.0:
				out.append(Vector2(x, lerpf(a.y, b.y, (x - a.x) / (b.x - a.x))))
			x += r.randf_range(smin, smax)
	return out

## Wooden stilts under low platforms (down to the ground below).
func _stilts(ci: CanvasItem, col: Color) -> void:
	for s in map["solids"]:
		if s["kind"] != "platform":
			continue
		var pr := Rect2(s["poly"][0], s["poly"][2] - s["poly"][0])
		for x in [pr.position.x + 18.0, pr.end.x - 18.0]:
			var g := surface_y(x, pr.end.y + 1.0)
			if g - pr.end.y < 420.0:
				ci.draw_line(Vector2(x, pr.end.y), Vector2(x, g + 10.0), col, 9.0)
				ci.draw_line(Vector2(x - 2, pr.end.y), Vector2(x - 2, g + 10.0), col.lightened(0.15), 2.0)
				ci.draw_line(Vector2(x, pr.end.y + 20.0), Vector2(x + (20.0 if x < pr.get_center().x else -20.0), pr.end.y + 2.0), col, 5.0)

func _arch(ci: CanvasItem, base: Vector2, w: float, h: float) -> void:
	var c := Color(0.42, 0.25, 0.2)
	var d := c.darkened(0.3)
	ci.draw_rect(Rect2(base.x, base.y - h, 50, h), c)
	ci.draw_rect(Rect2(base.x + w - 50, base.y - h * 0.62, 50, h * 0.62), c)
	ci.draw_arc(Vector2(base.x + w * 0.5, base.y - h + 40), w * 0.5 - 25, PI, PI * 1.62, 16, c, 50.0)
	for k in int(h / 22.0):
		ci.draw_line(Vector2(base.x, base.y - k * 22.0), Vector2(base.x + 50, base.y - k * 22.0), d, 1.5)
	ci.draw_rect(Rect2(base.x - 8, base.y - h - 20, 66, 18), c.lightened(0.08))
	ci.draw_rect(Rect2(base.x + w - 60, base.y - h * 0.62 - 12, 70, 14), d)

func _furnace(ci: CanvasItem, base: Vector2) -> void:
	var w := 220.0
	var h := 260.0
	var body := Color(0.26, 0.23, 0.24)
	ci.draw_rect(Rect2(base.x - w * 0.5, base.y - h, w, h), body)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(base.x - w * 0.5, base.y - h), Vector2(base.x - w * 0.25, base.y - h - 70),
		Vector2(base.x + w * 0.25, base.y - h - 70), Vector2(base.x + w * 0.5, base.y - h)]), body.darkened(0.15))
	ci.draw_rect(Rect2(base.x - 24, base.y - h - 360, 48, 300), body.darkened(0.1))
	for k in 5:
		ci.draw_rect(Rect2(base.x - w * 0.5, base.y - h + k * 52.0, w, 4), body.darkened(0.3))
	ci.draw_rect(Rect2(base.x - 60, base.y - 110, 120, 80), Color(0.12, 0.08, 0.07))

func _snow_bush(ci: CanvasItem, base: Vector2, w: float, r: RandomNumberGenerator) -> void:
	for k in 3:
		Props.blob(ci, base + Vector2(lerpf(-w * 0.3, w * 0.3, k / 2.0), -w * 0.18), w * 0.28, Color(0.2, 0.32, 0.28), r, 10.0, 0.8)
	for k in 3:
		Props.blob(ci, base + Vector2(lerpf(-w * 0.3, w * 0.3, k / 2.0), -w * 0.3), w * 0.2, Color(0.95, 0.97, 1.0), r, 8.0, 0.6)

func _fence(ci: CanvasItem, base: Vector2, w: float) -> void:
	var c := Color(0.4, 0.3, 0.24)
	var n := int(w / 30.0)
	for i in n + 1:
		var x := base.x + i * 30.0
		ci.draw_line(Vector2(x, base.y + 4), Vector2(x, base.y - 40), c, 5.0)
		ci.draw_circle(Vector2(x, base.y - 42), 3.5, Color(0.96, 0.97, 1.0))
	ci.draw_line(Vector2(base.x, base.y - 30), Vector2(base.x + n * 30.0, base.y - 30), c, 4.0)
	ci.draw_line(Vector2(base.x, base.y - 14), Vector2(base.x + n * 30.0, base.y - 14), c, 4.0)
	ci.draw_line(Vector2(base.x, base.y - 33), Vector2(base.x + n * 30.0, base.y - 33), Color(0.96, 0.97, 1.0), 2.0)

func _water_tower(ci: CanvasItem, base: Vector2) -> void:
	var c := Color(0.32, 0.22, 0.2)
	for x in [-26.0, 26.0]:
		ci.draw_line(base + Vector2(x, 0), base + Vector2(x * 0.8, -50), c, 4.0)
	ci.draw_line(base + Vector2(-26, -10), base + Vector2(26, -40), c, 2.0)
	ci.draw_line(base + Vector2(26, -10), base + Vector2(-26, -40), c, 2.0)
	ci.draw_rect(Rect2(base.x - 34, base.y - 130, 68, 80), Color(0.45, 0.3, 0.24))
	for k in 4:
		ci.draw_line(base + Vector2(-34, -120 + k * 22.0), base + Vector2(34, -120 + k * 22.0), c, 2.0)
	ci.draw_colored_polygon(PackedVector2Array([base + Vector2(-38, -130), base + Vector2(0, -160), base + Vector2(38, -130)]), c)

func _street_tree(ci: CanvasItem, base: Vector2, r: RandomNumberGenerator, leaf: Dictionary) -> void:
	ci.draw_rect(Rect2(base.x - 24, base.y - 16, 48, 16), Color(0.4, 0.38, 0.4))
	Props.tree_broad(ci, base + Vector2(0, -14), r.randf_range(170, 230), r, leaf)

# ================================================================ solids

func _paint_solids(ci: CanvasItem) -> void:
	var r := _rng(51)
	for s in map["solids"]:
		var poly: PackedVector2Array = s["poly"]
		var rect := Rect2(poly[0], poly[2] - poly[0]) if poly.size() == 4 else Rect2()
		match str(s["kind"]):
			"ground":
				_ground(ci, poly, r)
			"platform":
				_platform(ci, rect, r)
			"wall":
				ci.draw_colored_polygon(poly, (pal["g_deep"] as Color).darkened(0.3))
			"rock":
				_rock_block(ci, rect, r)
			"crate":
				_crate(ci, rect, r)
			"building":
				_building(ci, rect, r)
			"log":
				_log(ci, rect, r)
			"temple":
				_temple(ci, rect, r)
			"pillar":
				_pillar(ci, rect, r)
			_:
				ci.draw_colored_polygon(poly, pal["stone"])

func _ground(ci: CanvasItem, poly: PackedVector2Array, r: RandomNumberGenerator) -> void:
	var top := gy
	Props.grad_poly(ci, poly, top, pal["g_top"], top + 520.0, pal["g_deep"])
	# Strata and stones under the surface
	var deep: Color = pal["g_deep"]
	for d in [55.0, 130.0, 240.0]:
		var line := PackedVector2Array()
		var x := 0.0
		while x <= sz.x:
			var sy := surface_y(x, -INF, true)
			if sy < INF:
				line.append(Vector2(x, sy + d + sin(x * 0.01 + d) * 10.0 + sin(x * 0.037) * 5.0))
			x += 30.0
		if line.size() > 1:
			ci.draw_polyline(line, Color(deep.r, deep.g, deep.b, 0.35), 3.0)
	if style == "city" or style == "factory":
		# Paved: cracks and patches instead of stones
		for i in int(sz.x / 160.0):
			var cx := r.randf_range(0, sz.x)
			var cy := surface_y(cx, -INF, true)
			if cy == INF:
				continue
			var c0 := Vector2(cx, cy + r.randf_range(30, 260))
			ci.draw_polyline(PackedVector2Array([c0, c0 + Vector2(14, 6), c0 + Vector2(22, 2), c0 + Vector2(36, 9)]), Color(0, 0, 0, 0.3), 2.0)
			if r.randf() < 0.3:
				ci.draw_rect(Rect2(c0 + Vector2(40, 20), Vector2(r.randf_range(40, 90), r.randf_range(20, 40))), Color(0, 0, 0, 0.1))
		for e in ground_surfs:
			_surface(ci, e[0], e[1], r, 0)
		return
	for i in int(sz.x / 28.0):
		var x2 := r.randf_range(0, sz.x)
		var sy2 := surface_y(x2, -INF, true)
		if sy2 == INF:
			continue
		var p := Vector2(x2, sy2 + r.randf_range(35, 380))
		var sc: Color = (pal["stone"] as Color).lerp(deep, clampf((p.y - sy2) / 400.0, 0.0, 0.8))
		ci.draw_colored_polygon(Props.ellipse(p, r.randf_range(5, 14), r.randf_range(3, 8), 10), sc)
		ci.draw_colored_polygon(Props.ellipse(p + Vector2(-1.5, -1.5), r.randf_range(2, 5), r.randf_range(1, 3), 8), sc.lightened(0.15))
	for e in ground_surfs:
		_surface(ci, e[0], e[1], r, 0)

## The top skin of a surface: grass, snow, curb... depth = how much material to draw down.
func _surface(ci: CanvasItem, a: Vector2, b: Vector2, r: RandomNumberGenerator, kind: int) -> void:
	var n := (b - a).normalized()
	var down := Vector2(0, 1)
	match style:
		"snow":
			var cap := PackedVector2Array()
			var steps := maxi(2, int((b.x - a.x) / 24.0))
			for i in steps + 1:
				var p := a.lerp(b, float(i) / steps)
				cap.append(p + Vector2(0, -4.0 - r.randf_range(0, 4)))
			for i in range(steps, -1, -1):
				var p := a.lerp(b, float(i) / steps)
				cap.append(p + down * (20.0 + r.randf_range(0, 8)))
			ci.draw_colored_polygon(cap, Color(0.97, 0.98, 1.0))
			ci.draw_line(a + down * 22.0, b + down * 22.0, Color(0.7, 0.8, 0.93, 0.8), 4.0)
			ci.draw_line(a + Vector2(0, -3), b + Vector2(0, -3), Color(1, 1, 1), 2.0)
		"city":
			ci.draw_colored_polygon(PackedVector2Array([a, b, b + down * 18.0, a + down * 18.0]), Color(0.55, 0.54, 0.56))
			ci.draw_line(a + down * 18.0, b + down * 18.0, Color(0.3, 0.3, 0.33), 3.0)
			ci.draw_line(a, b, Color(0.7, 0.7, 0.72), 2.0)
			var x := a.x + 40.0
			while x < b.x - 40.0:
				ci.draw_line(Vector2(x, a.y + 60), Vector2(x + 60, a.y + 60), Color(0.95, 0.8, 0.3), 5.0)
				ci.draw_line(Vector2(x - 20, a.y + 1), Vector2(x - 20, a.y + 17), Color(0.45, 0.45, 0.48), 2.0)
				x += 140.0
		"factory":
			ci.draw_colored_polygon(PackedVector2Array([a, b, b + down * 14.0, a + down * 14.0]), Color(0.5, 0.5, 0.52))
			ci.draw_line(a, b, Color(0.68, 0.68, 0.7), 2.0)
			var x2 := a.x + 20.0
			while x2 < b.x - 20.0:
				ci.draw_line(Vector2(x2, a.y + 2), Vector2(x2, a.y + 60), Color(0.25, 0.25, 0.27, 0.6), 2.0)
				x2 += 120.0
		_:
			var mud: Color = pal["mud"]
			ci.draw_colored_polygon(PackedVector2Array([a, b, b + down * 22.0, a + down * 22.0]), mud)
			var gc: Array = pal["grass"]
			ci.draw_line(a + down * 3.0, b + down * 3.0, gc[0], 8.0)
			ci.draw_line(a + down * 1.0, b + down * 1.0, gc[1], 3.0)
			var len := a.distance_to(b)
			var d := 4.0
			while d < len - 4.0:
				var p := a + n * d
				if not _in_water(p.x):
					Props.tuft(ci, p, r.randf_range(9, 18), r, gc)
					if style == "mangrove" and r.randf() < 0.06:
						Props.flowers(ci, p, r, [Color(1, 0.85, 0.3), Color(0.95, 0.45, 0.55), Color(1, 1, 1)][r.randi() % 3])
				d += r.randf_range(9, 20)

func _platform(ci: CanvasItem, pr: Rect2, r: RandomNumberGenerator) -> void:
	match style:
		"ruins":
			var c := Color(0.52, 0.45, 0.39)
			ci.draw_rect(pr, c)
			Props.grad_rect(ci, Rect2(pr.position.x, pr.position.y + pr.size.y * 0.5, pr.size.x, pr.size.y * 0.5), c, c.darkened(0.3))
			ci.draw_rect(Rect2(pr.position.x, pr.position.y + pr.size.y - 9, pr.size.x, 9), Color(0.6, 0.32, 0.22))
			var x := pr.position.x
			while x < pr.end.x - 1.0:
				var w := r.randf_range(70, 130)
				ci.draw_line(Vector2(x, pr.position.y), Vector2(x, pr.end.y - 9), c.darkened(0.35), 2.0)
				if r.randf() < 0.4:
					ci.draw_polyline(PackedVector2Array([Vector2(x + w * 0.3, pr.position.y + 4), Vector2(x + w * 0.4, pr.position.y + 14), Vector2(x + w * 0.35, pr.position.y + 24)]), c.darkened(0.4), 1.5)
				x += w
			for i in int(pr.size.x / 40.0):
				var mx := pr.position.x + r.randf_range(0, pr.size.x)
				Props.blob(ci, Vector2(mx, pr.position.y + 2), r.randf_range(6, 14), Color(0.27, 0.4, 0.2), r, 7.0, 0.45)
			ci.draw_line(pr.position, Vector2(pr.end.x, pr.position.y), c.lightened(0.2), 2.0)
			ci.draw_rect(pr, Color(0.12, 0.09, 0.09), false, 2.0)
		"factory":
			var steel := Color(0.36, 0.38, 0.42)
			# Railing (decorative)
			var rx := pr.position.x + 10.0
			while rx <= pr.end.x - 10.0:
				ci.draw_line(Vector2(rx, pr.position.y), Vector2(rx, pr.position.y - 26), Color(0.3, 0.32, 0.35), 3.0)
				rx += 50.0
			ci.draw_line(pr.position + Vector2(8, -26), Vector2(pr.end.x - 8, pr.position.y - 26), Color(0.3, 0.32, 0.35), 3.0)
			ci.draw_line(pr.position + Vector2(8, -13), Vector2(pr.end.x - 8, pr.position.y - 13), Color(0.3, 0.32, 0.35), 2.0)
			ci.draw_rect(pr, steel.darkened(0.3))
			var gx := pr.position.x + 4.0
			while gx < pr.end.x - 4.0:
				ci.draw_line(Vector2(gx, pr.position.y + 7), Vector2(gx + 8, pr.end.y - 3), steel.lightened(0.1), 1.5)
				gx += 8.0
			ci.draw_rect(Rect2(pr.position.x, pr.position.y, pr.size.x, 7), steel)
			var sx := pr.position.x
			var on := true
			while sx < pr.end.x:
				var sw := minf(18.0, pr.end.x - sx)
				ci.draw_colored_polygon(PackedVector2Array([Vector2(sx, pr.end.y - 6), Vector2(sx + sw, pr.end.y - 6), Vector2(sx + sw, pr.end.y), Vector2(sx, pr.end.y)]),
					Color(0.95, 0.75, 0.1) if on else Color(0.12, 0.12, 0.13))
				on = not on
				sx += 18.0
			ci.draw_rect(pr, Color(0.1, 0.1, 0.12), false, 2.0)
			# Truss under the walkway
			var tx := pr.position.x
			while tx < pr.end.x - 40.0:
				ci.draw_line(Vector2(tx, pr.end.y), Vector2(tx + 20, pr.end.y + 16), steel.darkened(0.2), 3.0)
				ci.draw_line(Vector2(tx + 20, pr.end.y + 16), Vector2(tx + 40, pr.end.y), steel.darkened(0.2), 3.0)
				tx += 40.0
			ci.draw_line(Vector2(pr.position.x, pr.end.y + 16), Vector2(pr.end.x, pr.end.y + 16), steel.darkened(0.2), 3.0)
		"city":
			var beam := Color(0.42, 0.44, 0.5)
			ci.draw_rect(pr, beam.darkened(0.25))
			ci.draw_rect(Rect2(pr.position.x, pr.position.y, pr.size.x, 7), beam)
			ci.draw_rect(Rect2(pr.position.x, pr.end.y - 7, pr.size.x, 7), beam.darkened(0.1))
			var bx := pr.position.x + 14.0
			while bx < pr.end.x - 10.0:
				ci.draw_circle(Vector2(bx, pr.position.y + 3.5), 1.8, beam.lightened(0.3))
				ci.draw_circle(Vector2(bx, pr.end.y - 3.5), 1.8, beam.lightened(0.2))
				ci.draw_line(Vector2(bx + 10, pr.position.y + 8), Vector2(bx + 30, pr.end.y - 8), beam.darkened(0.4), 2.0)
				if r.randf() < 0.25:
					ci.draw_line(Vector2(bx + 4, pr.end.y), Vector2(bx + 2, pr.end.y + r.randf_range(8, 20)), Color(0.55, 0.3, 0.2, 0.6), 3.0)
				bx += 40.0
			ci.draw_rect(pr, Color(0.1, 0.1, 0.13), false, 2.0)
		_:
			# Wooden planks (mangrove boardwalks and snowy decks)
			var wood := Color(0.55, 0.37, 0.21) if style == "mangrove" else Color(0.46, 0.32, 0.22)
			ci.draw_rect(pr, wood.darkened(0.35))
			var px := pr.position.x
			while px < pr.end.x - 1.0:
				var w := minf(r.randf_range(26, 34), pr.end.x - px)
				var pc := wood.lerp(wood.darkened(0.2), r.randf())
				ci.draw_rect(Rect2(px + 1, pr.position.y + 1, w - 2, pr.size.y - 5), pc)
				ci.draw_line(Vector2(px + 3, pr.position.y + 3), Vector2(px + w - 3, pr.position.y + 3), pc.lightened(0.2), 1.5)
				ci.draw_line(Vector2(px + w * 0.4, pr.position.y + 8), Vector2(px + w * 0.6, pr.position.y + 16), pc.darkened(0.25), 1.0)
				ci.draw_circle(Vector2(px + 5, pr.position.y + 6), 1.3, Color(0.2, 0.2, 0.2))
				ci.draw_circle(Vector2(px + w - 5, pr.position.y + 6), 1.3, Color(0.2, 0.2, 0.2))
				px += w
			ci.draw_rect(Rect2(pr.position.x, pr.end.y - 6, pr.size.x, 6), wood.darkened(0.45))
			ci.draw_rect(pr, Color(0.15, 0.1, 0.06), false, 2.0)
			if style == "snow":
				_surface(ci, pr.position, Vector2(pr.end.x, pr.position.y), r, 1)
				var ix := pr.position.x + 10.0
				while ix < pr.end.x - 10.0:
					if r.randf() < 0.55:
						var il := r.randf_range(8, 26)
						ci.draw_colored_polygon(PackedVector2Array([Vector2(ix - 4, pr.end.y), Vector2(ix + 4, pr.end.y), Vector2(ix, pr.end.y + il)]), Color(0.85, 0.93, 1.0, 0.9))
					ix += r.randf_range(14, 30)
			else:
				# Rope lashing and a little hanging moss
				for x in [pr.position.x + 14.0, pr.end.x - 14.0]:
					ci.draw_line(Vector2(x - 4, pr.position.y), Vector2(x + 4, pr.end.y), Color(0.82, 0.72, 0.5), 3.0)
					ci.draw_line(Vector2(x + 4, pr.position.y), Vector2(x - 4, pr.end.y), Color(0.82, 0.72, 0.5), 3.0)
				var mx := pr.position.x + 30.0
				while mx < pr.end.x - 30.0:
					if r.randf() < 0.3:
						var ml := r.randf_range(10, 34)
						ci.draw_polyline(Props.curve(Vector2(mx, pr.end.y), Vector2(mx + 5, pr.end.y + ml * 0.5), Vector2(mx - 2, pr.end.y + ml), 5), Color(0.3, 0.45, 0.2), 3.0)
					mx += 26.0

func _rock_block(ci: CanvasItem, pr: Rect2, r: RandomNumberGenerator) -> void:
	match style:
		"snow":
			# Ice boulder: crystal facets
			var c := Color(0.62, 0.8, 0.94)
			ci.draw_colored_polygon(_rounded(pr, 12.0), c)
			var mid := pr.get_center() + Vector2(-pr.size.x * 0.1, -pr.size.y * 0.1)
			ci.draw_colored_polygon(PackedVector2Array([pr.position + Vector2(6, 6), Vector2(pr.end.x - 10, pr.position.y + 4), mid]), c.lightened(0.35))
			ci.draw_colored_polygon(PackedVector2Array([Vector2(pr.end.x - 4, pr.position.y + 10), pr.end - Vector2(6, 6), mid]), c.darkened(0.12))
			ci.draw_colored_polygon(PackedVector2Array([pr.end - Vector2(8, 4), Vector2(pr.position.x + 6, pr.end.y - 4), mid]), c.darkened(0.25))
			ci.draw_line(mid, pr.position + Vector2(pr.size.x * 0.2, pr.size.y), Color(1, 1, 1, 0.5), 2.0)
			_surface(ci, pr.position + Vector2(6, 2), Vector2(pr.end.x - 6, pr.position.y + 2), r, 1)
		"city":
			# Rooftop machinery: AC unit or stair housing
			var c2 := Color(0.6, 0.6, 0.64)
			ci.draw_rect(pr, c2)
			ci.draw_rect(Rect2(pr.position.x, pr.position.y, pr.size.x, 6), c2.lightened(0.15))
			if pr.size.x < 90.0:
				ci.draw_circle(pr.get_center(), minf(pr.size.x, pr.size.y) * 0.32, c2.darkened(0.35))
				for k in 3:
					ci.draw_line(pr.get_center(), pr.get_center() + Vector2.from_angle(k * TAU / 3.0) * minf(pr.size.x, pr.size.y) * 0.3, c2.darkened(0.1), 3.0)
			else:
				for k in int(pr.size.y / 10.0) - 1:
					ci.draw_line(Vector2(pr.position.x + 10, pr.position.y + 12 + k * 10.0), Vector2(pr.end.x - 10, pr.position.y + 12 + k * 10.0), c2.darkened(0.25), 2.0)
			ci.draw_rect(pr, Color(0.15, 0.15, 0.18), false, 2.0)
		_:
			var c3: Color = pal["stone"]
			ci.draw_colored_polygon(_rounded(pr, 14.0), c3)
			ci.draw_colored_polygon(_rounded(Rect2(pr.position + Vector2(6, 4), pr.size * Vector2(0.55, 0.4)), 10.0), c3.lightened(0.15))
			Props.blob(ci, pr.position + Vector2(pr.size.x * 0.5, 4), pr.size.x * 0.4, Color(0.3, 0.45, 0.22), r, 8.0, 0.25)

func _rounded(pr: Rect2, rad: float) -> PackedVector2Array:
	return Shapes.rrect(pr, rad)

func _crate(ci: CanvasItem, pr: Rect2, r: RandomNumberGenerator) -> void:
	var cols := [Color(0.75, 0.38, 0.16), Color(0.2, 0.42, 0.62), Color(0.35, 0.5, 0.3)]
	var c: Color = cols[int(pr.position.x / 10.0) % cols.size()]
	ci.draw_rect(pr, c)
	var x := pr.position.x + 6.0
	while x < pr.end.x - 4.0:
		ci.draw_line(Vector2(x, pr.position.y + 6), Vector2(x, pr.end.y - 6), c.darkened(0.25), 3.0)
		x += 10.0
	ci.draw_rect(Rect2(pr.position.x, pr.position.y, pr.size.x, 6), c.darkened(0.35))
	ci.draw_rect(Rect2(pr.position.x, pr.end.y - 6, pr.size.x, 6), c.darkened(0.35))
	ci.draw_rect(Rect2(pr.position.x + pr.size.x * 0.2, pr.position.y + pr.size.y * 0.35, pr.size.x * 0.6, 12), Color(0.95, 0.92, 0.85, 0.8))
	ci.draw_rect(pr, Color(0.1, 0.08, 0.06), false, 2.0)

func _building(ci: CanvasItem, pr: Rect2, r: RandomNumberGenerator) -> void:
	var looks := [Color(0.42, 0.24, 0.22), Color(0.36, 0.36, 0.42), Color(0.26, 0.32, 0.42)]
	var c: Color = looks[int(pr.position.x * 0.37 + pr.size.y * 1.3) % looks.size()]
	Props.grad_rect(ci, pr, c, c.darkened(0.35))
	# Brick texture for brick buildings
	if c.r > c.b:
		var by := pr.position.y + 16.0
		var row := 0
		while by < pr.end.y:
			ci.draw_line(Vector2(pr.position.x, by), Vector2(pr.end.x, by), c.darkened(0.2), 1.0)
			by += 14.0
			row += 1
	var wy := pr.position.y + 42.0
	var lr := _rng(int(pr.position.x) + 7)
	while wy < pr.end.y - 70.0:
		var wx := pr.position.x + 34.0
		while wx < pr.end.x - 60.0:
			var lit := lr.randf() < 0.45
			var wr := Rect2(wx, wy, 34, 46)
			ci.draw_rect(wr.grow(3), c.darkened(0.45))
			ci.draw_rect(wr, Color(1, 0.82, 0.5) if lit else Color(0.16, 0.18, 0.26))
			if lit:
				ci.draw_rect(Rect2(wr.position, Vector2(wr.size.x, 8)), Color(0.85, 0.6, 0.35))
			else:
				ci.draw_line(wr.position + Vector2(4, 40), wr.position + Vector2(28, 6), Color(1, 1, 1, 0.12), 3.0)
			ci.draw_line(Vector2(wr.get_center().x, wr.position.y), Vector2(wr.get_center().x, wr.end.y), c.darkened(0.45), 2.0)
			ci.draw_rect(Rect2(wr.position.x - 4, wr.end.y + 3, wr.size.x + 8, 4), c.lightened(0.15))
			wx += 66.0
		wy += 86.0
	# Parapet
	ci.draw_rect(Rect2(pr.position.x - 6, pr.position.y, pr.size.x + 12, 12), c.lightened(0.12))
	ci.draw_rect(Rect2(pr.position.x - 6, pr.position.y + 12, pr.size.x + 12, 4), c.darkened(0.5))
	ci.draw_rect(pr, Color(0.08, 0.07, 0.1), false, 2.0)

func _log(ci: CanvasItem, pr: Rect2, r: RandomNumberGenerator) -> void:
	var bark := Color(0.38, 0.26, 0.16)
	ci.draw_colored_polygon(_rounded(pr, pr.size.y * 0.45), bark)
	for k in 4:
		var y := pr.position.y + 10.0 + k * (pr.size.y - 20.0) / 3.0
		ci.draw_polyline(PackedVector2Array([Vector2(pr.position.x + 20, y), Vector2(pr.position.x + 70, y + 3), Vector2(pr.position.x + 120, y - 2), Vector2(pr.end.x - 30, y + 2)]), bark.darkened(0.3), 2.0)
	var ec := Vector2(pr.end.x - pr.size.y * 0.42, pr.get_center().y)
	ci.draw_colored_polygon(Props.ellipse(ec, pr.size.y * 0.3, pr.size.y * 0.46, 18), Color(0.72, 0.55, 0.34))
	for k in 3:
		ci.draw_arc(ec, pr.size.y * (0.08 + k * 0.08), 0, TAU, 14, Color(0.55, 0.38, 0.22), 1.5)
	Props.blob(ci, Vector2(pr.position.x + pr.size.x * 0.4, pr.position.y + 3), pr.size.x * 0.28, Color(0.3, 0.48, 0.2), r, 9.0, 0.22)
	for k in 3:
		var m := Vector2(pr.position.x + 30 + k * 22, pr.end.y - 6)
		ci.draw_rect(Rect2(m.x - 1.5, m.y - 8, 3, 8), Color(0.9, 0.85, 0.75))
		ci.draw_colored_polygon(Props.ellipse(m + Vector2(0, -9), 6, 4, 10), Color(0.85, 0.35, 0.2))

func _temple(ci: CanvasItem, pr: Rect2, r: RandomNumberGenerator) -> void:
	var brick := Color(0.66, 0.35, 0.23)
	Props.grad_rect(ci, pr, brick, brick.darkened(0.35))
	var by := pr.position.y + 14.0
	var row := 0
	while by < pr.end.y:
		ci.draw_line(Vector2(pr.position.x, by), Vector2(pr.end.x, by), brick.darkened(0.3), 1.5)
		var bx := pr.position.x + (0.0 if row % 2 == 0 else 20.0)
		while bx < pr.end.x:
			ci.draw_line(Vector2(bx, by - 14), Vector2(bx, by), brick.darkened(0.3), 1.2)
			bx += 40.0
		by += 14.0
		row += 1
	# Terracotta plaques frieze
	var fy := pr.position.y + 34.0
	ci.draw_rect(Rect2(pr.position.x, fy, pr.size.x, 52), brick.lightened(0.06))
	var px := pr.position.x + 16.0
	while px < pr.end.x - 50.0:
		var plaque := Rect2(px, fy + 6, 40, 40)
		ci.draw_rect(plaque, Color(0.75, 0.42, 0.27))
		ci.draw_rect(plaque, brick.darkened(0.4), false, 2.0)
		var cc := plaque.get_center()
		for k in 6:
			ci.draw_circle(cc + Vector2.from_angle(k * TAU / 6.0) * 9.0, 5.0, Color(0.58, 0.3, 0.19))
		ci.draw_circle(cc, 5.0, Color(0.82, 0.5, 0.3))
		px += 56.0
	# Capstones and moss on top
	ci.draw_rect(Rect2(pr.position.x - 8, pr.position.y, pr.size.x + 16, 14), Color(0.55, 0.47, 0.4))
	ci.draw_line(Vector2(pr.position.x - 8, pr.position.y), Vector2(pr.end.x + 8, pr.position.y), Color(0.68, 0.6, 0.52), 2.0)
	for i in int(pr.size.x / 50.0):
		Props.blob(ci, Vector2(pr.position.x + r.randf_range(0, pr.size.x), pr.position.y + 2), r.randf_range(8, 18), Color(0.25, 0.38, 0.19), r, 7.0, 0.4)
	# Cracks
	for i in int(pr.size.x / 220.0) + 1:
		var c0 := Vector2(pr.position.x + r.randf_range(30, pr.size.x - 30), pr.position.y + 16)
		ci.draw_polyline(PackedVector2Array([c0, c0 + Vector2(8, 30), c0 + Vector2(-4, 60), c0 + Vector2(6, 95)]), brick.darkened(0.55), 2.0)
	ci.draw_rect(pr, Color(0.15, 0.08, 0.06), false, 2.0)

func _pillar(ci: CanvasItem, pr: Rect2, r: RandomNumberGenerator) -> void:
	var stone := Color(0.6, 0.53, 0.46)
	Props.grad_rect(ci, Rect2(pr.position.x, pr.position.y + 10, pr.size.x, pr.size.y - 10), stone, stone.darkened(0.3))
	for k in 4:
		var x := pr.position.x + 8.0 + k * (pr.size.x - 16.0) / 3.0
		ci.draw_line(Vector2(x, pr.position.y + 14), Vector2(x, pr.end.y - 14), stone.darkened(0.25), 2.0)
	# Broken jagged top
	ci.draw_colored_polygon(PackedVector2Array([Vector2(pr.position.x, pr.position.y + 10), Vector2(pr.position.x + pr.size.x * 0.25, pr.position.y + 2),
		Vector2(pr.position.x + pr.size.x * 0.45, pr.position.y + 8), Vector2(pr.position.x + pr.size.x * 0.7, pr.position.y),
		Vector2(pr.end.x, pr.position.y + 6), Vector2(pr.end.x, pr.position.y + 14), Vector2(pr.position.x, pr.position.y + 14)]), stone.lightened(0.1))
	ci.draw_rect(Rect2(pr.position.x - 8, pr.end.y - 16, pr.size.x + 16, 16), stone.darkened(0.15))
	Props.blob(ci, Vector2(pr.position.x + 10, pr.end.y - 30), 14.0, Color(0.25, 0.38, 0.19), r, 7.0, 1.2)

# ================================================================ animated back props

func _paint_back_anim(ci: CanvasItem) -> void:
	var t := _now()
	match style:
		"ruins":
			for i in torches.size():
				Props.torch(ci, torches[i], t, float(i) * 1.7)
		"factory":
			for f in furnaces:
				var fl := 0.8 + 0.2 * sin(t * 6.0 + f.x)
				var mouth := Rect2(f.x - 56, f.y - 106, 112, 72)
				Props.glow(ci, mouth.get_center(), 170.0 * fl, Color(1, 0.5, 0.15, 0.45), 6)
				ci.draw_rect(mouth, Color(1, 0.45 + 0.15 * fl, 0.1))
				ci.draw_rect(Rect2(mouth.position + Vector2(10, 30), Vector2(92, 36)), Color(1, 0.85, 0.4))
				for k in 6:
					var age := fmod(t * 0.9 + k / 6.0, 1.0)
					var sp: Vector2 = mouth.get_center() + Vector2(sin(k * 3.1) * 50.0 * age, -age * 120.0 + age * age * 90.0)
					ci.draw_circle(sp, 2.5 * (1.0 - age), Color(1, 0.8, 0.3, 1.0 - age))
		"city":
			# Cars driving along the street.
			var street := surface_y(sz.x * 0.5, -INF, true)
			for i in 4:
				var dir := 1.0 if i % 2 == 0 else -1.0
				var speed := 160.0 + i * 35.0
				var x := fposmod(t * speed * dir + i * 1100.0, sz.x + 600.0) - 300.0
				_car(ci, Vector2(x, street + 4.0), dir, [Color(0.75, 0.2, 0.18), Color(0.2, 0.4, 0.7), Color(0.9, 0.75, 0.2), Color(0.3, 0.3, 0.33)][i])

func _car(ci: CanvasItem, base: Vector2, dir: float, col: Color) -> void:
	var b := PackedVector2Array([base + Vector2(-48, -6), base + Vector2(-46, -22), base + Vector2(-26, -24), base + Vector2(-14, -38),
		base + Vector2(18, -38), base + Vector2(32, -24), base + Vector2(48, -20), base + Vector2(50, -6)])
	if dir < 0.0:
		for i in b.size():
			b[i] = Vector2(base.x - (b[i].x - base.x), b[i].y)
	ci.draw_colored_polygon(b, col)
	ci.draw_colored_polygon(PackedVector2Array([base + Vector2(-10 * dir, -34), base + Vector2(14 * dir, -34), base + Vector2(26 * dir, -24), base + Vector2(-20 * dir, -24)]), Color(0.55, 0.7, 0.85))
	for wx in [-28.0, 30.0]:
		ci.draw_circle(base + Vector2(wx * dir, -6), 9.0, Color(0.1, 0.1, 0.1))
		ci.draw_circle(base + Vector2(wx * dir, -6), 4.0, Color(0.6, 0.6, 0.62))
	var head := base + Vector2(48 * dir, -16)
	ci.draw_circle(head, 3.5, Color(1, 0.95, 0.7))
	ci.draw_colored_polygon(PackedVector2Array([head, head + Vector2(140 * dir, -20), head + Vector2(140 * dir, 20)]), Color(1, 0.95, 0.7, 0.12))
	ci.draw_circle(base + Vector2(-47 * dir, -14), 3.0, Color(1, 0.2, 0.15))

# ================================================================ in front of players

func _paint_front(ci: CanvasItem) -> void:
	var r := _rng(61)
	if water_poly.size() > 2:
		ci.draw_colored_polygon(water_poly, Color(0.2, 0.36, 0.32, 0.55))
		Props.grad_poly(ci, water_poly, water.z, Color(0.35, 0.55, 0.5, 0.25), water.z + 90.0, Color(0.1, 0.2, 0.18, 0.4))
	if style == "mangrove" or style == "ruins":
		var gc: Array = pal["grass"]
		for e in ground_surfs:
			for p in _spots([e], 30.0, 70.0, r):
				if not _in_water(p.x):
					Props.tuft(ci, p + Vector2(0, 3), r.randf_range(6, 11), r, gc)

func _paint_front_anim(ci: CanvasItem) -> void:
	if water_poly.size() < 3:
		return
	var t := _now()
	var x0 := water.x
	var x1 := water.y
	var line := PackedVector2Array()
	var x := x0
	while x <= x1:
		var gyx := surface_y(x, -INF, true)
		if gyx > water.z:
			line.append(Vector2(x, water.z + sin(x * 0.03 + t * 2.2) * 3.0 + sin(x * 0.011 - t * 1.3) * 2.0))
		elif line.size() > 1:
			break
		x += 12.0
	if line.size() > 1:
		ci.draw_polyline(line, Color(0.75, 0.88, 0.85, 0.85), 3.0)
		for i in 10:
			var gx := lerpf(line[0].x + 30.0, line[line.size() - 1].x - 30.0, fmod(i * 0.137 + t * 0.03, 1.0))
			ci.draw_line(Vector2(gx, water.z + 12 + (i % 3) * 14), Vector2(gx + 26, water.z + 12 + (i % 3) * 14), Color(1, 1, 1, 0.25 + 0.2 * sin(t * 2.0 + i)), 2.0)

## Weather in screen space: snow, falling leaves, embers, fireflies.
func _paint_weather(ci: CanvasItem) -> void:
	var t := _now()
	var span := Vector2(2800, 1700)
	var origin := ref - span * 0.5
	match style:
		"snow":
			for i in 130:
				var depth := 0.5 + fmod(i * 0.618, 0.5)
				var sx := fposmod(i * 97.3 + sin(t * 0.7 + i) * 30.0 - cam.x * depth, span.x)
				var sy := fposmod(i * 53.1 + t * 60.0 * depth - cam.y * depth, span.y)
				ci.draw_circle(origin + Vector2(sx, sy), 1.5 + depth * 2.2, Color(1, 1, 1, 0.55 + depth * 0.35))
		"mangrove":
			for i in 14:
				var lx := fposmod(i * 211.0 + t * 25.0 + sin(t + i) * 60.0 - cam.x, span.x)
				var ly := fposmod(i * 131.0 + t * 45.0 - cam.y, span.y)
				var p := origin + Vector2(lx, ly)
				var a := t * 2.0 + i
				ci.draw_colored_polygon(PackedVector2Array([p + Vector2(cos(a), sin(a)) * 6.0, p + Vector2(-sin(a), cos(a)) * 2.5,
					p - Vector2(cos(a), sin(a)) * 6.0, p - Vector2(-sin(a), cos(a)) * 2.5]), [Color(0.45, 0.62, 0.2), Color(0.75, 0.6, 0.2), Color(0.55, 0.4, 0.15)][i % 3])
		"factory":
			for i in 40:
				var ex := fposmod(i * 151.0 + sin(t * 1.3 + i) * 40.0 - cam.x, span.x)
				var ey := fposmod(i * 83.0 - t * 70.0 - cam.y, span.y)
				ci.draw_circle(origin + Vector2(ex, ey), 1.8, Color(1, 0.65, 0.25, 0.4 + 0.4 * sin(t * 5.0 + i)))
		"ruins":
			for i in 34:
				var fx := fposmod(i * 173.0 + sin(t * 0.4 + i) * 80.0 - cam.x, span.x)
				var fy := fposmod(i * 97.0 + cos(t * 0.5 + i * 1.3) * 60.0 - cam.y, span.y)
				var on := 0.5 + 0.5 * sin(t * 2.5 + i * 1.7)
				var fp := origin + Vector2(fx, fy)
				ci.draw_circle(fp, 7.0, Color(0.8, 1, 0.4, 0.15 * on))
				ci.draw_circle(fp, 2.2, Color(0.9, 1, 0.5, 0.9 * on))
