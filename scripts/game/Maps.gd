extends RefCounted
## Map data. Each map: size, solid polygons, spawn points, gun and item pickup spots, CTF flag
## bases, colors and a background style. Maps are left-right symmetric so team modes are fair.
##
## Solid kinds: ground, platform, rock, wall, crate, building, log, temple, pillar.
## Styles (scenery, see Scenery.gd): mangrove, ruins, factory, snow, city.
## Spawns sit ~50 px above a surface, pickups ~25 px above, flags exactly on the surface.

const W = preload("res://scripts/game/Weapons.gd")

const NAMES := ["Sundarban", "Ruins", "Foundry", "Frostbite", "Skyline"]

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
	match index:
		1:
			return _ruins()
		2:
			return _foundry()
		3:
			return _frostbite()
		4:
			return _skyline()
	return _sundarban()

## Sundarban: a mangrove forest with a tidal river in the middle (players wade through it),
## plank boardwalks, a rope bridge over the river and tree houses up in the giant trees.
static func _sundarban() -> Dictionary:
	var mw := 3600.0
	var mh := 2000.0
	var s := []
	_bounds(s, mw, mh)
	s.append({"kind": "ground", "poly": _pts([0, 1600, 500, 1600, 700, 1560, 1000, 1560, 1200, 1640, 1400, 1780,
		2200, 1780, 2400, 1640, 2600, 1560, 2900, 1560, 3100, 1600, 3600, 1600, 3600, 2300, 0, 2300])})
	_sym(s, mw, 200, 1380, 400, 30)
	_sym(s, mw, 850, 1330, 330, 30)
	_sym(s, mw, 1500, 1450, 600, 28)
	_sym(s, mw, 1300, 1150, 260, 28)
	_sym(s, mw, 650, 1050, 320, 28)
	_sym(s, mw, 100, 880, 300, 28)
	_sym(s, mw, 1000, 820, 300, 28)
	_sym(s, mw, 1600, 700, 400, 28)
	_sym(s, mw, 500, 600, 260, 28)
	_sym(s, mw, 1250, 470, 260, 28)
	_sym(s, mw, 880, 1500, 200, 60, "log")
	var spawns := [Vector2(150, 1550), Vector2(3450, 1550), Vector2(400, 1330), Vector2(3200, 1330),
		Vector2(1015, 1280), Vector2(2585, 1280), Vector2(1800, 1400), Vector2(1800, 1730),
		Vector2(810, 1000), Vector2(2790, 1000), Vector2(250, 830), Vector2(3350, 830),
		Vector2(1150, 770), Vector2(2450, 770), Vector2(1800, 650), Vector2(630, 550), Vector2(2970, 550)]
	var pickups := [
		[Vector2(1800, 675), W.HEAVY], [Vector2(1800, 1755), W.ROCKET], [Vector2(1800, 1425), W.GL],
		[Vector2(400, 1355), W.AK], [Vector2(3200, 1355), W.AK],
		[Vector2(1015, 1305), W.SHOTGUN], [Vector2(2585, 1305), W.SHOTGUN],
		[Vector2(810, 1025), W.BURST], [Vector2(2790, 1025), W.BURST],
		[Vector2(1150, 795), W.M14], [Vector2(2450, 795), W.M14],
		[Vector2(630, 575), W.RAIL], [Vector2(2970, 575), W.RAIL],
		[Vector2(1430, 1125), W.FLAME], [Vector2(2170, 1125), W.FLAME],
		[Vector2(1380, 445), W.BULLPUP], [Vector2(2220, 445), W.BULLPUP],
		[Vector2(250, 855), W.UZI], [Vector2(3350, 855), W.UZI],
		# Items
		[Vector2(1500, 1755), W.MEDKIT], [Vector2(2100, 1755), W.MEDKIT],
		[Vector2(980, 1475), W.ARMOR], [Vector2(2620, 1475), W.ARMOR],
		[Vector2(1100, 1575), W.FUEL], [Vector2(2500, 1575), W.FUEL],
		[Vector2(550, 1565), W.NADE_STICKY], [Vector2(3050, 1565), W.NADE_STICKY],
		[Vector2(1550, 1425), W.NADE_TOXIC], [Vector2(2050, 1425), W.NADE_TOXIC],
		[Vector2(250, 1355), W.NADE_MINE], [Vector2(3350, 1355), W.NADE_MINE],
	]
	return {"name": "Sundarban", "size": Vector2(mw, mh), "solids": s, "spawns": spawns, "pickups": pickups,
		"flags": [Vector2(160, 1600), Vector2(3440, 1600)], "style": "mangrove",
		"water": Vector3(1200, 2400, 1700),   # x from, x to, surface y
		"sky_top": Color(0.38, 0.62, 0.86), "sky_bottom": Color(0.84, 0.9, 0.84),
		"ground": Color(0.36, 0.27, 0.18), "grass": Color(0.36, 0.58, 0.2),
		"platform": Color(0.5, 0.36, 0.22), "rock": Color(0.42, 0.3, 0.2),
		"far": Color(0.55, 0.68, 0.7), "near": Color(0.3, 0.45, 0.3), "dark": false}

