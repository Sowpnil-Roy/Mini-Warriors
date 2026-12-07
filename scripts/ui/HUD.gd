extends CanvasLayer
## In-game HUD: health/fuel bars, ammo, timer, kill feed, scoreboard, death screen,
## match end screen, pause menu. Also collects input (touch or keyboard/mouse).

const W = preload("res://scripts/game/Weapons.gd")
const TouchScript = preload("res://scripts/ui/TouchControls.gd")
const UI = preload("res://scripts/ui/UI.gd")

var world
var root: Control
var canvas: Control
var touch
var font: Font
var key_actions := []
var feed := []        # [{text, t, mine}]
var notify_text := ""
var notify_t := 0.0
var death_text := ""
var death_t := 0.0
var dead := false
var show_scores := false
var end_rows := []
var end_panel: Control = null
var menu_panel: Control = null
var auto_pick_cd := 0.0

func _ready() -> void:
	layer = 10
	font = ThemeDB.fallback_font
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	canvas = Control.new()
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.draw.connect(_draw_hud)
	root.add_child(canvas)
	touch = TouchScript.new()
	root.add_child(touch)
	var bar := HBoxContainer.new()
	bar.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	bar.position = Vector2(-250, 10)
	bar.size = Vector2(240, 50)
	bar.alignment = BoxContainer.ALIGNMENT_END
	bar.add_theme_constant_override("separation", 8)
	root.add_child(bar)
	bar.add_child(UI.button("Score", func(): show_scores = not show_scores, 18, Vector2(100, 46)))
	bar.add_child(UI.button("Menu", _open_menu, 18, Vector2(100, 46)))

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		for a in ["swap", "grenade", "reload", "pick"]:
			if event.is_action(a):
				key_actions.append(a)
		if event.is_action("scoreboard"):
			show_scores = not show_scores
		if event.keycode == KEY_ESCAPE:
			_open_menu()

## Returns {move: Vector2, aim: Vector2, shoot: bool, actions: Array}
func get_input(local) -> Dictionary:
	var move := Vector2(Input.get_axis("move_left", "move_right"), 0.0)
	if Input.is_action_pressed("fly"):
		move.y = -1.0
	elif Input.is_action_pressed("move_down"):
		move.y = 1.0
	var aim := Vector2.ZERO
	var shoot := false
	var blocked := menu_panel != null or end_panel != null
	if touch.touch_used:
		if touch.left_idx != -1:
			move = touch.left_vec
		aim = touch.last_aim
		shoot = touch.is_firing()
	else:
		aim = world.get_global_mouse_position() - (local.global_position + Vector2(0, -6))
		shoot = Input.is_action_pressed("shoot")
	if blocked:
		shoot = false
		move = Vector2.ZERO
	var actions: Array = key_actions.duplicate()
	key_actions.clear()
	for a in touch.take_actions():
		actions.append(a)
	# Auto pick-up when the second slot is empty (like walking over a gun).
	auto_pick_cd -= get_process_delta_time()
	if local.alive and local.slots[1] == -1 and auto_pick_cd <= 0.0:
		if world.nearest_pickup(local.global_position, 55.0) != null:
			actions.append("pickup")
			auto_pick_cd = 0.6
	for i in actions.size():
		if actions[i] == "pick":
			actions[i] = "pickup"
	return {"move": move, "aim": aim, "shoot": shoot, "actions": actions}

func add_kill_feed(killer: String, victim: String, weapon: String, suicide: bool, mine: bool) -> void:
	var text := "%s  [%s]  %s" % [killer, weapon, victim]
	if suicide:
		text = "%s nijeke marlo [%s]" % [victim, weapon]
	feed.push_front({"text": text, "t": 6.0, "mine": mine})
	if feed.size() > 5:
		feed.pop_back()

func notify(t: String) -> void:
	notify_text = t
	notify_t = 2.0

func show_death(killer: String) -> void:
	dead = true
	death_t = 3.0
	death_text = "%s tomake marlo!" % killer if killer != "" else "Tumi nijeke marle!"

func hide_death() -> void:
	dead = false

