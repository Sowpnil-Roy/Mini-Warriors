extends RefCounted
## Weapons, grenades and items: stats and how to draw each one.
## To add a gun: add an entry to DEFS, a drawing in draw_gun and the hand positions in Look.GRIPS.

const S = preload("res://scripts/game/Shapes.gd")

const PISTOL := 0
const UZI := 1
const AK := 2
const SHOTGUN := 3
const SNIPER := 4
const ROCKET := 5
const M14 := 6
const BULLPUP := 7
const BURST := 8
const HEAVY := 9
const MINIGUN := 10
const FLAME := 11
const GL := 12
const RAIL := 13
## Guns with a laser sight (long guns). Like every gun, a shot lands exactly on the laser dot.
const LASER := [SNIPER, M14, HEAVY, RAIL]

# Items lying on the map (picked up automatically by walking over them).
const MEDKIT := 100
const ARMOR := 101
const FUEL := 102
const NADE_STICKY := 110
const NADE_TOXIC := 111
const NADE_MINE := 112

# Grenade types
const G_FRAG := 0
const G_STICKY := 1
const G_TOXIC := 2
const G_MINE := 3

# Kill ids for things that are not guns
const KILL_FRAG := -2
const KILL_KNIFE := -3
const KILL_STICKY := -4
const KILL_TOXIC := -5
const KILL_MINE := -6

# dmg: per bullet, rate: shots/sec, mag: bullets per magazine, reserve: spare mags (-1 = endless),
# reload: seconds, spread: half-angle of the pellet fan in radians (single bullets fly straight), pellets: bullets per shot, range: px, zoom: camera zoom out,
# len: gun length (px), proj: "" = instant bullet, "rocket" / "gl" = flying projectile,
# kick: recoil, ideal: distance bots like to keep.
# Optional: pierce (extra players a bullet goes through), burst (shots per trigger pull),
# spin (seconds to spin up), move (run speed multiplier), burn (sets targets on fire),
# tracer / tw (bullet trail color / width).
const DEFS := [
	{"name": "Pistol", "dmg": 20, "rate": 4.0, "mag": 12, "reserve": -1, "reload": 1.0, "spread": 0.0,
		"pellets": 1, "range": 1000.0, "zoom": 1.0, "len": 24.0, "snd": "pistol", "proj": "", "kick": 30.0, "ideal": 450.0},
	{"name": "Uzi", "dmg": 10, "rate": 14.0, "mag": 35, "reserve": 3, "reload": 1.4, "spread": 0.0,
		"pellets": 1, "range": 850.0, "zoom": 1.0, "len": 30.0, "snd": "smg", "proj": "", "kick": 25.0, "ideal": 300.0},
	{"name": "AK-47", "dmg": 17, "rate": 9.0, "mag": 30, "reserve": 3, "reload": 1.7, "spread": 0.0,
		"pellets": 1, "range": 1400.0, "zoom": 1.15, "len": 47.0, "snd": "rifle", "proj": "", "kick": 40.0, "ideal": 600.0},
	{"name": "Shotgun", "dmg": 12, "rate": 1.3, "mag": 6, "reserve": 3, "reload": 2.0, "spread": 0.09,
		"pellets": 8, "range": 620.0, "zoom": 1.0, "len": 42.0, "snd": "shotgun", "proj": "", "kick": 110.0, "ideal": 260.0},
	{"name": "Sniper", "dmg": 95, "rate": 0.8, "mag": 5, "reserve": 3, "reload": 2.3, "spread": 0.0,
		"pellets": 1, "range": 3200.0, "zoom": 1.55, "len": 61.0, "snd": "sniper", "proj": "", "kick": 120.0, "ideal": 1000.0,
		"tracer": Color(0.7, 0.95, 1.0), "tw": 3.0},
	{"name": "Rocket", "dmg": 0, "rate": 0.7, "mag": 1, "reserve": 3, "reload": 1.8, "spread": 0.0,
		"pellets": 1, "range": 1400.0, "zoom": 1.25, "len": 51.0, "snd": "rocket", "proj": "rocket", "kick": 160.0, "ideal": 700.0,
		"move": 0.9},
	{"name": "M14", "dmg": 34, "rate": 3.2, "mag": 15, "reserve": 3, "reload": 1.9, "spread": 0.0,
		"pellets": 1, "range": 2000.0, "zoom": 1.3, "len": 53.0, "snd": "rifle", "proj": "", "kick": 60.0, "ideal": 900.0},
	{"name": "Bullpup", "dmg": 15, "rate": 11.0, "mag": 32, "reserve": 3, "reload": 1.5, "spread": 0.0,
		"pellets": 1, "range": 1300.0, "zoom": 1.1, "len": 40.0, "snd": "bullpup", "proj": "", "kick": 32.0, "ideal": 500.0},
	{"name": "Burst Rifle", "dmg": 24, "rate": 2.4, "mag": 30, "reserve": 3, "reload": 1.8, "spread": 0.0,
		"pellets": 1, "range": 1700.0, "zoom": 1.2, "len": 48.0, "snd": "burst", "proj": "", "kick": 38.0, "ideal": 750.0,
		"burst": 3},
	{"name": "Heavy Sniper", "dmg": 135, "rate": 0.5, "mag": 4, "reserve": 2, "reload": 2.8, "spread": 0.0,
		"pellets": 1, "range": 3600.0, "zoom": 1.75, "len": 70.0, "snd": "heavy", "proj": "", "kick": 180.0, "ideal": 1200.0,
		"pierce": 1, "move": 0.88, "tracer": Color(1, 1, 0.9), "tw": 4.0},
	{"name": "Minigun", "dmg": 7, "rate": 22.0, "mag": 150, "reserve": 1, "reload": 3.4, "spread": 0.0,
		"pellets": 1, "range": 1150.0, "zoom": 1.1, "len": 52.0, "snd": "minigun", "proj": "", "kick": 22.0, "ideal": 450.0,
		"spin": 0.7, "move": 0.65},
	{"name": "Flamethrower", "dmg": 3, "rate": 14.0, "mag": 90, "reserve": 1, "reload": 2.4, "spread": 0.06,
		"pellets": 2, "range": 300.0, "zoom": 1.0, "len": 44.0, "snd": "flame", "proj": "", "kick": 6.0, "ideal": 180.0,
		"pierce": 3, "burn": true},
	{"name": "Grenade Launcher", "dmg": 0, "rate": 1.3, "mag": 6, "reserve": 2, "reload": 2.6, "spread": 0.0,
		"pellets": 1, "range": 900.0, "zoom": 1.2, "len": 41.0, "snd": "gl", "proj": "gl", "kick": 90.0, "ideal": 550.0},
	{"name": "Railgun", "dmg": 90, "rate": 0.55, "mag": 4, "reserve": 2, "reload": 2.6, "spread": 0.0,
		"pellets": 1, "range": 3000.0, "zoom": 1.45, "len": 54.0, "snd": "rail", "proj": "", "kick": 130.0, "ideal": 1000.0,
		"pierce": 6, "tracer": Color(0.35, 0.95, 1.0), "tw": 7.0},
]

