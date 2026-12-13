extends Control
## Design gallery (developer screen). Two pages:
##  - Characters: every character, team looks, poses and the map layouts.
##  - Arsenal: every gun, grenade and item, and soldiers holding the new guns.
## Use with --live to watch design changes as they are made.
## Keys: Tab switches page, 1-5 play that map with bots, M opens the Map Viewer, Esc goes to the main menu.
## Start on the arsenal page with the user arg --page=arsenal.

const PlayerScript = preload("res://scripts/game/Player.gd")
const W = preload("res://scripts/game/Weapons.gd")
const Maps = preload("res://scripts/game/Maps.gd")

const SOLDIER_SCALE := 2.3
const ROW1_Y := 255.0
const PAGE_NAMES := ["Characters", "Arsenal"]

var font: Font
var page := 1
var pages := []      # one Node2D per page holding its soldiers
var soldiers := []   # [player node, label, page]
var knifer = null
var knife_t := 0.0

func _ready() -> void:
	font = ThemeDB.fallback_font
	RenderingServer.set_default_clear_color(Color(0.1, 0.12, 0.18))
	for a in OS.get_cmdline_user_args():
		if a == "--page=characters":
			page = 0
		elif a == "--page=arsenal":
			page = 1
	for i in PAGE_NAMES.size():
		var n := Node2D.new()
		add_child(n)
		pages.append(n)
	_build_characters_page()
	_build_arsenal_page()
	_show_page()

func _build_characters_page() -> void:
	# Row 1: every character, each in a different shirt color.
	var guns := [W.AK, W.SNIPER, W.SHOTGUN, W.UZI, W.M14, W.PISTOL, W.BULLPUP, W.ROCKET]
	for h in PlayerScript.HAT_NAMES.size():
		_soldier(0, Vector2(85 + h * 158, ROW1_Y), PlayerScript.HAT_NAMES[h], SOLDIER_SCALE, func(p):
			p.hat = h
			p.color_idx = (h * 3 + 1) % PlayerScript.COLORS.size()
			p.slots = [guns[h], -1])
	# Row 2: team colors and poses.
	var y2 := 470.0
	_soldier(0, Vector2(60, y2), "Red walk", 1.45, func(p):
		p.team = 0; p.hat = 0; p.velocity = Vector2(120, 0); p.slots = [W.UZI, -1])
	_soldier(0, Vector2(160, y2), "Blue fly", 1.45, func(p):
		p.team = 1; p.hat = 1; p.flying = true; p.velocity = Vector2(0, -200); p.slots = [W.SHOTGUN, -1])
	_soldier(0, Vector2(260, y2), "Flag", 1.45, func(p):
		p.team = 0; p.hat = 2; p.carry_flag = 1; p.slots = [W.PISTOL, -1])
	knifer = _soldier(0, Vector2(360, y2), "Knife", 1.45, func(p):
		p.team = 1; p.hat = 5; p.slots = [W.M14, -1])
	_soldier(0, Vector2(460, y2), "Shield", 1.45, func(p):
		p.team = 0; p.hat = 6; p.invuln = true; p.slots = [W.ROCKET, -1])
	_soldier(0, Vector2(560, y2), "Shooting", 1.45, func(p):
		p.team = 1; p.hat = 3; p.shooting = true; p.slots = [W.AK, -1])
	_soldier(0, Vector2(660, y2), "Armor", 1.45, func(p):
		p.team = 0; p.hat = 4; p.armor = 100.0; p.slots = [W.BURST, -1])
	_soldier(0, Vector2(760, y2), "Burning", 1.45, func(p):
		p.team = 1; p.hat = 7; p.burning = true; p.slots = [W.PISTOL, -1])
	_soldier(0, Vector2(860, y2), "Fuel Cell", 1.45, func(p):
		p.team = 0; p.hat = 1; p.flying = true; p.boost = true; p.velocity = Vector2(0, -200); p.slots = [W.GL, -1])

