extends CanvasLayer
## In-game HUD: status panel (health, armor, jetpack, weapon, grenades), timer and team
## score, kill feed with weapon icons, notifications, death screen, scoreboard, match end
## screen and pause menu. Also collects input (touch or keyboard/mouse).

const W = preload("res://scripts/game/Weapons.gd")
const TouchScript = preload("res://scripts/ui/TouchControls.gd")
const UI = preload("res://scripts/ui/UI.gd")
const Icons = preload("res://scripts/ui/Icons.gd")
const PlayerScript = preload("res://scripts/game/Player.gd")
const Layout = preload("res://scripts/ui/Layout.gd")
const HudDraw = preload("res://scripts/ui/HudDraw.gd")

const PANEL_BG := Color(0.05, 0.06, 0.1, 0.62)

var world
var root: Control
var canvas: Control
var touch
var key_actions := []
var feed := []        # [{killer, victim, kcol, vcol, wid, suicide, t, mine}]
var notify_text := ""
var notify_t := 0.0
var notify_col := Color(1, 0.9, 0.3)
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
	# Dev flags for UI work: open the pause menu / scoreboard at start.
	var args := OS.get_cmdline_user_args()
	if args.has("--hud-menu"):
		_open_menu.call_deferred()
	if args.has("--hud-scores"):
		show_scores = true

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.device != InputEvent.DEVICE_ID_EMULATION:
		# Mouse clicks on the top panels (on a phone, TouchControls handles these taps).
		if event.button_index == MOUSE_BUTTON_LEFT and menu_panel == null and end_panel == null:
			if Layout.pause_rect(Settings.layout, canvas.size).has_point(event.position):
				_open_menu()
				return
			if Layout.rect(Settings.layout, "weapon", canvas.size).has_point(event.position):
				key_actions.append("swap")
				return
	if event is InputEventMouseButton and event.pressed and event.is_action("melee"):
		if menu_panel == null and end_panel == null:
			key_actions.append("melee")
	if event is InputEventKey and event.pressed and not event.echo:
		for a in ["swap", "grenade", "reload", "pick", "melee"]:
			if event.is_action(a):
				key_actions.append(a)
		if event.is_action("scoreboard"):
			show_scores = not show_scores
		if event.is_action("zoom"):
			_cycle_zoom()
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
		# Ignore camera shake (cam.offset) so a shot's kick doesn't knock the aim off the laser.
		aim = world.get_global_mouse_position() - world.cam.offset - (local.global_position + W.SHOULDER)
		shoot = Input.is_action_pressed("shoot")
	if blocked:
		shoot = false
		move = Vector2.ZERO
	var actions: Array = key_actions.duplicate()
	key_actions.clear()
	for a in touch.take_actions():
		match a:
			"pause": _open_menu()
			"score": show_scores = not show_scores
			"zoom": _cycle_zoom()
			_: actions.append(a)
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

## Zoom button: steps the camera out (Layout.ZOOMS) and remembers the choice.
func _cycle_zoom() -> void:
	Settings.zoom_idx = (Settings.zoom_idx + 1) % Layout.ZOOMS.size()
	touch.zoom_idx = Settings.zoom_idx
	Settings.save()

## How far the zoom button zooms the camera out (1 = normal).
func zoom_factor() -> float:
	return Layout.ZOOMS[clampi(Settings.zoom_idx, 0, Layout.ZOOMS.size() - 1)]

func _pcolor(id: int) -> Color:
	var p = world.players.get(id) if world else null
	if p == null:
		return Color.WHITE
	return (p.color() as Color).lightened(0.35)

func add_kill_feed(killer: String, victim: String, _weapon: String, suicide: bool, mine: bool, wid: int = 0, killer_id: int = 0, victim_id: int = 0) -> void:
	feed.push_front({"killer": killer, "victim": victim, "kcol": _pcolor(killer_id), "vcol": _pcolor(victim_id),
		"wid": wid, "suicide": suicide, "t": 6.0, "mine": mine})
	if feed.size() > 5:
		feed.pop_back()

func notify(t: String, col: Color = Color(1, 0.9, 0.3)) -> void:
	notify_text = t
	notify_col = col
	notify_t = 2.5

func show_death(killer: String) -> void:
	dead = true
	death_t = 3.0
	death_text = killer

func hide_death() -> void:
	dead = false

# ---------------------------------------------------------------------------
# Match end and pause menu (real controls, so they can be tapped)