func show_match_end(rows: Array) -> void:
	end_rows = rows
	touch.release_all()
	if end_panel:
		end_panel.queue_free()
	end_panel = CenterContainer.new()
	end_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(end_panel)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)
	root.move_child(dim, end_panel.get_index())
	end_panel.tree_exiting.connect(dim.queue_free)
	var panel := UI.panel()
	end_panel.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)
	var title := "Match sesh!"
	if rows.size() > 0:
		title = "Match sesh!  Winner: %s" % rows[0][0]
	vb.add_child(UI.label(title, 30, Color(1, 0.85, 0.3)))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 30)
	vb.add_child(grid)
	for h in ["#", "Name", "Kills", "Deaths"]:
		grid.add_child(UI.label(h, 20, Color(0.7, 0.8, 0.9)))
	var i := 1
	for r in rows:
		var me: bool = r[4] == world.my_id
		var c := Color(1, 1, 0.6) if me else Color.WHITE
		grid.add_child(UI.label(str(i), 20, c))
		grid.add_child(UI.label(str(r[0]), 20, c))
		grid.add_child(UI.label(str(r[1]), 20, c))
		grid.add_child(UI.label(str(r[2]), 20, c))
		i += 1
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 16)
	vb.add_child(hb)
	if world.is_server:
		hb.add_child(UI.button("Abar khelo", func(): world.restart_match(), 22, Vector2(200, 56)))
	else:
		vb.add_child(UI.label("Host abar start korle khela shuru hobe...", 16, Color(0.8, 0.8, 0.8)))
	hb.add_child(UI.button("Leave", func(): Net.leave(), 22, Vector2(160, 56)))

func hide_match_end() -> void:
	if end_panel:
		end_panel.queue_free()
		end_panel = null

func _open_menu() -> void:
	if menu_panel:
		_close_menu()
		return
	touch.release_all()
	menu_panel = CenterContainer.new()
	menu_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(menu_panel)
	var panel := UI.panel()
	menu_panel.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)
	vb.add_child(UI.label("Paused (game choltei thakbe)", 24, Color.WHITE))
	if world.is_server:
		var ips := Lobby.local_ipv4()
		if ips.size() > 0:
			vb.add_child(UI.label("Join IP: " + ", ".join(ips), 18, Color(0.7, 0.95, 0.7)))
	var snd := CheckButton.new()
	snd.text = "Sound"
	snd.button_pressed = Settings.sound_on
	snd.add_theme_font_size_override("font_size", 20)
	snd.toggled.connect(func(v): Settings.sound_on = v; Settings.save())
	vb.add_child(snd)
	vb.add_child(UI.button("Resume", _close_menu, 22, Vector2(260, 56)))
	vb.add_child(UI.button("Leave game", func(): Net.leave(), 22, Vector2(260, 56)))

func _close_menu() -> void:
	if menu_panel:
		menu_panel.queue_free()
		menu_panel = null

func _process(delta: float) -> void:
	notify_t = maxf(0.0, notify_t - delta)
	death_t = maxf(0.0, death_t - delta)
	for f in feed:
		f["t"] -= delta
	while feed.size() > 0 and feed[feed.size() - 1]["t"] <= 0.0:
		feed.pop_back()
	var lp = world.local_player if world else null
	if lp:
		var pk = world.nearest_pickup(lp.global_position, world.PICK_RADIUS) if lp.alive else null
		if pk != null and lp.slots[1] != -1:
			touch.set_button("pick", true, str(W.get_def(pk["weapon"])["name"]))
		else:
			touch.set_button("pick", false)
		touch.set_button("grenade", true, "x%d" % lp.grenades)
		touch.set_button("swap", lp.slots[1] != -1, "")
		touch.visible = lp.alive and end_panel == null and menu_panel == null
	canvas.queue_redraw()