const ROCKET_RADIUS := 150.0
const ROCKET_DAMAGE := 105.0
const ROCKET_SPEED := 1150.0
const GL_RADIUS := 125.0
const GL_DAMAGE := 85.0
const GL_SPEED := 950.0
const GL_FUSE := 1.6

# Grenades. Toxic "dmg" is damage per second inside the gas cloud. Mine "fuse" is how long it waits.
const GREN := [
	{"name": "Frag", "fuse": 2.6, "radius": 170.0, "dmg": 110.0, "kill": KILL_FRAG},
	{"name": "Sticky", "fuse": 2.0, "radius": 145.0, "dmg": 115.0, "kill": KILL_STICKY},
	{"name": "Toxic", "fuse": 1.4, "radius": 150.0, "dmg": 18.0, "kill": KILL_TOXIC},
	{"name": "Mine", "fuse": 40.0, "radius": 145.0, "dmg": 105.0, "kill": KILL_MINE},
]
const GAS_TIME := 6.0
const MINE_ARM := 1.0
const MINE_TRIGGER := 80.0

const ITEM_NAMES := {MEDKIT: "Medkit", ARMOR: "Armor", FUEL: "Fuel Cell",
	NADE_STICKY: "Sticky x3", NADE_TOXIC: "Toxic x3", NADE_MINE: "Mine x3"}

static func has_laser(id: int) -> bool:
	return id in LASER

## Where a shot starts: the shoulder pivot plus the barrel length along the aim.
## Shared by the server (bullets) and the laser sight so both use the same line.
const SHOULDER := Vector2(0, -6)

static func get_def(id: int) -> Dictionary:
	if id < 0 or id >= DEFS.size():
		return DEFS[0]
	return DEFS[id]

