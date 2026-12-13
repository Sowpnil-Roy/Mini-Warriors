extends RefCounted
## How soldiers look: chibi-style characters with bold outlines, drawn in code.
## Each character has its own head (hair, headgear, face) and gear colors. The shirt and
## sleeves use the player's color, or the team color in team modes.
## Coordinates: the body origin is the player's position, facing right (f = 1) or left (f = -1).

const W = preload("res://scripts/game/Weapons.gd")

const OL := Color(0.08, 0.07, 0.09)   # outline color
const OW := 1.6                       # outline width
const HEAD := Vector2(0, -29)
const HEAD_R := 15.0
const GLOVE := Color(0.18, 0.17, 0.19)
const BOOT := Color(0.17, 0.13, 0.11)

const NAMES := ["Sarge", "Nova", "Brick", "Frost", "Shade", "Ronin", "Ace", "Unit-7"]
const SARGE := 0
const NOVA := 1
const BRICK := 2
const FROST := 3
const SHADE := 4
const RONIN := 5
const ACE := 6
const UNIT7 := 7

const CHARACTERS := [
	{"skin": Color(0.93, 0.74, 0.58), "hair": Color(0.25, 0.16, 0.1), "vest": Color(0.33, 0.36, 0.23), "pants": Color(0.34, 0.37, 0.25)},
	{"skin": Color(1.0, 0.85, 0.73), "hair": Color(0.86, 0.33, 0.14), "vest": Color(0.3, 0.24, 0.2), "pants": Color(0.22, 0.3, 0.42)},
	{"skin": Color(0.55, 0.36, 0.24), "hair": Color(0.11, 0.09, 0.09), "vest": Color(0.96, 0.56, 0.12), "pants": Color(0.26, 0.28, 0.33)},
	{"skin": Color(0.99, 0.86, 0.78), "hair": Color(0.45, 0.32, 0.22), "vest": Color(0.84, 0.89, 0.95), "pants": Color(0.3, 0.33, 0.4)},
	{"skin": Color(0.84, 0.65, 0.48), "hair": Color(0.2, 0.18, 0.12), "vest": Color(0.29, 0.37, 0.2), "pants": Color(0.31, 0.35, 0.22)},
	{"skin": Color(0.97, 0.8, 0.62), "hair": Color(0.09, 0.09, 0.11), "vest": Color(0.16, 0.15, 0.19), "pants": Color(0.16, 0.15, 0.19)},
	{"skin": Color(0.98, 0.8, 0.66), "hair": Color(0.38, 0.21, 0.1), "vest": Color(0.48, 0.3, 0.16), "pants": Color(0.2, 0.22, 0.3)},
	{"skin": Color(0.64, 0.68, 0.74), "hair": Color(0.3, 0.32, 0.36), "vest": Color(0.5, 0.54, 0.6), "pants": Color(0.4, 0.44, 0.5)},
]

## Where the hands hold each gun (gun-local space): [rear grip, front grip].
const GRIPS := [
	[Vector2(3.5, 6), Vector2(6, 8.5)],      # Pistol
	[Vector2(8, 9), Vector2(18, 5)],         # Uzi
	[Vector2(4.5, 7), Vector2(29, 2.5)],     # AK-47
	[Vector2(1, 4), Vector2(25, 3.5)],       # Shotgun
	[Vector2(3.5, 6), Vector2(22, 4.5)],     # Sniper
	[Vector2(9, 10), Vector2(24, 9)],        # Rocket
	[Vector2(2, 6), Vector2(26, 2.5)],       # M14
	[Vector2(10, 8), Vector2(21, 3.5)],      # Bullpup
	[Vector2(3, 7), Vector2(28, 3.5)],       # Burst Rifle
	[Vector2(2.5, 8), Vector2(28, 5.5)],     # Heavy Sniper
	[Vector2(2.5, 10), Vector2(16.5, 9.5)],  # Minigun
	[Vector2(2.5, 7), Vector2(29, 7)],       # Flamethrower
	[Vector2(2.5, 7.5), Vector2(27.5, 8)],   # Grenade Launcher
	[Vector2(2.5, 8), Vector2(22, 6)],       # Railgun
]