func _text(pos: Vector2, t: String, size: int, col: Color = Color.WHITE, center: bool = false) -> void:
	var p := pos
	if center:
		p.x -= font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x / 2.0
	canvas.draw_string_outline(font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 5, Color(0, 0, 0, 0.75 * col.a))
	canvas.draw_string(font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

func _bar(r: Rect2, frac: float, col: Color) -> void:
	canvas.draw_rect(r, Color(0, 0, 0, 0.5))
	canvas.draw_rect(Rect2(r.position + Vector2(2, 2), Vector2((r.size.x - 4) * clampf(frac, 0, 1), r.size.y - 4)), col)

func _draw_hud() -> void:
	if world == null:
		return
	var s := canvas.size
	var lp = world.local_player
	if lp:
		# Health + fuel
		var hpf: float = lp.hp / 100.0
		var hc := Color(0.3, 0.85, 0.3) if hpf > 0.5 else (Color(0.95, 0.75, 0.2) if hpf > 0.25 else Color(0.95, 0.2, 0.2))
		_bar(Rect2(16, 14, 270, 26), hpf, hc)
		_text(Vector2(24, 34), "HP %d" % int(ceil(lp.hp)), 18)
		_bar(Rect2(16, 44, 270, 14), lp.fuel / 100.0, Color(0.3, 0.7, 1.0))
		_text(Vector2(292, 57), "Jet", 14, Color(0.7, 0.9, 1.0))
		# Weapon + ammo
		var def: Dictionary = W.get_def(lp.weapon_id())
		var res: int = lp.reserve[lp.cur_slot]
		var ammo_t := "%d / %s" % [lp.ammo[lp.cur_slot], "inf" if res < 0 else str(res)]
		if lp.reloading:
			ammo_t = "Reloading..."
		_text(Vector2(16, 88), "%s   %s" % [def["name"], ammo_t], 22, Color(1, 0.95, 0.75))
		var other := ""
		if lp.slots[1] != -1:
			other = "Arekta: " + str(W.get_def(lp.slots[1 - lp.cur_slot])["name"])
		_text(Vector2(16, 114), "Grenade x%d   %s" % [lp.grenades, other], 16, Color(0.85, 0.9, 0.85))
		# Kills / deaths
		_text(Vector2(s.x / 2, 66), "Kill %d   Death %d" % [lp.kills, lp.deaths], 18, Color.WHITE, true)
	# Timer + leader
	var tl := int(ceil(world.time_left))
	_text(Vector2(s.x / 2, 38), "%d:%02d" % [tl / 60, tl % 60], 28, Color.WHITE, true)
	var leader = null
	for p in world.players.values():
		if leader == null or p.kills > leader.kills:
			leader = p
	if leader and leader.kills > 0:
		_text(Vector2(s.x / 2, 90), "1st: %s (%d/%d)" % [leader.pname, leader.kills, int(Net.settings.get("kill_limit", 20))], 15, Color(1, 0.85, 0.3), true)
	# Kill feed
	var y := 84.0
	for f in feed:
		var a := clampf(f["t"], 0.0, 1.0)
		var t: String = f["text"]
		var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		canvas.draw_rect(Rect2(s.x - w - 28, y - 18, w + 16, 26), Color(0.6, 0.1, 0.1, 0.45 * a) if f["mine"] else Color(0, 0, 0, 0.35 * a))
		_text(Vector2(s.x - w - 20, y), t, 17, Color(1, 1, 1, a))
		y += 30.0
	# Notification
	if notify_t > 0.0:
		_text(Vector2(s.x / 2, s.y * 0.3), notify_text, 26, Color(1, 0.9, 0.3, minf(1.0, notify_t)), true)
	# Death screen
	if dead and lp and not lp.alive and end_panel == null:
		canvas.draw_rect(Rect2(Vector2.ZERO, s), Color(0.3, 0, 0, 0.3))
		_text(Vector2(s.x / 2, s.y * 0.42), death_text, 34, Color(1, 0.4, 0.35), true)
		_text(Vector2(s.x / 2, s.y * 0.42 + 44), "Respawn %d..." % int(ceil(death_t)), 24, Color.WHITE, true)
	# Desktop hint
	if not touch.touch_used:
		_text(Vector2(16, s.y - 16), "A/D: move   W/Space: jetpack   Mouse: aim + shoot   Q: swap   G: grenade   E: pick   R: reload   Tab: score", 15, Color(1, 1, 1, 0.7))
	elif lp and lp.alive and lp.slots[1] == -1 and world.nearest_pickup(lp.global_position, 400.0) != null:
		_text(Vector2(s.x / 2, s.y - 30), "Gun er upor diye hete gele auto pick hobe", 15, Color(1, 1, 1, 0.6), true)
	# Scoreboard
	if show_scores and end_panel == null:
		var rows := []
		for p in world.players.values():
			rows.append(p)
		rows.sort_custom(func(a, b): return a.kills > b.kills or (a.kills == b.kills and a.deaths < b.deaths))
		var h := 60.0 + rows.size() * 32.0
		var r := Rect2(s.x / 2 - 260, s.y / 2 - h / 2, 520, h)
		canvas.draw_rect(r, Color(0, 0, 0, 0.7))
		_text(r.position + Vector2(20, 36), "Name", 20, Color(0.7, 0.8, 0.9))
		_text(r.position + Vector2(320, 36), "Kill", 20, Color(0.7, 0.8, 0.9))
		_text(r.position + Vector2(420, 36), "Death", 20, Color(0.7, 0.8, 0.9))
		var yy := r.position.y + 70.0
		for p in rows:
			var c := Color(1, 1, 0.6) if p == lp else Color.WHITE
			canvas.draw_rect(Rect2(r.position.x + 20, yy - 16, 12, 12), p.color())
			_text(Vector2(r.position.x + 40, yy), p.pname + ("" if not p.is_bot else " (bot)"), 19, c)
			_text(Vector2(r.position.x + 320, yy), str(p.kills), 19, c)
			_text(Vector2(r.position.x + 420, yy), str(p.deaths), 19, c)
			yy += 32.0
