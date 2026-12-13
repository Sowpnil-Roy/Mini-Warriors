extends RefCounted
## Draws the two top HUD panels: status (health, armor, jet fuel, pause button) and weapon
## (gun, ammo, other gun, grenades). Used by the in-game HUD and by the Controls editor.
## Both draw in a fixed local space (Layout.ELEMENTS sizes) scaled into the given rect.

const UI = preload("res://scripts/ui/UI.gd")
const Icons = preload("res://scripts/ui/Icons.gd")
const W = preload("res://scripts/game/Weapons.gd")

const BG := Color(0.05, 0.06, 0.1, 0.66)
const EDGE := Color(1, 1, 1, 0.14)

## Sample data for the editor preview.
static func sample() -> Dictionary:
	return {"hp": 78.0, "armor": 40.0, "fuel": 64.0, "boost": false, "wid": W.AK, "ammo": 24,
		"reserve": 60, "reloading": false, "other": W.PISTOL, "grenades": 3, "gren_type": 0, "alive": true}

## Live data from a Player.
static func data_of(lp) -> Dictionary:
	var other: int = lp.slots[1 - lp.cur_slot] if lp.slots[1] != -1 else -1
	return {"hp": float(lp.hp), "armor": float(lp.armor), "fuel": float(lp.fuel), "boost": lp.boost,
		"wid": lp.weapon_id(), "ammo": int(lp.ammo[lp.cur_slot]), "reserve": int(lp.reserve[lp.cur_slot]),
		"reloading": lp.reloading, "other": other, "grenades": int(lp.grenades),
		"gren_type": int(lp.gren_type), "alive": lp.alive}

static func _begin(ci: CanvasItem, r: Rect2, base: Vector2) -> float:
	var k := r.size.x / base.x
	ci.draw_set_transform(r.position, 0.0, Vector2(k, k))
	return k

static func _end(ci: CanvasItem) -> void:
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

static func _panel(ci: CanvasItem, size: Vector2, cut: float) -> void:
	var pts := PackedVector2Array([Vector2(cut, 0), Vector2(size.x, 0), Vector2(size.x, size.y - cut),
		Vector2(size.x - cut, size.y), Vector2(0, size.y), Vector2(0, cut)])
	ci.draw_colored_polygon(pts, BG)
	pts.append(pts[0])
	ci.draw_polyline(pts, EDGE, 1.5, true)

static func _text(ci: CanvasItem, pos: Vector2, t: String, fs: int, col: Color, display: bool = true, center: bool = false) -> void:
	var f: Font = UI.DISPLAY if display else UI.BODY
	var p := pos
	if center:
		p.x -= f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x / 2.0
	ci.draw_string_outline(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0, 0, 0, 0.7 * col.a))
	ci.draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)

static func _tw(t: String, fs: int) -> float:
	return UI.DISPLAY.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x

## Rounded bar with a dark track and tick marks.
static func _bar(ci: CanvasItem, r: Rect2, frac: float, col: Color, ticks: int = 0) -> void:
	var rad := r.size.y / 2.0
	ci.draw_colored_polygon(_rrect(r, rad), Color(0, 0, 0, 0.6))
	var f := clampf(frac, 0.0, 1.0)
	if f > 0.0:
		var fr := Rect2(r.position, Vector2(maxf(r.size.y, r.size.x * f), r.size.y))
		ci.draw_colored_polygon(_rrect(fr, rad), col)
		ci.draw_colored_polygon(_rrect(Rect2(fr.position + Vector2(rad * 0.5, 2), Vector2(fr.size.x - rad, r.size.y * 0.3)), r.size.y * 0.15), Color(1, 1, 1, 0.3))
	for i in range(1, ticks):
		var x := r.position.x + r.size.x * i / float(ticks)
		ci.draw_line(Vector2(x, r.position.y + 2), Vector2(x, r.end.y - 2), Color(0, 0, 0, 0.35), 1.5)