## Ruins: an ancient terracotta temple at night. A stepped temple mound in the middle,
## broken pillars, stone ledges and torches.
static func _ruins() -> Dictionary:
	var mw := 3200.0
	var mh := 2000.0
	var s := []
	_bounds(s, mw, mh)
	s.append({"kind": "ground", "poly": _pts([0, 1700, 700, 1700, 850, 1780, 2350, 1780, 2500, 1700, 3200, 1700,
		3200, 2300, 0, 2300])})
	_sym(s, mw, 1100, 1600, 1000, 180, "temple")
	_sym(s, mw, 1250, 1450, 700, 150, "temple")
	_sym(s, mw, 1400, 1300, 400, 150, "temple")
	_sym(s, mw, 150, 1400, 400, 40)
	_sym(s, mw, 700, 1250, 300, 40)
	_sym(s, mw, 1450, 1050, 300, 40)
	_sym(s, mw, 300, 1000, 350, 40)
	_sym(s, mw, 900, 850, 300, 40)
	_sym(s, mw, 1350, 600, 500, 40)
	_sym(s, mw, 0, 650, 300, 40)
	_sym(s, mw, 650, 500, 250, 40)
	_sym(s, mw, 520, 1560, 60, 140, "pillar")
	_sym(s, mw, 960, 1630, 60, 150, "pillar")
	var spawns := [Vector2(150, 1650), Vector2(3050, 1650), Vector2(350, 1350), Vector2(2850, 1350),
		Vector2(850, 1200), Vector2(2350, 1200), Vector2(1600, 1250), Vector2(1600, 1000),
		Vector2(475, 950), Vector2(2725, 950), Vector2(1050, 800), Vector2(2150, 800),
		Vector2(1600, 550), Vector2(150, 600), Vector2(3050, 600), Vector2(1060, 1730), Vector2(2140, 1730)]
	var pickups := [
		[Vector2(1600, 575), W.RAIL], [Vector2(1600, 1275), W.MINIGUN], [Vector2(1600, 1025), W.GL],
		[Vector2(350, 1375), W.AK], [Vector2(2850, 1375), W.AK],
		[Vector2(850, 1225), W.SHOTGUN], [Vector2(2350, 1225), W.SHOTGUN],
		[Vector2(475, 975), W.BULLPUP], [Vector2(2725, 975), W.BULLPUP],
		[Vector2(1050, 825), W.M14], [Vector2(2150, 825), W.M14],
		[Vector2(150, 625), W.SNIPER], [Vector2(3050, 625), W.SNIPER],
		[Vector2(775, 475), W.FLAME], [Vector2(2425, 475), W.FLAME],
		[Vector2(1175, 1575), W.UZI], [Vector2(2025, 1575), W.UZI],
		[Vector2(1325, 1425), W.BURST], [Vector2(1875, 1425), W.BURST],
		# Items
		[Vector2(900, 1755), W.MEDKIT], [Vector2(2300, 1755), W.MEDKIT],
		[Vector2(550, 1535), W.ARMOR], [Vector2(2650, 1535), W.ARMOR],
		[Vector2(250, 1675), W.FUEL], [Vector2(2950, 1675), W.FUEL],
		[Vector2(1500, 1275), W.NADE_STICKY], [Vector2(1700, 1275), W.NADE_STICKY],
		[Vector2(500, 1375), W.NADE_TOXIC], [Vector2(2700, 1375), W.NADE_TOXIC],
		[Vector2(760, 1705), W.NADE_MINE], [Vector2(2440, 1705), W.NADE_MINE],
	]
	return {"name": "Ruins", "size": Vector2(mw, mh), "solids": s, "spawns": spawns, "pickups": pickups,
		"flags": [Vector2(120, 1700), Vector2(3080, 1700)], "style": "ruins",
		"sky_top": Color(0.04, 0.05, 0.13), "sky_bottom": Color(0.2, 0.16, 0.3),
		"ground": Color(0.32, 0.24, 0.2), "grass": Color(0.3, 0.38, 0.2),
		"platform": Color(0.5, 0.44, 0.38), "rock": Color(0.66, 0.36, 0.24),
		"far": Color(0.14, 0.13, 0.25), "near": Color(0.1, 0.09, 0.17), "dark": true}