# ---------------------------------------------------------------- shape helpers

## Mirrors a flat [x, y, x, y...] list by the facing direction.
static func _m(f: float, arr: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, arr.size(), 2):
		out.append(Vector2(arr[i] * f, arr[i + 1]))
	return out

## A rect given for facing right, mirrored when facing left.
static func _mr(f: float, x: float, y: float, w: float, h: float) -> Rect2:
	return Rect2(x if f > 0.0 else -x - w, y, w, h)

static func rrect(r: Rect2, rad: float) -> PackedVector2Array:
	rad = minf(rad, minf(r.size.x, r.size.y) * 0.5)
	var cs := [Vector2(r.end.x - rad, r.position.y + rad), Vector2(r.end.x - rad, r.end.y - rad),
		Vector2(r.position.x + rad, r.end.y - rad), Vector2(r.position.x + rad, r.position.y + rad)]
	var pts := PackedVector2Array()
	for k in 4:
		for i in 4:
			var a: float = -PI / 2.0 + k * PI / 2.0 + (PI / 2.0) * i / 3.0
			pts.append(cs[k] + Vector2(cos(a), sin(a)) * rad)
	return pts

static func ellipse(c: Vector2, rx: float, ry: float, n: int = 18) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts

## Upper half of an ellipse (helmets, hair caps).
static func dome(c: Vector2, rx: float, ry: float, n: int = 14) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n + 1:
		var a := PI + PI * i / n
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts

static func poly(ci: CanvasItem, pts: PackedVector2Array, fill: Color, w: float = OW) -> void:
	ci.draw_colored_polygon(pts, fill)
	if w > 0.0:
		var closed := pts.duplicate()
		closed.append(pts[0])
		ci.draw_polyline(closed, OL, w, true)

static func circle(ci: CanvasItem, c: Vector2, r: float, fill: Color, w: float = OW) -> void:
	if w > 0.0:
		ci.draw_circle(c, r + w * 0.6, OL)
	ci.draw_circle(c, r, fill)

## A rounded "sausage" limb with an outline.
static func limb(ci: CanvasItem, a: Vector2, b: Vector2, w: float, fill: Color) -> void:
	var ow := w + OW * 1.6
	ci.draw_line(a, b, OL, ow)
	ci.draw_circle(a, ow * 0.5, OL)
	ci.draw_circle(b, ow * 0.5, OL)
	ci.draw_line(a, b, fill, w)
	ci.draw_circle(a, w * 0.5, fill)
	ci.draw_circle(b, w * 0.5, fill)

# ---------------------------------------------------------------- soldier

## Draws the whole soldier. p is a Player (reads aim, hat, team, flying, ...).
static func draw(ci: CanvasItem, p) -> void:
	var f := 1.0 if p.aim.x >= 0.0 else -1.0
	var idx: int = clampi(p.hat, 0, CHARACTERS.size() - 1)
	var ch: Dictionary = CHARACTERS[idx]
	var shirt: Color = p.color()
	var t: float = p.anim_t
	var on_floor: bool = absf(p.velocity.y) < 5.0 and not p.flying
	var walking: bool = on_floor and absf(p.velocity.x) > 30.0
	var swing := sin(t * 15.0) * 6.0 if walking else 0.0
	if p.invuln:
		ci.draw_circle(Vector2(0, -9), 48.0, Color(1, 1, 1, 0.16 + 0.08 * sin(t * 10.0)))
	if p.carry_flag >= 0:
		_carried_flag(ci, f, p.carry_flag, t)
	_jetpack(ci, f, p.flying, t, p.boost)
	# Legs
	var fb := Vector2(-4 * f + swing, 25)
	var ff := Vector2(4 * f - swing, 25)
	if not on_floor:
		fb = Vector2(-8 * f, 23)
		ff = Vector2(1 * f, 25)
	_leg(ci, Vector2(-4 * f, 11), fb, (ch["pants"] as Color).darkened(0.18), f)
	_leg(ci, Vector2(4 * f, 11), ff, ch["pants"], f)
	_torso(ci, f, shirt, ch, idx)
	if p.armor > 0.0:
		_armor(ci, f)
	_head(ci, p, f, ch, idx, t)
	_arms_and_gun(ci, p, f, shirt)
	if p.flash_t > 0.0:
		ci.draw_circle(HEAD, HEAD_R + 1.0, Color(1, 1, 1, 0.6))
		ci.draw_colored_polygon(rrect(Rect2(-12, -16, 24, 30), 6), Color(1, 1, 1, 0.6))