static func is_item(id: int) -> bool:
	return id >= 100

static func item_name(id: int) -> String:
	return ITEM_NAMES.get(id, "?")

## Grenade type given by a grenade pack item.
static func nade_type_of(item: int) -> int:
	return clampi(item - 109, 1, 3)

## Name for the kill feed.
static func kill_name(wid: int) -> String:
	match wid:
		KILL_FRAG:
			return "Grenade"
		KILL_KNIFE:
			return "Knife"
		KILL_STICKY:
			return "Sticky"
		KILL_TOXIC:
			return "Toxic gas"
		KILL_MINE:
			return "Mine"
	return str(get_def(wid)["name"])

# ---------------------------------------------------------------- drawing

const BLK := Color(0.13, 0.13, 0.15)
const DRK := Color(0.23, 0.24, 0.27)
const MTL := Color(0.46, 0.49, 0.54)
const STL := Color(0.68, 0.71, 0.76)
const WOOD := Color(0.64, 0.38, 0.18)
const WOOD_D := Color(0.47, 0.27, 0.12)
const OLV := Color(0.4, 0.46, 0.26)
const OLV_D := Color(0.29, 0.34, 0.19)
const TAN := Color(0.78, 0.66, 0.46)
const CYAN := Color(0.3, 0.95, 1.0)

static func _v(x: float, y: float) -> Vector2:
	return Vector2(x, y)

## Draws the gun in local space: x points along the barrel (muzzle at x = len), origin near
## the shoulder. t is a running time (for glows), spin the minigun barrel angle.
static func draw_gun(ci: CanvasItem, id: int, t: float = 0.0, spin: float = 0.0) -> void:
	match id:
		PISTOL: _pistol(ci)
		UZI: _uzi(ci)
		AK: _ak(ci)
		SHOTGUN: _shotgun(ci)
		SNIPER: _sniper(ci)
		ROCKET: _rocket(ci)
		M14: _m14(ci)
		BULLPUP: _bullpup(ci)
		BURST: _burst(ci)
		HEAVY: _heavy(ci)
		MINIGUN: _minigun(ci, spin)
		FLAME: _flame(ci, t)
		GL: _gl(ci)
		RAIL: _rail(ci, t)
		_: _pistol(ci)

static func _trigger(ci: CanvasItem, x: float, y: float) -> void:
	ci.draw_arc(_v(x, y), 2.6, 0.0, PI, 6, BLK, 1.3)

static func _pistol(ci: CanvasItem) -> void:
	S.shape(ci, [0, 0, 7, 0, 8.5, 11, 1.5, 12], BLK)
	S.box(ci, 0, -1, 18, 4, DRK, 1.0)
	_trigger(ci, 10, 2.5)
	S.box(ci, -2, -6, 23, 6, MTL, 1.5)
	for i in 3:
		ci.draw_line(_v(0.5 + i * 1.6, -5), _v(0.5 + i * 1.6, -1.5), DRK, 0.8)
	S.box(ci, 20.5, -4.5, 3, 3, BLK, 0.5)
	ci.draw_rect(Rect2(18, -7.4, 1.6, 1.5), BLK)
	ci.draw_rect(Rect2(-1, -7.4, 2, 1.5), BLK)
	S.shine(ci, -1, -5.2, 20)

static func _uzi(ci: CanvasItem) -> void:
	ci.draw_polyline(PackedVector2Array([_v(-4, -3), _v(-14, -3), _v(-13, 4), _v(-4, 2)]), BLK, 1.8)
	S.shape(ci, [4, 3, 11, 3, 12.5, 17, 5.5, 17], BLK)
	S.box(ci, 5, 15.5, 8.5, 3.5, MTL, 1.0)
	_trigger(ci, 14.5, 4)
	S.box(ci, -5, -5, 26, 9, DRK, 2.0)
	S.box(ci, -3, -7.5, 20, 3, MTL, 1.0)
	S.circle(ci, _v(13, -8), 1.7, STL, 0.8)
	S.box(ci, 21, -2, 6, 3, MTL, 0.5)
	S.box(ci, 26, -3, 4, 5, BLK, 1.0)
	S.shine(ci, -4, -3.8, 24)