## Foundry: an industrial floor with steel catwalks, crates and a sunken middle pit.
static func _foundry() -> Dictionary:
	var mw := 3400.0
	var mh := 2000.0
	var s := []
	_bounds(s, mw, mh)
	s.append({"kind": "ground", "poly": _pts([0, 1700, 1300, 1700, 1300, 1800, 2100, 1800, 2100, 1700,
		3400, 1700, 3400, 2300, 0, 2300])})
	_sym(s, mw, 200, 1400, 400, 30)
	_sym(s, mw, 800, 1250, 300, 30)
	_sym(s, mw, 1450, 1450, 500, 30)
	_sym(s, mw, 0, 1000, 350, 40)
	_sym(s, mw, 600, 850, 400, 30)
	_sym(s, mw, 1300, 1050, 300, 30)
	_sym(s, mw, 1500, 650, 400, 30)
	_sym(s, mw, 250, 550, 300, 30)
	_sym(s, mw, 650, 1610, 90, 90, "crate")
	_sym(s, mw, 1000, 1620, 80, 80, "crate")
	_sym(s, mw, 1010, 1550, 60, 70, "crate")
	var spawns := [Vector2(150, 1650), Vector2(3250, 1650), Vector2(400, 1350), Vector2(3000, 1350),
		Vector2(950, 1200), Vector2(2450, 1200), Vector2(1700, 1750), Vector2(1700, 1400),
		Vector2(175, 950), Vector2(3225, 950), Vector2(800, 800), Vector2(2600, 800),
		Vector2(1700, 600), Vector2(400, 500), Vector2(3000, 500)]
	var pickups := [
		[Vector2(1700, 625), W.HEAVY], [Vector2(1700, 1775), W.MINIGUN],
		[Vector2(400, 1375), W.BURST], [Vector2(3000, 1375), W.BURST],
		[Vector2(950, 1225), W.SHOTGUN], [Vector2(2450, 1225), W.SHOTGUN],
		[Vector2(800, 825), W.FLAME], [Vector2(2600, 825), W.FLAME],
		[Vector2(400, 525), W.M14], [Vector2(3000, 525), W.M14],
		[Vector2(1700, 1425), W.GL],
		# Items
		[Vector2(1450, 1025), W.MEDKIT], [Vector2(1950, 1025), W.MEDKIT],
		[Vector2(695, 1585), W.ARMOR], [Vector2(2705, 1585), W.ARMOR],
		[Vector2(300, 975), W.FUEL], [Vector2(3100, 975), W.FUEL],
		[Vector2(1040, 1525), W.NADE_STICKY], [Vector2(2360, 1525), W.NADE_STICKY],
		[Vector2(1500, 1775), W.NADE_TOXIC], [Vector2(1900, 1775), W.NADE_TOXIC],
		[Vector2(300, 1675), W.NADE_MINE], [Vector2(3100, 1675), W.NADE_MINE],
	]
	return {"name": "Foundry", "size": Vector2(mw, mh), "solids": s, "spawns": spawns, "pickups": pickups,
		"flags": [Vector2(110, 1700), Vector2(3290, 1700)], "style": "factory",
		"sky_top": Color(0.3, 0.26, 0.3), "sky_bottom": Color(0.78, 0.5, 0.3),
		"ground": Color(0.3, 0.3, 0.33), "grass": Color(0.9, 0.65, 0.15),
		"platform": Color(0.42, 0.45, 0.5), "rock": Color(0.5, 0.4, 0.3),
		"far": Color(0.36, 0.3, 0.32), "near": Color(0.25, 0.22, 0.25), "dark": true}