func _overlay() -> Control:
	var o := Control.new()
	o.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(o)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.06, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	o.add_child(dim)
	return o

func show_match_end(rows: Array, scores: Array = [0, 0]) -> void:
	end_rows = rows
	touch.release_all()
	_close_menu()
	if end_panel:
		end_panel.queue_free()
	end_panel = _overlay()
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	end_panel.add_child(cc)
	var teams: bool = world.is_team_mode()
	var ctf: bool = world.is_ctf()
	var title := "Match over!"
	var sub := ""
	var accent := UI.GOLD
	if teams:
		if scores[0] == scores[1]:
			title = "Draw!"
		else:
			var win := 0 if scores[0] > scores[1] else 1
			title = "%s team wins!" % Net.TEAM_NAMES[win]
			accent = PlayerScript.TEAM_COLORS[win].lightened(0.25)
		sub = "%s  %d  :  %d  %s" % [Net.TEAM_NAMES[0], scores[0], scores[1], Net.TEAM_NAMES[1]]
	elif rows.size() > 0:
		title = "%s wins!" % rows[0][0]
		sub = "Match over"
	var panel := UI.panel(accent)
	panel.custom_minimum_size = Vector2(640, 0)
	cc.add_child(panel)
	var v := UI.vbox(12)
	panel.add_child(v)
	var head := UI.hbox(16)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(UI.icon("trophy", 48, accent))
	var hv := UI.vbox(0)
	hv.add_child(UI.title(title, 34, accent))
	if sub != "":
		hv.add_child(UI.label(sub, 18, UI.MUTED, true))
	head.add_child(hv)
	v.add_child(head)
	var table := Control.new()
	var n := mini(rows.size(), 8)
	table.custom_minimum_size = Vector2(0, 34 + n * 36)
	table.draw.connect(func(): _draw_end_table(table, rows, n, teams, ctf))
	v.add_child(table)
	var hb := UI.hbox(16)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(hb)
	if world.is_server:
		hb.add_child(UI.button("Play again", func(): world.restart_match(), 20, Vector2(230, 58), UI.GREEN, "play"))
	else:
		hb.add_child(UI.label("Waiting for the host to start a new match...", 17, UI.MUTED))
	hb.add_child(UI.button("Leave", func(): Net.leave(), 20, Vector2(170, 58), UI.STEEL, "back"))

func _draw_end_table(c: Control, rows: Array, n: int, teams: bool, ctf: bool) -> void:
	var w := c.size.x
	var cols := [["#", 16.0], ["NAME", 60.0], ["KILLS", w - 230.0], ["DEATHS", w - 150.0]]
	if ctf:
		cols = [["#", 16.0], ["NAME", 60.0], ["KILLS", w - 290.0], ["DEATHS", w - 200.0], ["CAPS", w - 90.0]]
	for col in cols:
		c.draw_string(UI.DISPLAY, Vector2(col[1], 20), col[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UI.MUTED)
	for i in n:
		var r: Array = rows[i]
		var y := 34.0 + i * 36.0
		var me: bool = r[4] == world.my_id
		var tc: Color = PlayerScript.TEAM_COLORS[int(r[5]) & 1] if teams else UI.ORANGE
		c.draw_rect(Rect2(0, y, w, 32), Color(1, 1, 1, 0.12) if me else Color(1, 1, 1, 0.04))
		c.draw_rect(Rect2(0, y, 4, 32), tc)
		var rank_col: Color = [UI.GOLD, Color(0.8, 0.84, 0.9), Color(0.85, 0.55, 0.3)][i] if i < 3 else UI.MUTED
		c.draw_string(UI.DISPLAY, Vector2(16, y + 23), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, rank_col)
		c.draw_string(UI.BODY, Vector2(60, y + 24), str(r[0]), HORIZONTAL_ALIGNMENT_LEFT, 280, 22, Color(1, 1, 0.7) if me else Color.WHITE)
		var vals := [str(r[1]), str(r[2])]
		if ctf:
			vals.append(str(r[6]))
		for k in vals.size():
			c.draw_string(UI.DISPLAY, Vector2(cols[k + 2][1], y + 23), vals[k], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)

func hide_match_end() -> void:
	if end_panel:
		end_panel.queue_free()
		end_panel = null

func _open_menu() -> void:
	if menu_panel:
		_close_menu()
		return
	if end_panel:
		return
	touch.release_all()
	menu_panel = _overlay()
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_panel.add_child(cc)
	var panel := UI.panel()
	panel.custom_minimum_size = Vector2(420, 0)
	cc.add_child(panel)
	var v := UI.vbox(14)
	panel.add_child(v)
	v.add_child(UI.header("Paused", "The match keeps running, stay alert!", UI.ORANGE, 30))
	if world.is_server:
		var ips := Lobby.local_ipv4()
		if ips.size() > 0:
			var ipc := UI.card(Color(0.2, 0.5, 0.25, 0.35))
			var iv := UI.hbox(10)
			ipc.add_child(iv)
			iv.add_child(UI.icon("wifi", 22, Color(0.6, 1, 0.6)))
			iv.add_child(UI.label("Join IP:  " + ", ".join(ips), 18, Color(0.7, 1, 0.7)))
			v.add_child(ipc)
	var srow := UI.hbox(12)
	srow.add_child(UI.icon("sound", 26, UI.ORANGE))
	var sl := UI.title("Sound", 18)
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	srow.add_child(sl)
	srow.add_child(UI.switch(Settings.sound_on, func(on): Settings.sound_on = on; Settings.save()))
	v.add_child(srow)
	v.add_child(UI.button("Resume", _close_menu, 22, Vector2(360, 60), UI.GREEN, "play"))
	v.add_child(UI.button("Leave game", func(): Net.leave(), 20, Vector2(360, 56), UI.RED, "power"))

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
		touch.gren_type = lp.gren_type
		touch.swap_ok = lp.slots[1] != -1
		touch.visible = lp.alive and end_panel == null and menu_panel == null
	canvas.queue_redraw()

# ---------------------------------------------------------------------------
# Drawing helpers

func _text(pos: Vector2, t: String, size: int, col: Color = Color.WHITE, center: bool = false, display: bool = false) -> void:
	var f: Font = UI.DISPLAY if display else UI.BODY
	var sz := size if display else int(size * 1.12)
	var p := pos
	if center:
		p.x -= f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x / 2.0
	canvas.draw_string_outline(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 6, Color(0, 0, 0, 0.7 * col.a))
	canvas.draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)