static func _ak(ci: CanvasItem) -> void:
	S.shape(ci, [-16, -2.5, -2, -4, -2, 3.5, -16, 7.5], WOOD)
	ci.draw_line(_v(-14, 1.5), _v(-4, -0.5), WOOD_D, 1.0)
	S.shape(ci, [2, 3, 8, 3, 6.5, 12.5, 1, 12], WOOD_D)
	S.shape(ci, [12, 3.5, 19, 3.5, 23.5, 15, 16.5, 17.5], DRK)
	ci.draw_line(_v(13.5, 8), _v(20.3, 7.3), BLK, 1.0)
	ci.draw_line(_v(15, 12.5), _v(22, 11.3), BLK, 1.0)
	ci.draw_line(_v(9.5, 3), _v(9.5, 6), BLK, 1.3)
	S.box(ci, -2, -5, 26, 8.5, DRK, 1.5)
	S.box(ci, 0, -6.8, 21, 2.6, MTL, 1.0)
	S.box(ci, 23, -6.8, 15, 2.6, DRK, 1.0)
	S.box(ci, 23, -4, 13, 7, WOOD, 2.0)
	ci.draw_line(_v(25.5, -0.5), _v(33.5, -0.5), WOOD_D, 1.0)
	S.box(ci, 36, -2.5, 8, 2.5, MTL, 0.5)
	S.box(ci, 40, -6.8, 1.8, 4.5, BLK, 0.4)
	S.box(ci, 43.5, -3.6, 3.5, 4.6, BLK, 1.0)
	S.shine(ci, -1, -3.8, 24)

static func _shotgun(ci: CanvasItem) -> void:
	S.shape(ci, [-16, -2.5, -1, -4, 3, 3, -1, 5, -16, 7], WOOD)
	ci.draw_line(_v(-14, 1.5), _v(-4, -0.5), WOOD_D, 1.0)
	ci.draw_line(_v(5, 3), _v(5, 6), BLK, 1.3)
	S.box(ci, -1, -5, 15, 8, DRK, 1.5)
	S.box(ci, 14, -5.5, 28, 3.5, MTL, 1.0)
	S.box(ci, 14, -1.5, 25, 3, DRK, 1.0)
	S.box(ci, 18, -3, 14, 6.5, WOOD, 2.5)
	for i in 4:
		ci.draw_line(_v(20 + i * 3.2, -1.8), _v(20 + i * 3.2, 2.4), WOOD_D, 1.0)
	S.circle(ci, _v(41, -6.4), 1.1, STL, 0.6)
	S.shine(ci, 0, -3.8, 13)

static func _sniper(ci: CanvasItem) -> void:
	S.shape(ci, [-18, -3, -2, -4, -2, 4, -7, 4, -10, 8, -18, 8], OLV)
	S.box(ci, -14, -5.5, 10, 2.5, OLV_D, 1.0)
	S.shape(ci, [1, 3, 7, 3, 6, 10.5, 0.5, 10], OLV_D)
	S.box(ci, -2, -4, 33, 7.5, OLV, 1.5)
	S.box(ci, 31, -2.5, 26, 3, DRK, 0.5)
	S.box(ci, 55, -4, 6, 6, BLK, 1.0)
	ci.draw_rect(Rect2(57, -3, 1.2, 4), DRK)
	# Scope
	S.box(ci, 9, -7.5, 2.5, 3.5, BLK, 0.3)
	S.box(ci, 21, -7.5, 2.5, 3.5, BLK, 0.3)
	S.box(ci, 5, -12.5, 22, 5, BLK, 2.0)
	S.box(ci, 2, -14, 5, 8, DRK, 1.5)
	S.box(ci, 25, -14, 6, 8, DRK, 1.5)
	S.box(ci, 14, -15.5, 3, 3, DRK, 0.5)
	ci.draw_rect(Rect2(30, -13, 1.2, 6), Color(0.4, 0.85, 1.0, 0.9))
	# Bolt
	ci.draw_line(_v(6, -1), _v(4, 4.5), STL, 1.6)
	S.circle(ci, _v(4, 5), 1.8, STL, 0.8)
	S.shine(ci, -1, -2.9, 31)