## Frostbite: a snowy base with rolling drifts, wooden decks and ice boulders.
static func _frostbite() -> Dictionary:
	var mw := 3800.0
	var mh := 2100.0
	var s := []
	_bounds(s, mw, mh)
	s.append({"kind": "ground", "poly": _pts([0, 1750, 400, 1750, 650, 1620, 900, 1620, 1150, 1780, 1500, 1780,
		1700, 1700, 2100, 1700, 2300, 1780, 2650, 1780, 2900, 1620, 3150, 1620, 3400, 1750, 3800, 1750,
		3800, 2400, 0, 2400])})
	_sym(s, mw, 200, 1350, 400, 40)
	_sym(s, mw, 1000, 1300, 350, 40)
	_sym(s, mw, 1650, 1350, 500, 40)
	_sym(s, mw, 600, 1000, 350, 40)
	_sym(s, mw, 1300, 900, 300, 40)
	_sym(s, mw, 1700, 600, 400, 40)
	_sym(s, mw, 150, 700, 300, 40)
	_sym(s, mw, 900, 550, 300, 40)
	_sym(s, mw, 1380, 1680, 100, 100, "rock")
	var spawns := [Vector2(200, 1700), Vector2(3600, 1700), Vector2(400, 1300), Vector2(3400, 1300),
		Vector2(1175, 1250), Vector2(2625, 1250), Vector2(1900, 1300), Vector2(775, 950),
		Vector2(3025, 950), Vector2(1450, 850), Vector2(2350, 850), Vector2(1900, 550),
		Vector2(300, 650), Vector2(3500, 650), Vector2(775, 1570), Vector2(3025, 1570), Vector2(1900, 1650)]
	var pickups := [
		[Vector2(1900, 575), W.RAIL], [Vector2(1900, 1675), W.ROCKET],
		[Vector2(400, 1325), W.AK], [Vector2(3400, 1325), W.AK],
		[Vector2(1175, 1275), W.SHOTGUN], [Vector2(2625, 1275), W.SHOTGUN],
		[Vector2(1050, 525), W.SNIPER], [Vector2(2750, 525), W.SNIPER],
		[Vector2(775, 975), W.BULLPUP], [Vector2(3025, 975), W.BULLPUP],
		[Vector2(1900, 1325), W.MINIGUN],
		# Items
		[Vector2(1350, 875), W.MEDKIT], [Vector2(2450, 875), W.MEDKIT],
		[Vector2(1430, 1655), W.ARMOR], [Vector2(2370, 1655), W.ARMOR],
		[Vector2(200, 675), W.FUEL], [Vector2(3600, 675), W.FUEL],
		[Vector2(850, 1595), W.NADE_STICKY], [Vector2(2950, 1595), W.NADE_STICKY],
		[Vector2(1250, 1755), W.NADE_TOXIC], [Vector2(2550, 1755), W.NADE_TOXIC],
		[Vector2(500, 1325), W.NADE_MINE], [Vector2(3300, 1325), W.NADE_MINE],
	]
	return {"name": "Frostbite", "size": Vector2(mw, mh), "solids": s, "spawns": spawns, "pickups": pickups,
		"flags": [Vector2(150, 1750), Vector2(3650, 1750)], "style": "snow",
		"sky_top": Color(0.52, 0.68, 0.85), "sky_bottom": Color(0.88, 0.93, 0.97),
		"ground": Color(0.74, 0.8, 0.88), "grass": Color(0.97, 0.98, 1.0),
		"platform": Color(0.45, 0.34, 0.26), "rock": Color(0.62, 0.78, 0.9),
		"far": Color(0.7, 0.78, 0.88), "near": Color(0.6, 0.7, 0.8), "dark": false}

