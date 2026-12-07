extends RefCounted
## Map data. Each map: size, solid polygons, spawn points, weapon pickup spots, colors.

const W = preload("res://scripts/game/Weapons.gd")

const NAMES := ["Outpost", "Catacomb"]

static func _rect(x: float, y: float, w: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)])

static func _pts(arr: Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in range(0, arr.size(), 2):
		p.append(Vector2(arr[i], arr[i + 1]))
	return p

## Adds a rect and its left-right mirror.
static func _sym(solids: Array, mw: float, x: float, y: float, w: float, h: float, kind: String = "platform") -> void:
	solids.append({"poly": _rect(x, y, w, h), "kind": kind})
	var mx := mw - x - w
	if absf(mx - x) > 1.0:
		solids.append({"poly": _rect(mx, y, w, h), "kind": kind})

static func _bounds(solids: Array, mw: float, mh: float) -> void:
	solids.append({"poly": _rect(-300, -400, 300, mh + 800), "kind": "wall"})
	solids.append({"poly": _rect(mw, -400, 300, mh + 800), "kind": "wall"})
	solids.append({"poly": _rect(-300, -400, mw + 600, 400), "kind": "wall"})

static func get_map(index: int) -> Dictionary:
	if index == 1:
		return _catacomb()
	return _outpost()

static func _outpost() -> Dictionary:
	var mw := 3600.0
	var mh := 2000.0
	var s := []
	_bounds(s, mw, mh)
	s.append({"kind": "ground", "poly": _pts([0, 1650, 350, 1650, 550, 1520, 850, 1520, 1050, 1680, 1400, 1680,
		1400, 1600, 1600, 1600, 1600, 1680, 2000, 1680, 2000, 1600, 2200, 1600, 2200, 1680, 2550, 1680,
		2750, 1520, 3050, 1520, 3250, 1650, 3600, 1650, 3600, 2300, 0, 2300])})
	_sym(s, mw, 250, 1250, 350, 40)
	_sym(s, mw, 800, 1100, 400, 40)
	_sym(s, mw, 1500, 1300, 600, 50)
	_sym(s, mw, 1650, 900, 300, 40)
	_sym(s, mw, 300, 750, 300, 40)
	_sym(s, mw, 900, 600, 350, 40)
	_sym(s, mw, 1550, 430, 500, 40)
	_sym(s, mw, 1180, 1380, 50, 300, "rock")
	_sym(s, mw, 600, 940, 120, 120, "rock")
	_sym(s, mw, 0, 420, 160, 40)
	var spawns := [Vector2(150, 1600), Vector2(3450, 1600), Vector2(420, 1200), Vector2(3180, 1200),
		Vector2(1000, 1050), Vector2(2600, 1050), Vector2(1800, 1250), Vector2(1800, 850),
		Vector2(450, 700), Vector2(3150, 700), Vector2(1800, 380), Vector2(1800, 1630),
		Vector2(700, 1470), Vector2(2900, 1470)]
	var pickups := [
		[Vector2(1800, 405), W.SNIPER], [Vector2(1800, 1655), W.ROCKET],
		[Vector2(425, 1225), W.AK], [Vector2(3175, 1225), W.AK],
		[Vector2(1000, 1075), W.SHOTGUN], [Vector2(2600, 1075), W.SHOTGUN],
		[Vector2(450, 725), W.UZI], [Vector2(3150, 725), W.UZI],
		[Vector2(1075, 575), W.M14], [Vector2(2525, 575), W.M14],
		[Vector2(1800, 875), W.AK],
	]
	return {"name": "Outpost", "size": Vector2(mw, mh), "solids": s, "spawns": spawns, "pickups": pickups,
		"sky_top": Color(0.42, 0.68, 0.92), "sky_bottom": Color(0.78, 0.9, 0.97),
		"ground": Color(0.45, 0.32, 0.2), "grass": Color(0.38, 0.62, 0.22),
		"platform": Color(0.4, 0.36, 0.33), "rock": Color(0.5, 0.48, 0.45),
		"far": Color(0.55, 0.68, 0.8), "near": Color(0.43, 0.58, 0.5), "dark": false}

static func _catacomb() -> Dictionary:
	var mw := 3000.0
	var mh := 2150.0
	var s := []
	_bounds(s, mw, mh)
	s.append({"kind": "ground", "poly": _pts([0, 2000, 500, 2000, 700, 1900, 1100, 1900, 1300, 2050, 1700, 2050,
		1900, 1900, 2300, 1900, 2500, 2000, 3000, 2000, 3000, 2500, 0, 2500])})
	_sym(s, mw, 0, 1550, 480, 60)
	_sym(s, mw, 800, 1600, 450, 50)
	_sym(s, mw, 1420, 1300, 160, 420, "rock")
	_sym(s, mw, 300, 1150, 450, 50)
	_sym(s, mw, 1150, 1100, 700, 50)
	_sym(s, mw, 0, 700, 400, 60)
	_sym(s, mw, 650, 820, 300, 50)
	_sym(s, mw, 1250, 650, 500, 50)
	_sym(s, mw, 900, 380, 250, 50)
	s.append({"kind": "rock", "poly": _pts([480, 0, 560, 200, 640, 0])})
	s.append({"kind": "rock", "poly": _pts([2360, 0, 2440, 200, 2520, 0])})
	s.append({"kind": "rock", "poly": _pts([1430, 0, 1500, 260, 1570, 0])})
	var spawns := [Vector2(200, 1950), Vector2(2800, 1950), Vector2(240, 1500), Vector2(2760, 1500),
		Vector2(1000, 1550), Vector2(2000, 1550), Vector2(520, 1100), Vector2(2480, 1100),
		Vector2(1500, 1050), Vector2(200, 650), Vector2(2800, 650), Vector2(1500, 600),
		Vector2(1500, 2000), Vector2(800, 770), Vector2(2200, 770)]
	var pickups := [
		[Vector2(1500, 1075), W.SNIPER], [Vector2(1500, 2025), W.ROCKET],
		[Vector2(1025, 1575), W.SHOTGUN], [Vector2(1975, 1575), W.SHOTGUN],
		[Vector2(525, 1125), W.AK], [Vector2(2475, 1125), W.AK],
		[Vector2(200, 675), W.M14], [Vector2(2800, 675), W.M14],
		[Vector2(1025, 355), W.UZI], [Vector2(1975, 355), W.UZI],
		[Vector2(1500, 625), W.AK],
	]
	return {"name": "Catacomb", "size": Vector2(mw, mh), "solids": s, "spawns": spawns, "pickups": pickups,
		"sky_top": Color(0.12, 0.1, 0.16), "sky_bottom": Color(0.25, 0.2, 0.24),
		"ground": Color(0.3, 0.25, 0.24), "grass": Color(0.55, 0.45, 0.3),
		"platform": Color(0.36, 0.32, 0.32), "rock": Color(0.42, 0.38, 0.38),
		"far": Color(0.2, 0.17, 0.22), "near": Color(0.25, 0.21, 0.25), "dark": true}