static func _rocket(ci: CanvasItem) -> void:
	S.shape(ci, [-21, -9.5, -14, -7, -14, 5, -21, 7.5], DRK)
	S.shape(ci, [6, 5, 12, 5, 11, 14, 6, 14], BLK)
	S.shape(ci, [21, 5, 27, 5, 27, 12, 22, 12], BLK)
	S.box(ci, -15, -7, 61, 12, OLV, 3.0)
	ci.draw_rect(Rect2(-11, -7, 3, 12), OLV_D)
	ci.draw_rect(Rect2(38, -7, 3, 12), OLV_D)
	ci.draw_rect(Rect2(28, -7, 4, 12), Color(0.95, 0.75, 0.15))
	S.box(ci, 44, -8.5, 7, 15, DRK, 1.5)
	S.shape(ci, [6, -7, 6, -13, 12, -13, 13, -7], DRK)
	ci.draw_rect(Rect2(7, -12, 2, 2), Color(1, 0.3, 0.2))
	S.shine(ci, -13, -5, 57)

static func _m14(ci: CanvasItem) -> void:
	S.box(ci, 13, 2, 8, 11, DRK, 1.0)
	S.shape(ci, [-16, -2.5, 34, -3, 34, 2.5, 12, 3.5, 8, 4, 4, 9.5, -1, 9, 0, 4, -16, 7], WOOD)
	ci.draw_line(_v(-15, 1.5), _v(-2, -0.2), WOOD_D, 1.0)
	ci.draw_line(_v(16, 0.5), _v(32, 0), WOOD_D, 1.0)
	S.box(ci, 3, -6.5, 22, 4, DRK, 1.2)
	S.box(ci, 25, -5.2, 9, 2.4, MTL, 0.5)
	S.box(ci, 34, -2, 16, 2.5, MTL, 0.5)
	S.box(ci, 49, -3.2, 4, 4.6, BLK, 1.0)
	S.box(ci, 46, -5.8, 1.6, 3.2, BLK, 0.3)
	S.box(ci, 5, -9.2, 2.5, 2.8, BLK, 0.3)
	S.shine(ci, -15, -1.6, 48)

static func _bullpup(ci: CanvasItem) -> void:
	S.shape(ci, [-6, 4, 0, 4, 2, 13.5, -4, 14], BLK)
	S.shape(ci, [8, 4, 13.5, 4, 12.5, 13, 7, 13], BLK)
	ci.draw_line(_v(13.5, 8.5), _v(19, 5), BLK, 1.8)
	S.shape(ci, [-13, -6, 22, -6, 27, -2.5, 27, 4, -13, 4.5], TAN)
	ci.draw_line(_v(-9, 0), _v(20, 0), TAN.darkened(0.2), 1.0)
	S.box(ci, -15, -6, 3, 10.5, BLK, 1.0)
	S.box(ci, -3, -8.5, 22, 2.5, BLK, 0.6)
	for i in 6:
		ci.draw_line(_v(-1 + i * 3.5, -8.5), _v(-1 + i * 3.5, -6.6), DRK, 0.8)
	S.box(ci, 3, -13, 9, 4.5, BLK, 1.5)
	ci.draw_circle(_v(11.6, -10.8), 1.1, Color(1, 0.25, 0.2))
	S.box(ci, 27, -2.5, 10, 3, DRK, 0.5)
	S.box(ci, 36, -3.6, 4.5, 5.2, BLK, 1.0)
	S.shine(ci, -12, -4.8, 33)

static func _burst(ci: CanvasItem) -> void:
	S.box(ci, -8, -3, 8, 3.5, DRK, 0.5)
	S.shape(ci, [-17, -4.5, -7, -4.5, -7, 4, -11, 4, -17, 7], BLK)
	ci.draw_line(_v(-15, -1.5), _v(-9, -1.5), DRK, 1.0)
	S.shape(ci, [1, 3, 6.5, 3, 5, 11.5, -0.5, 11], BLK)
	S.box(ci, 10, 3, 6, 12, DRK, 1.0)
	ci.draw_line(_v(10, 7.5), _v(16, 7.5), BLK, 0.8)
	S.box(ci, -1, -5, 22, 8.5, Color(0.28, 0.3, 0.33), 1.5)
	S.box(ci, 0, -8.5, 19, 3.5, BLK, 0.8)
	S.box(ci, 21, -5, 15, 8, Color(0.2, 0.21, 0.24), 1.5)
	for i in 3:
		ci.draw_rect(Rect2(23 + i * 4.2, -2, 2.2, 2.2), BLK)
	S.box(ci, 36, -2, 9, 2.5, MTL, 0.5)
	S.shape(ci, [37, -2, 38.5, -8, 40.5, -8, 41, -2], BLK)
	S.box(ci, 44, -3.2, 4.5, 4.5, BLK, 1.0)
	ci.draw_circle(_v(3, -1), 1.3, Color(1, 0.55, 0.15))
	S.shine(ci, 0, -4, 20)

