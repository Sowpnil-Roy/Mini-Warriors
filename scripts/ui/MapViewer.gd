extends Node2D
## Map viewer (developer screen): shows a map with its full scenery, pickups, flags and a few
## soldiers for scale. The camera tours the map by itself. Use with --live to watch scenery
## changes as they are made.
## Keys: 1-5 map, Space: tour on/off, arrows/WASD: move, mouse wheel or +/-: zoom, drag: move,
## G: design gallery, Esc: main menu.
## Dev args: --map=N picks the map, --view=X,Y,ZOOM fixes the camera (for screenshots).

const Maps = preload("res://scripts/game/Maps.gd")
const Scenery = preload("res://scripts/game/Scenery.gd")
const DrawLayer = preload("res://scripts/game/DrawLayer.gd")
const PlayerScript = preload("res://scripts/game/Player.gd")
const W = preload("res://scripts/game/Weapons.gd")

var map_idx := 0
var map: Dictionary
var scenery
var cam: Camera2D
var tour := true
var tour_t := 0.0
var zoom := 0.9
var dragging := false
var hud_label: Label
var soldiers := []

func _ready() -> void:
	map_idx = int(Engine.get_meta("mapviewer_map", 0))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--map="):
			map_idx = int(a.substr(6))
	_load_map()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--view="):
			var v := a.substr(7).split(",")
			tour = false
			cam.position = Vector2(float(v[0]), float(v[1]))
			if v.size() > 2:
				zoom = float(v[2])
	var ui := CanvasLayer.new()
	add_child(ui)
	hud_label = Label.new()
	hud_label.position = Vector2(14, 8)
	hud_label.add_theme_font_size_override("font_size", 17)
	hud_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	hud_label.add_theme_constant_override("outline_size", 5)
	ui.add_child(hud_label)

func _load_map() -> void:
	Engine.set_meta("mapviewer_map", map_idx)
	for c in get_children():
		if not (c is CanvasLayer):
			c.queue_free()
	soldiers.clear()
	map = Maps.get_map(map_idx)
	RenderingServer.set_default_clear_color(map["sky_top"])
	scenery = Scenery.new(map)
	var built: Dictionary = scenery.build()
	for n in built["back"]:
		add_child(n)
	var items = DrawLayer.new()
	items.animate = true
	items.draw_cb = _draw_items
	add_child(items)
	# A few soldiers standing at spawn points, for scale.
	var spawns: Array = map["spawns"]
	for i in mini(6, spawns.size()):
		var p = PlayerScript.new()
		p.mode = PlayerScript.Mode.PREVIEW
		p.position = spawns[i * 2 % spawns.size()] + Vector2(0, 24)
		add_child(p)
		p.set_alive(true)
		p.collision_layer = 0
		p.collision_mask = 0
		p.hat = i
		p.team = i % 2
		p.slots = [[W.AK, W.MINIGUN, W.SNIPER, W.SHOTGUN, W.RAIL, W.BURST][i], -1]
		soldiers.append(p)
	for n in built["front"]:
		add_child(n)
	cam = Camera2D.new()
	var sz: Vector2 = map["size"]
	cam.limit_left = -60
	cam.limit_top = -60
	cam.limit_right = int(sz.x + 60)
	cam.limit_bottom = int(sz.y + 60)
	cam.position = sz * Vector2(0.5, 0.7)
	add_child(cam)
	cam.make_current()

func _draw_items(ci: CanvasItem) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for ft in 2:
		var home: Vector2 = map["flags"][ft]
		var tc: Color = PlayerScript.TEAM_COLORS[ft]
		ci.draw_line(home, home + Vector2(0, -90), Color(0.88, 0.88, 0.82), 4.0)
		var wave := sin(t * 5.0 + ft) * 5.0
		ci.draw_colored_polygon(PackedVector2Array([home + Vector2(2, -88), home + Vector2(46, -78 + wave),
			home + Vector2(42, -62 + wave), home + Vector2(2, -56)]), tc)
	for pk in map["pickups"]:
		var pos: Vector2 = pk[0] + Vector2(0, sin(t * 3.0 + pk[0].x) * 4.0)
		var id: int = pk[1]
		if W.is_item(id):
			ci.draw_circle(pos, 24.0, Color(0.6, 1, 0.6, 0.2))
			ci.draw_set_transform(pos, 0.0, Vector2.ONE)
			W.draw_item(ci, id, t)
		else:
			ci.draw_circle(pos, 26.0, Color(1, 1, 0.6, 0.2))
			ci.draw_set_transform(pos + Vector2(-float(W.get_def(id)["len"]) * 0.38, 0), 0.0, Vector2(0.9, 0.9))
			W.draw_gun(ci, id, t)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _process(delta: float) -> void:
	var sz: Vector2 = map["size"]
	if tour:
		tour_t += delta
		cam.position = Vector2(sz.x * 0.5 + sin(tour_t * 0.09) * (sz.x * 0.5 - 500.0),
			sz.y * 0.55 + cos(tour_t * 0.14) * sz.y * 0.3)
	var mv := Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
	if Input.is_key_pressed(KEY_A): mv.x -= 1.0
	if Input.is_key_pressed(KEY_D): mv.x += 1.0
	if Input.is_key_pressed(KEY_W): mv.y -= 1.0
	if Input.is_key_pressed(KEY_S): mv.y += 1.0
	if mv != Vector2.ZERO:
		tour = false
		cam.position += mv * 900.0 * delta / zoom
	var vp := get_viewport_rect().size
	var half := vp / (2.0 * zoom)
	cam.position = Vector2(clampf(cam.position.x, -60 + half.x, sz.x + 60 - half.x), clampf(cam.position.y, -60 + half.y, sz.y + 60 - half.y))
	cam.zoom = Vector2.ONE * zoom
	scenery.update(cam.get_screen_center_position())
	for p in soldiers:
		p.aim = Vector2(1 if p.team == 0 else -1, sin(tour_t + p.position.x) * 0.2).normalized()
	hud_label.text = "MAP VIEWER - %d. %s   |  1-5: map  Space: tour %s  WASD/drag: move  wheel/+/-: zoom  G: gallery  Esc: menu" % [
		map_idx + 1, map["name"], "ON" if tour else "OFF"]

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode >= KEY_1 and event.keycode <= KEY_5:
			map_idx = event.keycode - KEY_1
			_load_map()
		elif event.keycode == KEY_SPACE:
			tour = not tour
		elif event.keycode == KEY_EQUAL or event.keycode == KEY_KP_ADD:
			zoom = minf(2.0, zoom * 1.15)
		elif event.keycode == KEY_MINUS or event.keycode == KEY_KP_SUBTRACT:
			zoom = maxf(0.2, zoom / 1.15)
		elif event.keycode == KEY_G:
			get_tree().change_scene_to_file("res://scenes/DesignGallery.tscn")
		elif event.keycode == KEY_ESCAPE:
			get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			zoom = minf(2.0, zoom * 1.1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			zoom = maxf(0.2, zoom / 1.1)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			dragging = event.pressed
			if dragging:
				tour = false
	elif event is InputEventMouseMotion and dragging:
		cam.position -= event.relative / zoom