## Skyline: rooftops at dusk. Two street gaps and a bridge over the middle street.
static func _skyline() -> Dictionary:
	var mw := 3600.0
	var mh := 2000.0
	var s := []
	_bounds(s, mw, mh)
	s.append({"kind": "ground", "poly": _pts([0, 1900, 3600, 1900, 3600, 2400, 0, 2400])})
	_sym(s, mw, 0, 1300, 500, 600, "building")
	_sym(s, mw, 700, 1500, 400, 400, "building")
	_sym(s, mw, 1300, 1200, 350, 700, "building")
	_sym(s, mw, 1550, 1000, 500, 30)
	_sym(s, mw, 150, 900, 300, 30)
	_sym(s, mw, 750, 1100, 300, 30)
	_sym(s, mw, 1600, 600, 400, 30)
	_sym(s, mw, 1000, 750, 300, 30)
	_sym(s, mw, 1450, 1100, 100, 100, "rock")
	_sym(s, mw, 250, 1240, 80, 60, "rock")
	var spawns := [Vector2(120, 1250), Vector2(3480, 1250), Vector2(900, 1450), Vector2(2700, 1450),
		Vector2(1360, 1150), Vector2(2240, 1150), Vector2(1800, 950), Vector2(1800, 1850),
		Vector2(600, 1850), Vector2(3000, 1850), Vector2(300, 850), Vector2(3300, 850),
		Vector2(900, 1050), Vector2(2700, 1050), Vector2(1800, 550), Vector2(1150, 700), Vector2(2450, 700)]
	var pickups := [
		[Vector2(1800, 575), W.HEAVY], [Vector2(1800, 1875), W.GL],
		[Vector2(900, 1475), W.BURST], [Vector2(2700, 1475), W.BURST],
		[Vector2(600, 1875), W.SHOTGUN], [Vector2(3000, 1875), W.SHOTGUN],
		[Vector2(900, 1075), W.UZI], [Vector2(2700, 1075), W.UZI],
		[Vector2(1150, 725), W.M14], [Vector2(2450, 725), W.M14],
		[Vector2(1800, 975), W.RAIL],
		[Vector2(290, 1215), W.FLAME], [Vector2(3310, 1215), W.FLAME],
		# Items
		[Vector2(1600, 1175), W.MEDKIT], [Vector2(2000, 1175), W.MEDKIT],
		[Vector2(1500, 1075), W.ARMOR], [Vector2(2100, 1075), W.ARMOR],
		[Vector2(250, 1875), W.FUEL], [Vector2(3350, 1875), W.FUEL],
		[Vector2(1200, 1875), W.NADE_STICKY], [Vector2(2400, 1875), W.NADE_STICKY],
		[Vector2(400, 875), W.NADE_TOXIC], [Vector2(3200, 875), W.NADE_TOXIC],
		[Vector2(1000, 1475), W.NADE_MINE], [Vector2(2600, 1475), W.NADE_MINE],
	]
	return {"name": "Skyline", "size": Vector2(mw, mh), "solids": s, "spawns": spawns, "pickups": pickups,
		"flags": [Vector2(100, 1300), Vector2(3500, 1300)], "style": "city",
		"sky_top": Color(0.22, 0.18, 0.4), "sky_bottom": Color(0.96, 0.56, 0.4),
		"ground": Color(0.2, 0.2, 0.23), "grass": Color(0.36, 0.36, 0.4),
		"platform": Color(0.4, 0.42, 0.48), "rock": Color(0.5, 0.5, 0.56),
		"building": Color(0.3, 0.27, 0.35),
		"far": Color(0.34, 0.26, 0.42), "near": Color(0.24, 0.19, 0.3), "dark": true}