static func _heavy(ci: CanvasItem) -> void:
	var gm := Color(0.34, 0.37, 0.34)
	S.shape(ci, [-21, -4, -5, -4, -5, 5.5, -11, 5.5, -14, 9, -21, 9], DRK)
	ci.draw_colored_polygon(S.rrect(Rect2(-17, -1, 7, 4), 1.5), Color(0, 0, 0, 0.55))
	S.shape(ci, [0, 4, 6, 4, 5, 12.5, -0.5, 12], BLK)
	S.box(ci, 10, 4, 9, 8, BLK, 1.0)
	S.box(ci, -5, -6, 40, 10.5, gm, 2.0)
	ci.draw_line(_v(0, -0.5), _v(32, -0.5), gm.darkened(0.25), 1.0)
	S.box(ci, 35, -3.5, 27, 4.5, DRK, 0.5)
	# Folded bipod
	ci.draw_line(_v(37, 2), _v(54, 3.5), BLK, 1.8)
	S.box(ci, 61, -6, 9, 9.5, BLK, 1.5)
	ci.draw_rect(Rect2(63, -4.5, 1.5, 6.5), gm)
	ci.draw_rect(Rect2(66.5, -4.5, 1.5, 6.5), gm)
	# Big scope
	S.box(ci, 9, -9.5, 3, 4, BLK, 0.3)
	S.box(ci, 24, -9.5, 3, 4, BLK, 0.3)
	S.box(ci, 4, -15.5, 28, 6, BLK, 2.5)
	S.box(ci, 0, -17, 6, 9, DRK, 2.0)
	S.box(ci, 30, -17.5, 7, 10, DRK, 2.0)
	S.box(ci, 15, -18.5, 4, 3, DRK, 0.5)
	ci.draw_rect(Rect2(36, -16.5, 1.3, 8), Color(0.4, 0.85, 1.0, 0.9))
	S.shine(ci, -4, -4.8, 38)

static func _minigun(ci: CanvasItem, spin: float) -> void:
	var hs := Color(0.4, 0.42, 0.46)
	S.box(ci, -16, 5, 13, 11, OLV, 1.5)
	ci.draw_rect(Rect2(-14, 7.5, 9, 1.6), Color(0.95, 0.75, 0.2))
	ci.draw_line(_v(-4, 9), _v(1, 5), Color(0.9, 0.7, 0.2), 2.6)
	S.shape(ci, [0, 6, 5.5, 6, 5, 14, 0.5, 14], BLK)
	S.shape(ci, [14, 6, 19, 6, 19, 13, 14, 13], BLK)
	ci.draw_polyline(PackedVector2Array([_v(-6, -9), _v(-5, -14), _v(7, -14), _v(8, -9)]), BLK, 2.4)
	S.box(ci, -12, -9, 22, 16, hs, 3.5)
	ci.draw_line(_v(-8, -5), _v(-8, 3), hs.darkened(0.3), 1.2)
	ci.draw_line(_v(-4, -5), _v(-4, 3), hs.darkened(0.3), 1.2)
	# Barrels: the shading moves as they spin.
	for k in 3:
		var shade := 0.5 + 0.5 * sin(spin + k * 2.1)
		S.box(ci, 10, -7.0 + k * 4.6, 38, 3.6, MTL.lerp(STL, shade), 0.8, 0.8)
	S.box(ci, 22, -9, 3, 16, DRK, 1.0)
	S.box(ci, 40, -9, 3, 16, DRK, 1.0)
	S.box(ci, 47, -8.5, 5, 15, BLK, 1.5)
	S.shine(ci, -11, -7.8, 20)

