extends Control
## Waiting room: match info, players (by team in team modes), team pick, bots and START.

const UI = preload("res://scripts/ui/UI.gd")
const Icons = preload("res://scripts/ui/Icons.gd")
const Maps = preload("res://scripts/game/Maps.gd")
const PlayerScript = preload("res://scripts/game/Player.gd")

var info_box: VBoxContainer
var map_pic: Control
var lists: Array = []        # one VBox per column
var columns: HBoxContainer
var team_row: HBoxContainer
var bot_label: Label
var thumb: Texture2D

func _ready() -> void:
	var body := UI.screen(self, str(Net.settings.get("room", "Room")), "Waiting room  •  START when everyone is in", func(): Net.leave())
	var row := UI.hbox(24)
	body.add_child(row)

	# ---- Left: match card ----
	var left := UI.vbox(14)
	left.custom_minimum_size = Vector2(340, 0)
	row.add_child(left)
	var mp := UI.panel()
	left.add_child(mp)
	var mv := UI.vbox(10)
	mp.add_child(mv)
	map_pic = Control.new()
	map_pic.custom_minimum_size = Vector2(284, 160)
	map_pic.draw.connect(func():
		var i := int(Net.settings.get("map", 0)) % Maps.NAMES.size()
		var r := Rect2(Vector2.ZERO, map_pic.size)
		if thumb:
			map_pic.draw_texture_rect(thumb, r, false)
		map_pic.draw_rect(Rect2(0, r.size.y - 30, r.size.x, 30), Color(0, 0, 0, 0.6))
		map_pic.draw_string(UI.DISPLAY, Vector2(10, r.size.y - 9), Maps.NAMES[i].to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color.WHITE)
		map_pic.draw_rect(r, Color(1, 1, 1, 0.2), false, 2.0))
	mv.add_child(map_pic)
	info_box = UI.vbox(4)
	mv.add_child(info_box)
	if Net.is_host():
		var ipc := UI.card(Color(0.2, 0.5, 0.25, 0.35))
		var iv := UI.vbox(2)
		ipc.add_child(iv)
		iv.add_child(UI.caption("Your IP", "wifi"))
		var ips := Lobby.local_ipv4()
		iv.add_child(UI.label(", ".join(ips) if ips.size() > 0 else "(no network)", 24, Color(0.6, 1, 0.6), true))
		iv.add_child(UI.label("If friends can't see the room, they can join with this IP", 14, UI.MUTED))
		left.add_child(ipc)

	# ---- Right: players + actions ----
	var right := UI.vbox(14)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(right)
	var pp := UI.panel()
	pp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(pp)
	columns = UI.hbox(18)
	pp.add_child(columns)

	var actions := UI.hbox(14)
	right.add_child(actions)
	team_row = UI.hbox(12)
	actions.add_child(team_row)
	team_row.add_child(UI.button("Red", func(): Net.choose_team(0), 18, Vector2(140, 60), PlayerScript.TEAM_COLORS[0], "flag"))
	team_row.add_child(UI.button("Blue", func(): Net.choose_team(1), 18, Vector2(140, 60), PlayerScript.TEAM_COLORS[1], "flag"))
	actions.add_child(UI.spacer(0, 0, true))
	if Net.is_host():
		var bots := UI.hbox(6)
		bots.add_child(UI.button("", func(): Net.set_bot_count(int(Net.settings["bots"]) - 1), 16, Vector2(52, 52), UI.STEEL, "minus"))
		var bc := UI.card(Color(0, 0, 0, 0.4))
		bot_label = UI.label("", 20, UI.TEXT, true)
		bc.add_child(bot_label)
		bots.add_child(bc)
		bots.add_child(UI.button("", func(): Net.set_bot_count(int(Net.settings["bots"]) + 1), 16, Vector2(52, 52), UI.STEEL, "plus"))
		actions.add_child(bots)
		actions.add_child(UI.button("Start", func(): Net.start_game(), 26, Vector2(220, 64), UI.GREEN, "play"))
	else:
		var wait := UI.hbox(10)
		var spin := Control.new()
		spin.custom_minimum_size = Vector2(30, 30)
		spin.draw.connect(func():
			var a := Time.get_ticks_msec() / 160.0
			spin.draw_arc(spin.size * 0.5, 12, a, a + 4.2, 16, UI.GOLD, 4.0))
		wait.add_child(spin)
		wait.add_child(UI.label("The match starts when the host taps START...", 19, UI.GOLD))
		actions.add_child(wait)
		set_meta("spin", spin)
	Net.players_changed.connect(_refresh)
	_refresh()