static func _jetpack(ci: CanvasItem, f: float, flying: bool, t: float, boost: bool = false) -> void:
	var jx := -13.0 * f
	poly(ci, rrect(Rect2(jx - 5.5, -15, 11, 23), 4), Color(0.5, 0.53, 0.58))
	ci.draw_rect(Rect2(jx - 4.5, -7, 9, 2.5), Color(0.3, 0.95, 1.0) if boost else Color(0.96, 0.76, 0.2))
	ci.draw_rect(Rect2(jx - 4 if f > 0.0 else jx + 1.5, -12, 2.5, 16), Color(1, 1, 1, 0.2))
	poly(ci, rrect(Rect2(jx - 3.5, 7.5, 7, 5), 2), Color(0.22, 0.22, 0.25), 1.2)
	if flying:
		# Fuel Cell boost burns blue.
		var outer := Color(0.2, 0.6, 1.0) if boost else Color(1, 0.45, 0.1)
		var mid := Color(0.55, 0.9, 1.0) if boost else Color(1, 0.85, 0.3)
		var fl := 18.0 + sin(t * 40.0) * 4.0 + randf() * 6.0
		if boost:
			fl *= 1.3
		ci.draw_colored_polygon(PackedVector2Array([Vector2(jx - 4, 12.5), Vector2(jx + 4, 12.5), Vector2(jx, 12.5 + fl)]), outer)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(jx - 2.8, 12.5), Vector2(jx + 2.8, 12.5), Vector2(jx, 12.5 + fl * 0.65)]), mid)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(jx - 1.4, 12.5), Vector2(jx + 1.4, 12.5), Vector2(jx, 12.5 + fl * 0.35)]), Color(1, 1, 0.9))

static func _carried_flag(ci: CanvasItem, f: float, team: int, t: float) -> void:
	var fc: Color = [Color(0.88, 0.24, 0.2), Color(0.22, 0.46, 0.95)][team & 1]
	var fx := -20.0 * f
	var wave := sin(t * 10.0) * 4.0
	ci.draw_line(Vector2(fx, 12), Vector2(fx, -74), OL, 4.5)
	ci.draw_line(Vector2(fx, 12), Vector2(fx, -74), Color(0.9, 0.9, 0.85), 2.5)
	poly(ci, PackedVector2Array([Vector2(fx, -74), Vector2(fx - f * 32, -66 + wave), Vector2(fx, -54)]), fc, 1.8)

static func _leg(ci: CanvasItem, hip: Vector2, foot: Vector2, col: Color, f: float) -> void:
	limb(ci, hip, foot, 7.5, col)
	poly(ci, rrect(Rect2(foot.x - 5.5 + f * 1.5, foot.y - 1.5, 11, 6), 2.5), BOOT, 1.8)