static func _flame(ci: CanvasItem, t: float) -> void:
	var tank := Color(0.85, 0.24, 0.17)
	S.shape(ci, [-17, -3, -10, -4, -10, 3.5, -17, 6.5], DRK)
	S.shape(ci, [0, 3, 5.5, 3, 4.5, 11, 0, 11], BLK)
	S.box(ci, 7, 3, 19, 9, tank, 4.0)
	ci.draw_rect(Rect2(9.5, 4.5, 14, 1.6), Color(1, 1, 1, 0.3))
	ci.draw_rect(Rect2(15.5, 3, 2, 9), Color(0.15, 0.15, 0.15, 0.6))
	S.shape(ci, [27, 3, 31, 3, 31, 10.5, 27, 10.5], BLK)
	S.box(ci, -11, -4.5, 40, 8, Color(0.47, 0.49, 0.45), 2.0)
	ci.draw_line(_v(-6, -4.5), _v(-6, 3.5), DRK, 1.0)
	ci.draw_line(_v(22, -4.5), _v(22, 3.5), DRK, 1.0)
	S.box(ci, 29, -6, 8, 10, DRK, 1.5)
	S.shape(ci, [37, -4.5, 44, -6.5, 44, 5.5, 37, 3.5], MTL)
	# Pilot light
	var fl := 3.0 + sin(t * 30.0)
	ci.draw_circle(_v(45.5, 4.5), fl * 0.8, Color(0.3, 0.6, 1.0, 0.8))
	ci.draw_circle(_v(45.5, 4.5), fl * 0.4, Color(0.85, 0.95, 1.0))
	S.shine(ci, -10, -3.3, 38)

static func _gl(ci: CanvasItem) -> void:
	S.shape(ci, [-17, -3, -4, -4.5, -4, 4, -17, 7.5], BLK)
	S.shape(ci, [0, 3, 5.5, 3, 4.5, 11.5, -0.5, 11], BLK)
	S.shape(ci, [25, 4, 30, 4, 30, 11, 25, 11], BLK)
	S.box(ci, -4, -5, 11, 8.5, DRK, 1.5)
	S.box(ci, 6, -9, 15, 16, Color(0.42, 0.44, 0.4), 4.0)
	for k in 3:
		ci.draw_line(_v(8, -5 + k * 4.5), _v(19, -5 + k * 4.5), Color(0.25, 0.27, 0.24), 1.4)
	ci.draw_circle(_v(13.5, -1), 1.8, Color(0.95, 0.75, 0.2))
	S.box(ci, 21, -6.5, 17, 10, OLV, 2.5)
	S.box(ci, 37, -7.5, 4, 12, BLK, 1.5)
	S.box(ci, 23, -10.5, 2, 4.5, BLK, 0.3)
	S.shine(ci, 22, -5, 14)

static func _rail(ci: CanvasItem, t: float) -> void:
	var wh := Color(0.87, 0.89, 0.93)
	var pulse := 0.55 + 0.45 * sin(t * 6.0)
	S.shape(ci, [-19, -4, -13, -5.5, -13, 5, -19, 7], DRK)
	S.shape(ci, [0, 4, 5.5, 4, 4.5, 12, -0.5, 11.5], DRK)
	S.shape(ci, [-13, -5.5, 26, -7, 33, -3.5, 33, 4, 26, 5.5, -13, 5], wh)
	ci.draw_line(_v(-11, 1.8), _v(24, 1.8), Color(0.6, 0.63, 0.7), 1.2)
	S.box(ci, -9, -3, 9, 4, Color(0.08, 0.2, 0.26), 1.0)
	ci.draw_rect(Rect2(-8, -2, 7.0 * pulse, 2), CYAN)
	ci.draw_rect(Rect2(8, -2, 22, 3), Color(CYAN.r, CYAN.g, CYAN.b, 0.55 * pulse))
	for k in 4:
		S.box(ci, 8 + k * 5, -8.5, 3, 15, DRK, 1.0)
	S.box(ci, 33, -7, 19, 3, DRK, 1.0)
	S.box(ci, 33, 2, 19, 3, DRK, 1.0)
	ci.draw_line(_v(34, -0.5), _v(52, -0.5), Color(CYAN.r, CYAN.g, CYAN.b, pulse), 1.8)
	S.box(ci, 4, -13, 14, 4.5, DRK, 1.5)
	ci.draw_rect(Rect2(17, -12, 1.2, 2.5), CYAN)
	S.shine(ci, -12, -4.4, 36)