func _process(_delta: float) -> void:
	if has_meta("spin"):
		(get_meta("spin") as Control).queue_redraw()

func _refresh() -> void:
	if not is_inside_tree():
		return
	var s := Net.settings
	var m := Net.mode()
	for c in info_box.get_children():
		c.queue_free()
	_info_line("flag", Net.MODE_NAMES[m])
	_info_line("skull", "%s: %d" % [Net.LIMIT_LABELS[m], int(s.get("kill_limit", 20))])
	_info_line("clock", "%d min" % (int(s.get("time_limit", 300)) / 60))
	thumb = UI.map_thumb(int(s.get("map", 0)) % Maps.NAMES.size())
	map_pic.queue_redraw()
	if bot_label:
		bot_label.text = "BOTS %d" % int(s.get("bots", 0))
	var teams := Net.is_team_mode()
	team_row.visible = teams
	for c in columns.get_children():
		c.queue_free()
	var ids := Net.players.keys()
	ids.sort()
	if teams:
		for t in 2:
			var tc: Color = PlayerScript.TEAM_COLORS[t]
			var col := UI.vbox(6)
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			columns.add_child(col)
			var n := 0
			for id in ids:
				if int(Net.players[id].get("team", 0)) == t:
					n += 1
			col.add_child(_team_header(Net.TEAM_NAMES[t], n, tc))
			for id in ids:
				if int(Net.players[id].get("team", 0)) == t:
					col.add_child(_row(id, tc))
	else:
		var col := UI.vbox(6)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		columns.add_child(col)
		col.add_child(_team_header("Players", ids.size(), UI.ORANGE))
		for id in ids:
			col.add_child(_row(id, UI.ORANGE))

func _info_line(icon_name: String, text: String) -> void:
	var r := UI.hbox(10)
	r.add_child(UI.icon(icon_name, 20, UI.ORANGE))
	r.add_child(UI.label(text, 19, UI.TEXT))
	info_box.add_child(r)

func _team_header(text: String, n: int, col: Color) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, 40)
	c.draw.connect(func():
		c.draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(c.size.x, 0), Vector2(c.size.x - 10, 40), Vector2(0, 40)]), Color(col.r, col.g, col.b, 0.85))
		c.draw_string(UI.DISPLAY, Vector2(14, 28), text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
		var ns := str(n)
		c.draw_string(UI.DISPLAY, Vector2(c.size.x - 30 - UI.DISPLAY.get_string_size(ns, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x, 28), ns, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE))
	return c

func _row(id: int, accent: Color) -> Control:
	var p: Dictionary = Net.players[id]
	var me := id == Net.my_id()
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, 40)
	var pc: Color = PlayerScript.COLORS[int(p["color"]) % PlayerScript.COLORS.size()]
	var tags := []
	if id == 1:
		tags.append(["HOST", UI.ORANGE])
	if p["bot"]:
		tags.append(["BOT", UI.STEEL])
	if me:
		tags.append(["YOU", UI.GREEN])
	c.draw.connect(func():
		c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(1, 1, 1, 0.1) if me else Color(1, 1, 1, 0.04))
		c.draw_rect(Rect2(0, 0, 4, c.size.y), accent)
		Icons.draw(c, "bot" if p["bot"] else "user", Vector2(26, 20), 22, pc)
		c.draw_string(UI.BODY, Vector2(46, 28), str(p["name"]), HORIZONTAL_ALIGNMENT_LEFT, c.size.x - 200, 22, Color.WHITE)
		var x := c.size.x - 8.0
		for tg in tags:
			var tw := UI.DISPLAY.get_string_size(tg[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 14
			x -= tw
			c.draw_rect(Rect2(x, 10, tw, 20), tg[1])
			c.draw_string(UI.DISPLAY, Vector2(x + 7, 25), tg[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
			x -= 6)
	return c