func _tw(t: String, size: int, display: bool = false) -> float:
	var f: Font = UI.DISPLAY if display else UI.BODY
	return f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size if display else int(size * 1.12)).x

## Chamfered panel shape.
func _chamfer(r: Rect2, cut: float, col: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([r.position + Vector2(cut, 0), Vector2(r.end.x, r.position.y),
		Vector2(r.end.x, r.end.y - cut), r.end - Vector2(cut, 0), Vector2(r.position.x, r.end.y), r.position + Vector2(0, cut)]), col)

## Weapon / cause icon for the kill feed.
func _kill_icon(wid: int, c: Vector2, suicide: bool) -> float:
	if suicide:
		Icons.draw(canvas, "skull", c + Vector2(14, 0), 22, Color(1, 0.6, 0.5))
		return 28.0
	match wid:
		W.KILL_KNIFE:
			Icons.draw(canvas, "knife", c + Vector2(14, 0), 24, Color.WHITE)
			return 28.0
		W.KILL_FRAG, W.KILL_STICKY, W.KILL_TOXIC, W.KILL_MINE:
			var g: int = {W.KILL_FRAG: W.G_FRAG, W.KILL_STICKY: W.G_STICKY, W.KILL_TOXIC: W.G_TOXIC, W.KILL_MINE: W.G_MINE}[wid]
			W.draw_grenade(canvas, g, c + Vector2(14, 0), 1.3, 0.0)
			return 28.0
	var len: float = W.get_def(wid)["len"]
	var k := clampf(40.0 / len, 0.55, 1.1)
	canvas.draw_set_transform(c + Vector2(8, 2), 0.0, Vector2(k, k))
	W.draw_gun(canvas, wid, 0.0)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return len * k + 12.0

# ---------------------------------------------------------------------------