static func _rrect(r: Rect2, rad: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var rr := minf(rad, minf(r.size.x, r.size.y) / 2.0)
	var cs := [Vector2(r.end.x - rr, r.position.y + rr), Vector2(r.end.x - rr, r.end.y - rr),
		Vector2(r.position.x + rr, r.end.y - rr), Vector2(r.position.x + rr, r.position.y + rr)]
	for c in 4:
		for k in 5:
			var a := -PI / 2 + c * PI / 2 + k * (PI / 2) / 4.0
			pts.append(cs[c] + Vector2(cos(a), sin(a)) * rr)
	return pts

## Health, armor and jet fuel bars, with the pause button at the right end.
static func draw_status(ci: CanvasItem, r: Rect2, d: Dictionary, t: float) -> void:
	var base: Vector2 = Vector2(330, 78)
	_begin(ci, r, base)
	_panel(ci, base, 12)
	ci.draw_rect(Rect2(12, 0, 60, 3), UI.ORANGE)
	# Health
	var hpf: float = float(d["hp"]) / 100.0
	var hc := Color(0.35, 0.88, 0.4) if hpf > 0.5 else (Color(0.98, 0.75, 0.2) if hpf > 0.25 else Color(0.95, 0.22, 0.2))
	if hpf <= 0.25 and d["alive"]:
		hc = hc.lerp(Color.WHITE, 0.3 * (0.5 + 0.5 * sin(t * 10.0)))
	Icons.draw(ci, "plus", Vector2(22, 26), 24, hc)
	_bar(ci, Rect2(40, 15, 178, 22), hpf, hc, 10)
	var armor: float = d["armor"]
	if armor > 0.0:
		_bar(ci, Rect2(40, 9, 178 * clampf(armor / 100.0, 0.0, 1.0), 5), 1.0, Color(0.72, 0.84, 1.0))
	_text(ci, Vector2(226, 35), str(int(ceil(float(d["hp"])))), 20, Color.WHITE)
	# Jet fuel
	var boost: bool = d["boost"]
	var fc := Color(0.4, 0.95, 1.0) if boost else Color(0.3, 0.66, 1.0)
	Icons.draw(ci, "fire", Vector2(22, 57), 20, fc)
	_bar(ci, Rect2(40, 50, 178, 14), float(d["fuel"]) / 100.0, fc)
	if boost:
		_text(ci, Vector2(226, 64), "MAX", 13, fc)
	# Pause button
	var px: float = base.x - 62.0
	ci.draw_line(Vector2(px, 12), Vector2(px, base.y - 12), Color(1, 1, 1, 0.16), 2.0)
	ci.draw_circle(Vector2(px + 31, 39), 21, Color(1, 1, 1, 0.1))
	Icons.draw(ci, "pause", Vector2(px + 31, 39), 24, Color.WHITE)
	_end(ci)

## Current gun with ammo, the other gun (tap the panel to swap) and grenades.
static func draw_weapon(ci: CanvasItem, r: Rect2, d: Dictionary, t: float) -> void:
	var base: Vector2 = Vector2(320, 78)
	var k := _begin(ci, r, base)
	_panel(ci, base, 12)
	ci.draw_rect(Rect2(base.x - 72, 0, 60, 3), UI.ORANGE)
	var wid: int = d["wid"]
	var def: Dictionary = W.get_def(wid)
	# Gun picture, fitted into a 124 x 44 box
	ci.draw_rect(Rect2(8, 8, 132, 46), Color(1, 1, 1, 0.05))
	var glen: float = float(def["len"])
	var gk := clampf(96.0 / (glen + 18.0), 0.9, 2.1)
	ci.draw_set_transform(r.position + Vector2(74 - glen * 0.42 * gk, 33) * k, 0.0, Vector2(k * gk, k * gk))
	W.draw_gun(ci, wid, t)
	_begin(ci, r, base)
	_text(ci, Vector2(10, 71), str(def["name"]).to_upper(), 11, Color(1, 1, 1, 0.7))
	# Other gun: small, next to a swap icon
	var other: int = d["other"]
	if other != -1:
		Icons.draw(ci, "swap", Vector2(120, 66), 14, UI.GOLD)
		var ol: float = float(W.get_def(other)["len"])
		var ok := clampf(34.0 / ol, 0.4, 0.9)
		ci.draw_set_transform(r.position + Vector2(132, 66) * k, 0.0, Vector2(k * ok, k * ok))
		W.draw_gun(ci, other, t)
		_begin(ci, r, base)
	# Ammo
	var res: int = d["reserve"]
	if d["reloading"]:
		var a := 0.55 + 0.45 * sin(t * 9.0)
		Icons.draw(ci, "reload", Vector2(196, 38), 30, Color(1, 0.85, 0.3, a))
	else:
		var ammo: int = d["ammo"]
		var low: bool = ammo <= int(def["mag"]) / 4
		_text(ci, Vector2(196, 44), "%02d" % ammo, 30, Color(1, 0.45, 0.35) if low else Color.WHITE, true, true)
		_text(ci, Vector2(196, 67), "INF" if res < 0 else str(res), 15, UI.MUTED, true, true)
	# Grenades
	var gx: float = base.x - 42.0
	ci.draw_line(Vector2(gx - 32, 12), Vector2(gx - 32, base.y - 12), Color(1, 1, 1, 0.16), 2.0)
	ci.draw_set_transform(r.position + Vector2(gx, 32) * k, 0.0, Vector2(k, k))
	W.draw_grenade(ci, clampi(int(d["gren_type"]), 0, 3), Vector2.ZERO, 1.8, t)
	_begin(ci, r, base)
	_text(ci, Vector2(gx, 69), "x%d" % int(d["grenades"]), 16, Color.WHITE, true, true)
	_end(ci)