## Draws a grenade of the given type centered at c, k = scale.
static func draw_grenade(ci: CanvasItem, gtype: int, c: Vector2, k: float = 1.0, t: float = 0.0) -> void:
	var blink := fmod(t * 3.0, 1.0) < 0.5
	match gtype:
		G_STICKY:
			S.circle(ci, c, 6.5 * k, Color(0.28, 0.5, 0.85), 1.0)
			ci.draw_circle(c + _v(-2, -2) * k, 1.8 * k, Color(1, 1, 1, 0.35))
			S.circle(ci, c + _v(3.5, 4.5) * k, 2.6 * k, Color(0.62, 0.95, 0.3), 0.8)
			S.circle(ci, c + _v(-4, 4) * k, 2.0 * k, Color(0.62, 0.95, 0.3), 0.8)
			S.box(ci, c.x - 2 * k, c.y - 9.5 * k, 4 * k, 3.5 * k, MTL, 0.8)
			ci.draw_circle(c + _v(0, -1) * k, 1.3 * k, Color(1, 0.25, 0.2) if blink else Color(0.5, 0.1, 0.1))
		G_TOXIC:
			S.box(ci, c.x - 5 * k, c.y - 8 * k, 10 * k, 15 * k, Color(0.42, 0.72, 0.22), 2.5 * k)
			ci.draw_rect(Rect2(c.x - 5 * k, c.y - 2 * k, 10 * k, 3 * k), Color(0.98, 0.85, 0.2))
			S.box(ci, c.x - 3 * k, c.y - 11 * k, 6 * k, 3.5 * k, DRK, 0.8)
			ci.draw_circle(c + _v(0, 4) * k, 1.4 * k, BLK)
		G_MINE:
			S.box(ci, c.x - 9 * k, c.y - 2 * k, 18 * k, 5 * k, DRK, 2.0 * k)
			S.shape(ci, [c.x - 6 * k, c.y - 2 * k, c.x - 3 * k, c.y - 6 * k, c.x + 3 * k, c.y - 6 * k, c.x + 6 * k, c.y - 2 * k], MTL)
			ci.draw_circle(c + _v(0, -6.5) * k, 1.6 * k, Color(1, 0.2, 0.15) if blink else Color(0.45, 0.08, 0.08))
		_:
			S.circle(ci, c, 6.5 * k, Color(0.3, 0.43, 0.2), 1.0)
			ci.draw_line(c + _v(-6, 0) * k, c + _v(6, 0) * k, Color(0.2, 0.28, 0.13), 1.0)
			ci.draw_line(c + _v(0, -6) * k, c + _v(0, 6) * k, Color(0.2, 0.28, 0.13), 1.0)
			ci.draw_circle(c + _v(-2.2, -2.2) * k, 1.6 * k, Color(1, 1, 1, 0.3))
			S.box(ci, c.x - 2 * k, c.y - 9.5 * k, 4 * k, 3.5 * k, MTL, 0.8)
			ci.draw_line(c + _v(2, -8) * k, c + _v(5, -2) * k, STL, 1.4 * k)
			ci.draw_arc(c + _v(-3.5, -9) * k, 2.0 * k, 0, TAU, 8, STL, 1.0)

## Draws a map item centered at the origin (about 30 px wide).
static func draw_item(ci: CanvasItem, id: int, t: float = 0.0) -> void:
	match id:
		MEDKIT:
			S.box(ci, -5, -14, 10, 5, Color(0.7, 0.72, 0.76), 2.0)
			S.box(ci, -14, -10, 28, 20, Color(0.96, 0.96, 0.96), 4.0)
			ci.draw_rect(Rect2(-2.5, -7, 5, 14), Color(0.9, 0.15, 0.15))
			ci.draw_rect(Rect2(-7, -2.5, 14, 5), Color(0.9, 0.15, 0.15))
		ARMOR:
			var a := Color(0.32, 0.44, 0.62)
			S.shape(ci, [-12, -12, -5, -12, 0, -7, 5, -12, 12, -12, 14, 11, -14, 11], a)
			S.box(ci, -10, -3, 8.5, 10, a.darkened(0.2), 1.5, 0.8)
			S.box(ci, 1.5, -3, 8.5, 10, a.darkened(0.2), 1.5, 0.8)
			ci.draw_line(_v(-11, -9), _v(-6, -9), Color(1, 1, 1, 0.35), 1.2)
		FUEL:
			S.box(ci, -4, -17, 8, 5, DRK, 1.0)
			S.box(ci, -10, -13, 20, 26, Color(0.98, 0.62, 0.12), 3.0)
			S.shape(ci, [2, -9, -5, 1, 0, 1, -2, 9, 5, -2, 0, -2], Color(1, 1, 0.85), 0.8)
		NADE_STICKY, NADE_TOXIC, NADE_MINE:
			var g := nade_type_of(id)
			draw_grenade(ci, g, _v(-7, 3), 1.2, t)
			draw_grenade(ci, g, _v(7, 3), 1.2, t + 0.5)
			draw_grenade(ci, g, _v(0, -5), 1.2, t + 0.25)