func _draw_hud() -> void:
	if world == null:
		return
	var s := canvas.size
	var lp = world.local_player
	var t := Time.get_ticks_msec() / 1000.0
	if lp and lp.burning and lp.alive:
		canvas.draw_rect(Rect2(Vector2.ZERO, s), Color(1, 0.4, 0.05, 0.12 + 0.06 * sin(t * 12.0)))
	if lp:
		var d := HudDraw.data_of(lp)
		HudDraw.draw_status(canvas, Layout.rect(Settings.layout, "status", s), d, t)
		HudDraw.draw_weapon(canvas, Layout.rect(Settings.layout, "weapon", s), d, t)
	_draw_top_center(s, lp)
	if world.is_ctf():
		_draw_flag_markers(s, lp)
	_draw_feed(s)
	# Notification
	if notify_t > 0.0:
		var nc := notify_col
		nc.a = minf(1.0, notify_t)
		var pop := 1.0 + maxf(0.0, notify_t - 2.2) * 0.8
		var y := s.y * 0.3
		var w := _tw(notify_text, int(26 * pop), true)
		canvas.draw_rect(Rect2(s.x / 2 - w / 2 - 24, y - 34 * pop, w + 48, 46 * pop), Color(0, 0, 0, 0.35 * nc.a))
		_text(Vector2(s.x / 2, y), notify_text, int(26 * pop), nc, true, true)
	# Death screen
	if dead and lp and not lp.alive and end_panel == null:
		_draw_death(s)
	# Desktop key hints / touch tip
	if not touch.touch_used:
		_draw_keys(Vector2(16, s.y - 16))
	elif lp and lp.alive and lp.slots[1] == -1 and world.nearest_pickup(lp.global_position, 400.0) != null:
		_text(Vector2(s.x / 2, s.y - 30), "Walk over a gun to pick it up", 15, Color(1, 1, 1, 0.65), true)
	if show_scores and end_panel == null:
		_draw_scoreboard(s, lp)

## Top-center: timer, team score or leader, your kills and deaths.
func _draw_top_center(s: Vector2, lp) -> void:
	var cx := s.x / 2
	var tl := int(ceil(world.time_left))
	var tt := "%d:%02d" % [tl / 60, tl % 60]
	var tr := Rect2(cx - 62, 10, 124, 44)
	_chamfer(tr, 10, PANEL_BG)
	var low := tl <= 30
	Icons.draw(canvas, "clock", Vector2(tr.position.x + 22, 32), 20, Color(1, 0.4, 0.3) if low else UI.MUTED)
	_text(Vector2(cx + 12, 43), tt, 24, Color(1, 0.45, 0.35) if low else Color.WHITE, true, true)
	var limit := int(Net.settings.get("kill_limit", 20))
	if world.is_team_mode():
		var sc: Array = world.team_score
		for t in 2:
			var tc: Color = PlayerScript.TEAM_COLORS[t]
			var w := 96.0
			var x := cx - 70 - w if t == 0 else cx + 70
			var pts := PackedVector2Array([Vector2(x + 10, 12), Vector2(x + w, 12), Vector2(x + w - 10, 52), Vector2(x, 52)]) if t == 0 \
				else PackedVector2Array([Vector2(x, 12), Vector2(x + w - 10, 12), Vector2(x + w, 52), Vector2(x + 10, 52)])
			canvas.draw_colored_polygon(pts, Color(tc.r, tc.g, tc.b, 0.85))
			_text(Vector2(x + w / 2, 42), str(sc[t]), 26, Color.WHITE, true, true)
		_text(Vector2(cx, 74), "TARGET %d" % limit, 13, Color(1, 1, 1, 0.75), true, true)
	else:
		var leader = null
		for p in world.players.values():
			if leader == null or p.kills > leader.kills:
				leader = p
		if leader and leader.kills > 0:
			Icons.draw(canvas, "trophy", Vector2(cx - _tw("%s  %d/%d" % [leader.pname, leader.kills, limit], 15) / 2 - 14, 69), 16, UI.GOLD)
			_text(Vector2(cx + 6, 75), "%s  %d/%d" % [leader.pname, leader.kills, limit], 15, UI.GOLD, true)
	if lp:
		var kd := "K %d   D %d" % [lp.kills, lp.deaths]
		_text(Vector2(cx, 96), kd, 15, Color(1, 1, 1, 0.85), true, true)