func _build_arsenal_page() -> void:
	# Bottom row: soldiers holding the new guns.
	var y := 640.0
	var rows := [
		["Minigun", W.MINIGUN, 0, true], ["Flamethrower", W.FLAME, 2, false], ["Railgun", W.RAIL, 7, false],
		["Heavy Sniper", W.HEAVY, 4, false], ["Gren. Launcher", W.GL, 5, false], ["Bullpup", W.BULLPUP, 1, false],
		["Burst Rifle", W.BURST, 3, false], ["AK-47", W.AK, 6, false],
	]
	for i in rows.size():
		var r: Array = rows[i]
		_soldier(1, Vector2(90 + i * 150, y), r[0], 1.6, func(p):
			p.hat = r[2]
			p.color_idx = (i * 3 + 2) % PlayerScript.COLORS.size()
			p.shooting = r[3]
			p.slots = [r[1], -1])

func _soldier(pg: int, pos: Vector2, label: String, k: float, setup: Callable):
	var p = PlayerScript.new()
	p.mode = PlayerScript.Mode.PREVIEW
	p.scale = Vector2.ONE * k
	p.position = pos
	pages[pg].add_child(p)
	p.set_alive(true)
	p.collision_layer = 0
	p.collision_mask = 0
	setup.call(p)
	soldiers.append([p, label, pg])
	return p

func _show_page() -> void:
	for i in pages.size():
		pages[i].visible = i == page

func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for s in soldiers:
		var p = s[0]
		p.aim = Vector2(1, sin(t * 1.2 + p.position.x) * 0.25).normalized()
	knife_t -= delta
	if knife_t <= 0.0 and knifer:
		knife_t = 0.9
		knifer.on_melee()
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode >= KEY_1 and event.keycode <= KEY_5:
			Net.start_practice(5, Settings.practice_mode, event.keycode - KEY_1)
		elif event.keycode == KEY_TAB:
			page = (page + 1) % PAGE_NAMES.size()
			_show_page()
		elif event.keycode == KEY_M:
			get_tree().change_scene_to_file("res://scenes/MapViewer.tscn")
		elif event.keycode == KEY_ESCAPE:
			get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if Rect2(size.x - 250, 10, 230, 36).has_point(event.position):
			page = (page + 1) % PAGE_NAMES.size()
			_show_page()

func _text(pos: Vector2, t: String, sz: int, col: Color = Color.WHITE, center: bool = true) -> void:
	var p := pos
	if center:
		p.x -= font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x / 2.0
	draw_string(font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)

func _draw() -> void:
	var s := size
	_text(Vector2(20, 34), "DESIGN GALLERY - " + PAGE_NAMES[page].to_upper(), 26, Color(1, 0.65, 0.2), false)
	_text(Vector2(430, 34), "live preview  |  Tab: next page  |  M: map viewer  |  1-5: play a map  |  Esc: menu", 16, Color(0.7, 0.75, 0.85), false)
	var br := Rect2(s.x - 250, 10, 230, 36)
	draw_rect(br, Color(0.25, 0.3, 0.42))
	_text(Vector2(br.get_center().x, br.position.y + 25), "Next: " + PAGE_NAMES[(page + 1) % PAGE_NAMES.size()] + "  (Tab)", 16)
	for sd in soldiers:
		if sd[2] == page:
			_text(sd[0].position + Vector2(0, 30 * sd[0].scale.y + 22), sd[1], 16 if sd[0].scale.x > 2.0 else 14, Color(0.85, 0.88, 0.95))
	if page == 0:
		var tw := (s.x - 40.0 - 4 * 16.0) / 5.0
		for i in Maps.NAMES.size():
			_draw_map_thumb(Rect2(20 + i * (tw + 16), 555, tw, s.y - 555 - 28), i)
	else:
		_draw_arsenal()