static func _torso(ci: CanvasItem, f: float, shirt: Color, ch: Dictionary, idx: int) -> void:
	poly(ci, rrect(Rect2(-11, -16, 22, 29), 6), shirt)
	ci.draw_colored_polygon(rrect(_mr(f, -10, -14, 6, 25), 3), Color(0, 0, 0, 0.14))
	var vest: Color = ch["vest"]
	if idx == UNIT7:
		# Armor plate with a power core.
		poly(ci, rrect(Rect2(-8, -14, 16, 20), 4), vest, 1.6)
		ci.draw_circle(Vector2(1.5 * f, -5), 3.2, Color(0.3, 0.95, 1.0))
		ci.draw_circle(Vector2(1.5 * f, -5), 5.0, Color(0.3, 0.95, 1.0, 0.25))
	else:
		# Chest rig: two straps and pouches, so the shirt (team) color stays visible.
		ci.draw_line(Vector2(-6 * f, -15), Vector2(4 * f, 6), vest, 3.0)
		ci.draw_line(Vector2(6 * f, -15), Vector2(-3 * f, 6), vest.darkened(0.12), 3.0)
		poly(ci, rrect(_mr(f, 2, -1, 6.5, 7), 1.5), vest.darkened(0.12), 1.0)
		poly(ci, rrect(_mr(f, -7.5, -1, 5.5, 7), 1.5), vest.darkened(0.2), 1.0)
		ci.draw_line(Vector2(-8, -13), Vector2(-8, -3), Color(1, 1, 1, 0.12) if f < 0 else Color(0, 0, 0, 0), 2.0)
	# Belt + buckle
	poly(ci, rrect(Rect2(-11, 6.5, 22, 5), 2), Color(0.24, 0.17, 0.1), 1.6)
	ci.draw_rect(Rect2(2 * f - 2, 7.3, 4, 3.4), Color(0.88, 0.72, 0.3))

## Armor vest (from an Armor item): a steel-blue plate over the chest.
static func _armor(ci: CanvasItem, f: float) -> void:
	var a := Color(0.36, 0.46, 0.6)
	poly(ci, rrect(Rect2(-8.5, -15, 17, 20), 4.5), a, 1.4)
	ci.draw_line(Vector2(-5.5, -8), Vector2(5.5, -8), a.darkened(0.3), 1.4)
	ci.draw_line(Vector2(-5.5, -2), Vector2(5.5, -2), a.darkened(0.3), 1.4)
	ci.draw_rect(_mr(f, 2, -13, 4, 3), Color(1, 1, 1, 0.3))

static func _arms_and_gun(ci: CanvasItem, p, f: float, shirt: Color) -> void:
	var wid: int = p.weapon_id()
	var g: Array = GRIPS[clampi(wid, 0, GRIPS.size() - 1)]
	# Rotate to the aim, then flip the gun's own y axis when facing left. (draw_set_transform
	# would flip after rotating, which mirrors the aim angle and points the gun the wrong way.)
	ci.draw_set_transform_matrix(Transform2D(p.aim.angle(), Vector2(1, f), 0.0, Vector2(0, -6) - p.aim * p.recoil))
	limb(ci, Vector2(-1, -2), g[1], 4.0, shirt.darkened(0.22))   # far arm, behind the gun
	circle(ci, g[1], 2.8, GLOVE, 1.4)
	W.draw_gun(ci, wid, p.anim_t, p.spin_rot)
	limb(ci, Vector2(-3, 1), g[0], 4.6, shirt)                    # near arm, on top
	circle(ci, g[0], 3.1, GLOVE, 1.4)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# ---------------------------------------------------------------- heads

static func _head(ci: CanvasItem, p, f: float, ch: Dictionary, idx: int, t: float) -> void:
	_head_back(ci, f, ch, idx, t)
	if idx == UNIT7:
		poly(ci, rrect(Rect2(-15, -44, 30, 30), 9), ch["skin"])
		ci.draw_colored_polygon(rrect(_mr(f, -13, -42, 7, 26), 4), Color(0, 0, 0, 0.12))
	else:
		circle(ci, HEAD, HEAD_R, ch["skin"])
		ci.draw_colored_polygon(ellipse(Vector2(-6 * f, -27), 8, 11), Color(0, 0, 0, 0.07))
		circle(ci, Vector2(-12 * f, -26), 3.6, ch["skin"], 1.3)
		ci.draw_circle(Vector2(-12 * f, -26), 1.5, (ch["skin"] as Color).darkened(0.2))
	_face(ci, p, f, ch, idx, t)
	_head_front(ci, f, ch, idx, t)