func _draw_feed(s: Vector2) -> void:
	# Kill feed on the right, under the weapon panel.
	var y := maxf(118.0, Layout.rect(Settings.layout, "weapon", s).end.y + 34.0)
	for f in feed:
		var a := clampf(f["t"], 0.0, 1.0)
		var fs := 17
		var kw := 0.0 if f["suicide"] else _tw(f["killer"], fs)
		var vw := _tw(f["victim"], fs)
		var iw := 50.0
		var total := kw + vw + iw + 40.0
		var x := s.x - total - 14.0
		var r := Rect2(x, y - 20, total, 30)
		_chamfer(r, 8, Color(0.55, 0.1, 0.08, 0.55 * a) if f["mine"] else Color(0, 0, 0, 0.45 * a))
		if f["mine"]:
			canvas.draw_rect(Rect2(r.position.x, r.position.y, 3, r.size.y), Color(1, 0.6, 0.2, a))
		var cx := x + 12.0
		if not f["suicide"]:
			_text(Vector2(cx, y + 1), f["killer"], fs, Color(f["kcol"].r, f["kcol"].g, f["kcol"].b, a))
			cx += kw + 6.0
		var used := _kill_icon(int(f["wid"]), Vector2(cx, y - 5), f["suicide"])
		cx += maxf(used, 28.0) + 4.0
		_text(Vector2(cx, y + 1), f["victim"], fs, Color(f["vcol"].r, f["vcol"].g, f["vcol"].b, a))
		y += 36.0

func _draw_death(s: Vector2) -> void:
	# Red vignette
	var c0 := Color(0.5, 0.0, 0.0, 0.0)
	var c1 := Color(0.45, 0.0, 0.0, 0.55)
	for side in 4:
		var pts: PackedVector2Array
		match side:
			0: pts = PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0), Vector2(s.x, s.y * 0.25), Vector2(0, s.y * 0.25)])
			1: pts = PackedVector2Array([Vector2(0, s.y), Vector2(s.x, s.y), Vector2(s.x, s.y * 0.75), Vector2(0, s.y * 0.75)])
			2: pts = PackedVector2Array([Vector2.ZERO, Vector2(s.x * 0.2, 0), Vector2(s.x * 0.2, s.y), Vector2(0, s.y)])
			3: pts = PackedVector2Array([Vector2(s.x, 0), Vector2(s.x * 0.8, 0), Vector2(s.x * 0.8, s.y), Vector2(s.x, s.y)])
		canvas.draw_polygon(pts, PackedColorArray([c1, c1, c0, c0]) if side < 2 else PackedColorArray([c1, c0, c0, c1]))
	canvas.draw_rect(Rect2(Vector2.ZERO, s), Color(0.15, 0, 0, 0.25))
	var cy := s.y * 0.36
	canvas.draw_rect(Rect2(0, cy - 52, s.x, 104), Color(0, 0, 0, 0.45))
	_text(Vector2(s.x / 2, cy + 4), "ELIMINATED", 46, Color(1, 0.35, 0.3), true, true)
	var who := ("Killed by %s" % death_text) if death_text != "" else "You eliminated yourself!"
	_text(Vector2(s.x / 2, cy + 36), who, 20, Color(1, 0.85, 0.8), true)
	# Respawn ring
	var rc := Vector2(s.x / 2, cy + 110)
	var frac := clampf(death_t / 3.0, 0.0, 1.0)
	canvas.draw_circle(rc, 34, Color(0, 0, 0, 0.5))
	canvas.draw_arc(rc, 30, -PI / 2, -PI / 2 + TAU * frac, 40, UI.ORANGE, 5.0, true)
	_text(rc + Vector2(0, 10), str(int(ceil(death_t))), 26, Color.WHITE, true, true)
	_text(rc + Vector2(0, 62), "RESPAWN", 14, Color(1, 1, 1, 0.8), true, true)

