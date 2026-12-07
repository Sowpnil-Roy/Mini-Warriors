extends RefCounted
## Weapon stats + how to draw each gun. To add a gun: add an entry here.

const PISTOL := 0
const UZI := 1
const AK := 2
const SHOTGUN := 3
const SNIPER := 4
const ROCKET := 5
const M14 := 6

# dmg: per bullet, rate: shots/sec, mag: bullets per magazine, reserve: spare mags,
# reload: seconds, spread: radians, pellets: bullets per shot, range: px,
# zoom: how far the camera zooms out, len: gun length (px)
const DEFS := [
	{"name": "Pistol", "dmg": 20, "rate": 4.0, "mag": 12, "reserve": -1, "reload": 1.0, "spread": 0.03,
		"pellets": 1, "range": 1000.0, "zoom": 1.0, "len": 24.0, "snd": "pistol", "proj": false, "kick": 30.0},
	{"name": "Uzi", "dmg": 10, "rate": 14.0, "mag": 35, "reserve": 3, "reload": 1.4, "spread": 0.10,
		"pellets": 1, "range": 850.0, "zoom": 1.0, "len": 30.0, "snd": "smg", "proj": false, "kick": 25.0},
	{"name": "AK-47", "dmg": 17, "rate": 9.0, "mag": 30, "reserve": 3, "reload": 1.7, "spread": 0.05,
		"pellets": 1, "range": 1400.0, "zoom": 1.15, "len": 46.0, "snd": "rifle", "proj": false, "kick": 40.0},
	{"name": "Shotgun", "dmg": 12, "rate": 1.3, "mag": 6, "reserve": 3, "reload": 2.0, "spread": 0.19,
		"pellets": 8, "range": 620.0, "zoom": 1.0, "len": 42.0, "snd": "shotgun", "proj": false, "kick": 110.0},
	{"name": "Sniper", "dmg": 95, "rate": 0.8, "mag": 5, "reserve": 3, "reload": 2.3, "spread": 0.0,
		"pellets": 1, "range": 3200.0, "zoom": 1.55, "len": 60.0, "snd": "sniper", "proj": false, "kick": 120.0},
	{"name": "Rocket", "dmg": 0, "rate": 0.7, "mag": 1, "reserve": 3, "reload": 1.8, "spread": 0.0,
		"pellets": 1, "range": 0.0, "zoom": 1.25, "len": 50.0, "snd": "rocket", "proj": true, "kick": 160.0},
	{"name": "M14", "dmg": 34, "rate": 3.2, "mag": 15, "reserve": 3, "reload": 1.9, "spread": 0.015,
		"pellets": 1, "range": 2000.0, "zoom": 1.3, "len": 52.0, "snd": "rifle", "proj": false, "kick": 60.0},
]

const GRENADE_FUSE := 2.6
const GRENADE_RADIUS := 170.0
const GRENADE_DAMAGE := 110.0
const ROCKET_RADIUS := 150.0
const ROCKET_DAMAGE := 105.0
const ROCKET_SPEED := 1150.0

static func get_def(id: int) -> Dictionary:
	if id < 0 or id >= DEFS.size():
		return DEFS[0]
	return DEFS[id]

const C_DARK := Color(0.16, 0.17, 0.2)
const C_METAL := Color(0.38, 0.4, 0.45)
const C_WOOD := Color(0.55, 0.33, 0.16)
const C_OLIVE := Color(0.33, 0.4, 0.22)

## Draws the gun in local space: x points along the barrel, origin at the grip.
static func draw_gun(ci: CanvasItem, id: int) -> void:
	match id:
		PISTOL:
			ci.draw_rect(Rect2(-2, -4, 24, 7), C_DARK)
			ci.draw_rect(Rect2(-1, 2, 6, 9), C_DARK)
		UZI:
			ci.draw_rect(Rect2(-4, -5, 28, 9), C_DARK)
			ci.draw_rect(Rect2(24, -2, 6, 3), C_METAL)
			ci.draw_rect(Rect2(6, 3, 6, 13), C_METAL)
			ci.draw_rect(Rect2(-2, 3, 5, 8), C_DARK)
		AK:
			ci.draw_rect(Rect2(-14, -4, 14, 7), C_WOOD)
			ci.draw_rect(Rect2(0, -5, 30, 8), C_DARK)
			ci.draw_rect(Rect2(30, -3, 16, 4), C_METAL)
			ci.draw_rect(Rect2(16, -3, 12, 5), C_WOOD)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(8, 3), Vector2(15, 3), Vector2(19, 16), Vector2(12, 17)]), C_DARK)
		SHOTGUN:
			ci.draw_rect(Rect2(-14, -4, 16, 8), C_WOOD)
			ci.draw_rect(Rect2(2, -5, 40, 6), C_METAL)
			ci.draw_rect(Rect2(10, 1, 22, 5), C_WOOD)
		SNIPER:
			ci.draw_rect(Rect2(-16, -4, 18, 8), C_OLIVE)
			ci.draw_rect(Rect2(2, -4, 30, 7), C_OLIVE)
			ci.draw_rect(Rect2(32, -2, 28, 3), C_DARK)
			ci.draw_rect(Rect2(8, -11, 18, 5), C_DARK)
			ci.draw_rect(Rect2(6, -12, 3, 7), C_METAL)
			ci.draw_rect(Rect2(24, -12, 3, 7), C_METAL)
		ROCKET:
			ci.draw_rect(Rect2(-14, -7, 64, 12), C_OLIVE)
			ci.draw_rect(Rect2(46, -8, 6, 14), C_DARK)
			ci.draw_rect(Rect2(-16, -8, 5, 14), C_DARK)
			ci.draw_rect(Rect2(6, 5, 6, 8), C_DARK)
		M14:
			ci.draw_rect(Rect2(-14, -4, 16, 8), C_WOOD)
			ci.draw_rect(Rect2(2, -4, 32, 7), C_WOOD)
			ci.draw_rect(Rect2(10, -6, 26, 3), C_DARK)
			ci.draw_rect(Rect2(34, -2, 18, 3), C_METAL)
			ci.draw_rect(Rect2(14, 3, 6, 9), C_DARK)
		_:
			ci.draw_rect(Rect2(-2, -4, 24, 7), C_DARK)