func _draw_arsenal() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var spin := t * 25.0
	# Guns: 5 per row
	for i in W.DEFS.size():
		var d: Dictionary = W.DEFS[i]
		var col := i % 5
		var row := i / 5
		var r := Rect2(20 + col * 250, 58 + row * 112, 238, 104)
		draw_rect(r, Color(0.74, 0.79, 0.86))
		var k := 2.1
		var gl := float(d["len"])
		# Center the gun: drawings run from about -20 (stock) to len (muzzle).
		draw_set_transform(Vector2(r.get_center().x - (gl - 20.0) * 0.5 * k, r.position.y + 47), 0.0, Vector2(k, k))
		W.draw_gun(self, i, t, spin)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		_text(Vector2(r.position.x + 8, r.end.y - 10), str(d["name"]), 15, Color(0.08, 0.1, 0.16), false)
		_text(Vector2(r.end.x - 8 - _w(_stats(d), 12), r.end.y - 10), _stats(d), 12, Color(0.25, 0.28, 0.36), false)
	# Grenades + items in the last gun row's empty slot and below
	var y := 418.0
	_text(Vector2(20, y - 8), "GRENADE", 16, Color(1, 0.65, 0.2), false)
	var gdesc := ["Explodes", "Sticks to players and walls", "Cloud of green gas", "Explodes when an enemy gets close"]
	for g in W.GREN.size():
		var r := Rect2(20 + g * 160, y, 150, 120)
		draw_rect(r, Color(0.2, 0.24, 0.33))
		W.draw_grenade(self, g, r.position + Vector2(75, 50), 3.0, t)
		_text(Vector2(r.get_center().x, r.end.y - 26), str(W.GREN[g]["name"]), 16)
		_text(Vector2(r.get_center().x, r.end.y - 8), gdesc[g], 12, Color(0.75, 0.8, 0.9))
	_text(Vector2(680, y - 8), "ITEMS (walk over to pick up)", 16, Color(1, 0.65, 0.2), false)
	var items := [[W.MEDKIT, "+60 HP"], [W.ARMOR, "+50 Armor"], [W.FUEL, "10s unlimited jet"]]
	for n in items.size():
		var r := Rect2(680 + n * 195, y, 185, 120)
		draw_rect(r, Color(0.2, 0.24, 0.33))
		draw_set_transform(r.position + Vector2(92, 50), 0.0, Vector2(2.2, 2.2))
		W.draw_item(self, items[n][0], t)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		_text(Vector2(r.get_center().x, r.end.y - 26), W.item_name(items[n][0]), 16)
		_text(Vector2(r.get_center().x, r.end.y - 8), items[n][1], 12, Color(0.75, 0.8, 0.9))

func _stats(d: Dictionary) -> String:
	if d["proj"] != "":
		return "blast  %.1f/s" % float(d["rate"])
	var dmg := int(d["dmg"]) * int(d["pellets"])
	return "dmg %d  %.1f/s" % [dmg, float(d["rate"])]

func _w(t: String, sz: int) -> float:
	return font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x

func _draw_map_thumb(r: Rect2, index: int) -> void:
	var m: Dictionary = Maps.get_map(index)
	var sz: Vector2 = m["size"]
	var k := minf(r.size.x / sz.x, r.size.y / sz.y)
	var origin := r.position + Vector2((r.size.x - sz.x * k) / 2.0, 0)
	var top: Color = m["sky_top"]
	var bot: Color = m["sky_bottom"]
	var area := Rect2(origin, sz * k)
	draw_polygon(PackedVector2Array([area.position, Vector2(area.end.x, area.position.y), area.end,
		Vector2(area.position.x, area.end.y)]), PackedColorArray([top, top, bot, bot]))
	draw_set_transform(origin, 0.0, Vector2(k, k))
	for sol in m["solids"]:
		if sol["kind"] == "wall":
			continue
		var fill: Color = m["ground"]
		match sol["kind"]:
			"platform":
				fill = m["platform"]
			"rock":
				fill = m["rock"]
			"crate":
				fill = Color(0.6, 0.42, 0.22)
			"building":
				fill = m.get("building", m["rock"])
		var poly: PackedVector2Array = sol["poly"]
		var clipped := Geometry2D.intersect_polygons(poly, PackedVector2Array([Vector2.ZERO, Vector2(sz.x, 0), sz, Vector2(0, sz.y)]))
		for cp in clipped:
			draw_colored_polygon(cp, fill)
	for sp in m["spawns"]:
		draw_circle(sp, 28.0, Color(1, 1, 1, 0.55))
	for pk in m["pickups"]:
		# Guns yellow, items green
		draw_circle(pk[0], 24.0, Color(0.45, 1, 0.45, 0.85) if W.is_item(pk[1]) else Color(1, 0.85, 0.3, 0.85))
	for t in 2:
		var fp: Vector2 = m["flags"][t]
		draw_rect(Rect2(fp + Vector2(-12, -160), Vector2(24, 160)), PlayerScript.TEAM_COLORS[t])
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_rect(area, Color(1, 1, 1, 0.25), false, 2.0)
	_text(Vector2(area.get_center().x, area.end.y + 22), "%d. %s" % [index + 1, m["name"]], 17)