## Keyboard hints as small keycaps.
func _draw_keys(p: Vector2) -> void:
	var items := [["A D", "move"], ["W", "jet"], ["MOUSE", "aim+shoot"], ["F", "knife"], ["Q", "swap"], ["G", "grenade"], ["E", "pick"], ["R", "reload"], ["Z", "zoom"], ["TAB", "score"]]
	var x := p.x
	for it in items:
		var kw := _tw(it[0], 12, true) + 14
		canvas.draw_rect(Rect2(x, p.y - 20, kw, 22), Color(1, 1, 1, 0.16))
		canvas.draw_rect(Rect2(x, p.y + 0, kw, 3), Color(0, 0, 0, 0.35))
		canvas.draw_string(UI.DISPLAY, Vector2(x + 7, p.y - 4), it[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
		x += kw + 5
		_text(Vector2(x, p.y - 3), it[1], 13, Color(1, 1, 1, 0.65))
		x += _tw(it[1], 13) + 14

func _draw_scoreboard(s: Vector2, lp) -> void:
	var ctf: bool = world.is_ctf()
	var teams: bool = world.is_team_mode()
	var rows := []
	for p in world.players.values():
		rows.append(p)
	rows.sort_custom(func(a, b):
		if a.team != b.team:
			return a.team < b.team
		if ctf and a.caps != b.caps:
			return a.caps > b.caps
		return a.kills > b.kills or (a.kills == b.kills and a.deaths < b.deaths))
	var h := 66.0 + rows.size() * 34.0 + (48.0 if teams else 0.0)
	var r := Rect2(s.x / 2 - 300, s.y / 2 - h / 2, 600, h)
	_chamfer(r, 16, Color(0.06, 0.07, 0.11, 0.9))
	canvas.draw_rect(Rect2(r.position.x + 20, r.position.y, 90, 4), UI.ORANGE)
	var cols := [["NAME", 46.0], ["K", 360.0], ["D", 430.0]]
	if ctf:
		cols.append(["CAPS", 500.0])
	for col in cols:
		_text(r.position + Vector2(col[1], 38), col[0], 14, UI.MUTED, false, true)
	var yy := r.position.y + 58.0
	var cur_team := -2
	for p in rows:
		if teams and p.team != cur_team:
			cur_team = p.team
			var tc: Color = PlayerScript.TEAM_COLORS[cur_team & 1]
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(r.position.x + 14, yy), Vector2(r.end.x - 14, yy), Vector2(r.end.x - 24, yy + 36), Vector2(r.position.x + 14, yy + 36)]), Color(tc.r, tc.g, tc.b, 0.7))
			_text(Vector2(r.position.x + 28, yy + 27), "%s   %d" % [Net.TEAM_NAMES[cur_team & 1], world.team_score[cur_team & 1]], 18, Color.WHITE, false, true)
			yy += 44.0
		var me: bool = p == lp
		canvas.draw_rect(Rect2(r.position.x + 14, yy, r.size.x - 28, 30), Color(1, 1, 1, 0.12) if me else Color(1, 1, 1, 0.035))
		Icons.draw(canvas, "bot" if p.is_bot else "user", Vector2(r.position.x + 30, yy + 15), 18, p.own_color())
		var c := Color(1, 1, 0.7) if me else Color.WHITE
		_text(Vector2(r.position.x + 46, yy + 23), p.pname, 18, c)
		if not p.alive:
			Icons.draw(canvas, "skull", Vector2(r.position.x + 52 + _tw(p.pname, 18), yy + 15), 14, Color(1, 0.5, 0.45))
		_text(Vector2(r.position.x + 360, yy + 23), str(p.kills), 18, c, false, true)
		_text(Vector2(r.position.x + 430, yy + 23), str(p.deaths), 18, c, false, true)
		if ctf:
			_text(Vector2(r.position.x + 500, yy + 23), str(p.caps), 18, c, false, true)
		yy += 34.0

## CTF: arrows at the screen edge pointing to each flag, and a hint for the carrier.
func _draw_flag_markers(s: Vector2, lp) -> void:
	var xf: Transform2D = world.get_viewport().get_canvas_transform()
	var margin := 50.0
	for t in world.flags.size():
		var f: Dictionary = world.flags[t]
		var tc: Color = PlayerScript.TEAM_COLORS[t]
		var wp: Vector2 = f["pos"] + Vector2(0, -50)
		var sp: Vector2 = xf * wp
		var inside := sp.x > margin and sp.x < s.x - margin and sp.y > margin + 60 and sp.y < s.y - margin
		if inside:
			continue
		var c := s / 2.0
		var d := sp - c
		var k := minf((s.x / 2.0 - margin) / maxf(absf(d.x), 0.001), (s.y / 2.0 - margin) / maxf(absf(d.y), 0.001))
		var ep := c + d * minf(k, 1.0)
		ep.y = maxf(ep.y, 150.0)
		var dir := d.normalized()
		canvas.draw_colored_polygon(PackedVector2Array([ep + dir * 34.0, ep + dir.rotated(2.4) * 20.0, ep + dir.rotated(-2.4) * 20.0]), tc.lightened(0.2))
		canvas.draw_circle(ep, 21.0, Color(0, 0, 0, 0.6))
		canvas.draw_circle(ep, 18.0, tc)
		Icons.draw(canvas, "flag" if f["state"] != 1 else "skull", ep, 20, Color.WHITE, tc)
	if lp and lp.alive and lp.carry_flag >= 0:
		var a := 0.6 + 0.4 * absf(sin(Time.get_ticks_msec() / 250.0))
		_text(Vector2(s.x / 2, s.y * 0.22), "YOU HAVE THE FLAG! Bring it to your base", 20, Color(0.6, 1, 0.6, a), true, true)