static func _face(ci: CanvasItem, p, f: float, ch: Dictionary, idx: int, t: float) -> void:
	var skin: Color = ch["skin"]
	if idx == UNIT7:
		poly(ci, rrect(_mr(f, -1, -36, 16, 10), 3.5), Color(0.07, 0.09, 0.13))
		var ex := (7.0 + sin(t * 1.7) * 3.5) * f
		ci.draw_circle(Vector2(ex, -31), 5.0, Color(0.3, 0.95, 1.0, 0.25))
		ci.draw_circle(Vector2(ex, -31), 2.6, Color(0.5, 1.0, 1.0))
		for i in 3:
			ci.draw_line(Vector2((5 + i * 3) * f, -22), Vector2((5 + i * 3) * f, -18), OL, 1.4)
		return
	ci.draw_circle(Vector2(10 * f, -22), 3.0, Color(1, 0.35, 0.35, 0.18))
	if idx == SHADE:
		ci.draw_colored_polygon(_m(f, [-3, -33, 15, -34, 15, -26, -3, -26]), Color(0.18, 0.28, 0.12, 0.75))
	if idx == ACE:
		# Sunglasses instead of eyes.
		poly(ci, rrect(_mr(f, 5.5, -32, 10, 6.5), 2), Color(0.07, 0.07, 0.09), 1.4)
		poly(ci, rrect(_mr(f, -2.5, -31.5, 6.5, 5.5), 2), Color(0.07, 0.07, 0.09), 1.4)
		ci.draw_line(Vector2(4 * f, -30), Vector2(5.5 * f, -30), OL, 1.6)
		ci.draw_line(Vector2(8 * f, -27), Vector2(11 * f, -31), Color(1, 1, 1, 0.55), 1.3)
	else:
		var blink := fmod(t + float(p.peer_id) * 0.37, 3.4) < 0.12
		var look := Vector2(0.8 * f, clampf(p.aim.y, -1.0, 1.0) * 1.2)
		var ry := 3.0 if idx == SHADE else 4.6
		for e in [[Vector2(1.0 * f, -28.5), 3.1], [Vector2(9.2 * f, -28.5), 3.8]]:
			var c: Vector2 = e[0]
			var rx: float = e[1]
			if blink:
				ci.draw_line(c - Vector2(rx, 0), c + Vector2(rx, 0), OL, 1.6)
			else:
				poly(ci, ellipse(c, rx, ry, 14), Color.WHITE, 0.9)
				ci.draw_circle(c + look, 2.3, Color(0.1, 0.1, 0.12))
				ci.draw_circle(c + look + Vector2(-0.7, -1.0), 0.8, Color.WHITE)
		if idx == NOVA and not blink:
			ci.draw_line(Vector2(11.5 * f, -32.5), Vector2(13.8 * f, -34), OL, 1.4)
	# Brows: lower toward the nose; angrier while shooting.
	var bc: Color = ch["hair"]
	var dy := 1.2 if p.shooting else 0.0
	ci.draw_line(Vector2(-2.5 * f, -36.5), Vector2(4 * f, -35 + dy), bc, 1.8)
	ci.draw_line(Vector2(5.5 * f, -35 + dy), Vector2(13 * f, -37), bc, 1.8)
	# Nose
	ci.draw_circle(Vector2(13.8 * f, -25), 1.5, skin.darkened(0.22))
	# Mouth
	if p.shooting:
		poly(ci, ellipse(Vector2(8.5 * f, -19.5), 2.4, 1.8, 10), Color(0.45, 0.08, 0.1), 1.2)
	elif idx == ACE:
		poly(ci, _m(f, [4, -21, 12, -21.5, 10.5, -18.3, 6, -18.5]), Color.WHITE, 1.3)
	else:
		ci.draw_line(Vector2(5 * f, -20), Vector2(10.5 * f, -20.8), OL, 1.6)

static func _head_back(ci: CanvasItem, f: float, ch: Dictionary, idx: int, t: float) -> void:
	match idx:
		NOVA:
			poly(ci, ellipse(Vector2(-3.5 * f, -29), 16.5, 15.5), ch["hair"])
		FROST:
			poly(ci, ellipse(Vector2(-1.5 * f, -29.5), 19.5, 18.5), ch["vest"])
		SHADE:
			_leaves(ci, f, t, [[-14, -34, 7], [-15, -24, 6], [-10, -42, 7], [-2, -45, 7], [-12, -16, 5]])
		RONIN:
			var tip := Vector2(-27 * f, -34 + sin(t * 12.0) * 3.0)
			var tip2 := Vector2(-24 * f, -27 - sin(t * 12.0 + 1.0) * 2.5)
			limb(ci, Vector2(-13 * f, -36), tip, 3.0, Color(0.82, 0.16, 0.15))
			limb(ci, Vector2(-13 * f, -35), tip2, 3.0, Color(0.7, 0.12, 0.12))

static func _head_front(ci: CanvasItem, f: float, ch: Dictionary, idx: int, t: float) -> void:
	var hair: Color = ch["hair"]
	match idx:
		SARGE:
			var helm := Color(0.36, 0.42, 0.24)
			poly(ci, dome(Vector2(0, -33), 17.5, 13.5), helm)
			ci.draw_circle(Vector2(-7 * f, -40), 3.2, helm.darkened(0.25))
			ci.draw_circle(Vector2(4 * f, -43), 2.6, helm.darkened(0.25))
			ci.draw_circle(Vector2(10 * f, -37), 2.2, helm.lightened(0.15))
			poly(ci, rrect(Rect2(-18.5, -35, 37, 5), 2.5), helm.darkened(0.12))
			ci.draw_line(Vector2(-10 * f, -31), Vector2(3 * f, -15), Color(0.27, 0.22, 0.13), 1.6)
			poly(ci, _m(f, [4, -23, 9, -24.5, 15, -23, 15.5, -20.3, 10, -21.6, 4.5, -20]), hair, 1.4)
		NOVA:
			poly(ci, dome(Vector2(-1 * f, -32), 16, 12.5), hair)
			poly(ci, _m(f, [-2, -40, 8, -43, 16.5, -36, 14, -30, 10.5, -35, 6, -33, 2, -36.5]), hair, 1.6)
			ci.draw_line(Vector2(-14 * f, -37.5), Vector2(14 * f, -40.5), OL, 2.6)
			circle(ci, Vector2(3 * f, -40), 3.8, Color(1, 0.72, 0.22), 1.6)
			circle(ci, Vector2(11 * f, -40.8), 3.8, Color(1, 0.72, 0.22), 1.6)
			ci.draw_circle(Vector2(2 * f, -41.2), 1.1, Color(1, 1, 1, 0.8))
			ci.draw_circle(Vector2(10 * f, -42), 1.1, Color(1, 1, 1, 0.8))
		BRICK:
			poly(ci, _m(f, [-6, -25, -3, -17, 3, -12.5, 10, -12.5, 15, -16.5, 15.8, -21.5, 12.5, -19, 9, -17.5, 5, -18, 2, -21.5]), hair, 1.6)
			var yel := Color(0.98, 0.78, 0.16)
			poly(ci, dome(Vector2(0, -34), 16.5, 12.5), yel)
			ci.draw_line(Vector2(-2 * f, -46), Vector2(-2 * f, -35), yel.darkened(0.25), 3.0)
			poly(ci, rrect(_mr(f, -17.5, -36.5, 39, 4.5), 2), yel.darkened(0.1), 1.8)
			ci.draw_line(Vector2(-6 * f, -27), Vector2(9 * f, -17), OL, 1.5)
			circle(ci, Vector2(9.5 * f, -17), 1.8, Color(0.2, 0.2, 0.22), 1.2)
		FROST:
			# Fur trim around the hood opening (open at the chin, where the scarf is).
			var fc := Vector2(0.5 * f, -29)
			var a0 := PI * 0.55
			ci.draw_arc(fc, 16.0, a0, a0 + PI * 1.9, 30, OL, 8.0)
			for i in 15:
				var a := a0 + PI * 1.9 * i / 14.0
				ci.draw_circle(fc + Vector2(cos(a), sin(a)) * 16.0, 2.9, Color(0.97, 0.97, 0.99) if i % 2 == 0 else Color(0.87, 0.89, 0.93))
			var red := Color(0.82, 0.2, 0.2)
			red = Color(0.7, 0.16, 0.18)
			poly(ci, _m(f, [-6, -15, -14, -8, -10, -6, -3, -12]), red.darkened(0.12), 1.4)
			poly(ci, rrect(_mr(f, -8, -19, 22, 7), 3.5), red, 1.4)
			for i in 4:
				ci.draw_line(Vector2((-4 + i * 4.5) * f, -18), Vector2((-4 + i * 4.5) * f, -13), red.darkened(0.25), 1.2)
		SHADE:
			_leaves(ci, f, t, [[-4, -43, 6], [6, -44, 6], [13, -39, 5], [-11, -38, 5]])
		RONIN:
			poly(ci, dome(Vector2(-0.5 * f, -32.5), 16, 11.5), hair)
			poly(ci, _m(f, [-15, -33, -9, -33, -9, -24, -14, -25]), hair, 1.6)
			circle(ci, Vector2(-3 * f, -46), 5.0, hair)
			ci.draw_rect(Rect2(-3 * f - 2.5, -42.5, 5, 2.5), Color(0.82, 0.16, 0.15))
			poly(ci, _m(f, [-15.5, -38.5, 15.5, -37.5, 15.5, -33.5, -15.5, -34.5]), Color(0.82, 0.16, 0.15), 1.6)
			ci.draw_line(Vector2(11 * f, -25.5), Vector2(13.2 * f, -20.5), Color(0.62, 0.3, 0.3), 1.3)
		ACE:
			poly(ci, dome(Vector2(-0.5 * f, -33), 16, 11.5), hair)
			poly(ci, _m(f, [-7, -42, 3, -48, 13, -50, 19.5, -45, 16, -39.5, 9, -40.5, 0, -40]), hair, 1.8)
			ci.draw_line(Vector2(5 * f, -46), Vector2(14 * f, -47), hair.lightened(0.3), 1.6)
			poly(ci, _m(f, [-13, -34, -9, -34, -9.5, -26, -13, -27]), hair, 1.4)
		UNIT7:
			ci.draw_line(Vector2(-6 * f, -44), Vector2(-8 * f, -53), OL, 2.2)
			var on := fmod(t, 1.2) < 0.6
			circle(ci, Vector2(-8 * f, -54), 2.4, Color(1, 0.25, 0.2) if on else Color(0.45, 0.12, 0.1), 1.4)
			circle(ci, Vector2(-12.5 * f, -29), 2.4, Color(0.42, 0.45, 0.5), 1.4)

## Ghillie leaves: [x, y, radius] blobs in a few greens, swaying a little.
static func _leaves(ci: CanvasItem, f: float, t: float, blobs: Array) -> void:
	var greens := [Color(0.27, 0.42, 0.18), Color(0.34, 0.5, 0.2), Color(0.22, 0.34, 0.15)]
	var i := 0
	for b in blobs:
		var sway := sin(t * 2.0 + i) * 0.8
		circle(ci, Vector2(b[0] * f + sway, b[1]), b[2], greens[i % 3], 1.6)
		i += 1
