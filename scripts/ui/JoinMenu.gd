extends Control
## Join a room: rooms found on the hotspot/WiFi appear as cards; or type the host's IP.

const UI = preload("res://scripts/ui/UI.gd")
const Icons = preload("res://scripts/ui/Icons.gd")
const Maps = preload("res://scripts/game/Maps.gd")

var list: VBoxContainer
var ip_edit: LineEdit
var status: Label
var connecting := false
var connect_timer := 0.0

func _ready() -> void:
	var body := UI.screen(self, "Join Game", "Join the host's hotspot / WiFi and rooms show up here", _back, UI.BLUE)
	var row := UI.hbox(26)
	body.add_child(row)

	# ---- Left: rooms ----
	var left := UI.panel(UI.BLUE)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left)
	var lv := UI.vbox(10)
	left.add_child(lv)
	lv.add_child(UI.caption("Nearby rooms", "radar"))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lv.add_child(scroll)
	list = UI.vbox(10)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)

	# ---- Right: manual IP ----
	var right := UI.vbox(14)
	right.custom_minimum_size = Vector2(380, 0)
	row.add_child(right)
	var ipp := UI.panel(UI.BLUE)
	right.add_child(ipp)
	var iv := UI.vbox(10)
	ipp.add_child(iv)
	iv.add_child(UI.caption("Join by IP", "signal"))
	iv.add_child(UI.label("No room showing? Enter the IP from the host's screen:", 15, UI.MUTED))
	ip_edit = UI.line_edit(Settings.last_ip if Settings.last_ip != "" else "192.168.43.1", "192.168.x.x", 22, 320)
	iv.add_child(ip_edit)
	iv.add_child(UI.button("Join IP", func(): _join(ip_edit.text.strip_edges()), 20, Vector2(320, 56), UI.BLUE, "play"))
	status = UI.label("", 17, UI.GOLD)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size = Vector2(320, 0)
	iv.add_child(status)
	var tips := UI.card(Color(0, 0, 0, 0.4))
	var tv := UI.vbox(6)
	tips.add_child(tv)
	tv.add_child(UI.label("Room not showing?", 16, UI.TEXT))
	tv.add_child(UI.label("•  Are you on the host's hotspot?\n•  Try turning mobile data off\n•  Has the host tapped 'Create Room'?", 15, UI.MUTED))
	right.add_child(tips)

	Lobby.rooms_updated.connect(_refresh)
	Net.join_result.connect(_on_join_result)
	Lobby.start_listening()
	_refresh()

func _exit_tree() -> void:
	Lobby.stop_listening()

func _back() -> void:
	Net.leave(false)
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")

func _refresh() -> void:
	for c in list.get_children():
		c.queue_free()
	if Lobby.rooms.is_empty():
		list.add_child(_searching())
		return
	for ip in Lobby.rooms:
		list.add_child(_room_card(ip, Lobby.rooms[ip]))

## Radar sweep shown while no room has been found.
func _searching() -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, 300)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.draw.connect(func():
		var t := Time.get_ticks_msec() / 1000.0
		var center := Vector2(c.size.x * 0.5, 120)
		for i in 3:
			c.draw_arc(center, 30.0 + i * 30.0, 0, TAU, 40, Color(0.3, 0.6, 1.0, 0.35), 2.0)
		var a := fmod(t * 2.2, TAU)
		var pts := PackedVector2Array([center])
		for k in 9:
			pts.append(center + Vector2.from_angle(a - k * 0.08) * 90.0)
		c.draw_colored_polygon(pts, Color(0.3, 0.65, 1.0, 0.3))
		c.draw_line(center, center + Vector2.from_angle(a) * 90.0, Color(0.5, 0.8, 1.0), 2.0)
		var ping := fmod(t, 1.6) / 1.6
		c.draw_arc(center, ping * 100.0, 0, TAU, 40, Color(0.5, 0.8, 1.0, 1.0 - ping), 2.0)
		var msg := "Searching for rooms" + ".".repeat(int(t * 2.0) % 4)
		var w := UI.DISPLAY.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		c.draw_string(UI.DISPLAY, Vector2(center.x - w * 0.5, 250), msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, UI.TEXT)
		var sub := "Rooms appear here once the host creates one"
		var w2 := UI.BODY.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		c.draw_string(UI.BODY, Vector2(center.x - w2 * 0.5, 280), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, UI.MUTED))
	c.set_process(true)
	return c

func _room_card(ip: String, r: Dictionary) -> Button:
	var map_i: int = int(r.get("map", 0)) % Maps.NAMES.size()
	var mode_i: int = clampi(int(r.get("md", 0)), 0, Net.MODE_NAMES.size() - 1)
	var b := UI.button("", func(): _join(ip), 20, Vector2(0, 104), Color(0.16, 0.2, 0.3))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tex := UI.map_thumb(map_i)
	var playing: bool = r.get("g", false)
	b.draw.connect(func():
		var h := b.size.y - UI.DEPTH
		var down := 3.0 if b.is_pressed() else 0.0
		var th := Rect2(Vector2(14, 10 + down), Vector2((h - 20) * 16.0 / 9.0, h - 20))
		if tex:
			b.draw_texture_rect(tex, th, false)
		b.draw_rect(th, Color(1, 1, 1, 0.25), false, 2.0)
		var x := th.end.x + 18
		b.draw_string(UI.DISPLAY, Vector2(x, 36 + down), str(r.get("n", "Room")).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, b.size.x - x - 150, 22, Color.WHITE)
		b.draw_string(UI.BODY, Vector2(x, 64 + down), "%s  •  %s" % [Net.MODE_NAMES[mode_i], Maps.NAMES[map_i]], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, UI.MUTED)
		Icons.draw(b, "users", Vector2(x + 10, 82 + down), 18, UI.MUTED)
		b.draw_string(UI.BODY, Vector2(x + 26, 89 + down), "%d / %d" % [int(r.get("p", 1)), int(r.get("mx", 8))], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UI.TEXT)
		if playing:
			var bx := x + 90
			b.draw_rect(Rect2(bx, 74 + down, 128, 20), Color(0.86, 0.22, 0.2, 0.85))
			b.draw_string(UI.DISPLAY, Vector2(bx + 8, 90 + down), "KHELA CHOLCHE", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
		# Join badge on the right
		var jx := b.size.x - 118
		b.draw_colored_polygon(PackedVector2Array([Vector2(jx + 10, h * 0.5 - 22 + down), Vector2(jx + 104, h * 0.5 - 22 + down),
			Vector2(jx + 96, h * 0.5 + 22 + down), Vector2(jx + 2, h * 0.5 + 22 + down)]), UI.BLUE)
		b.draw_string(UI.DISPLAY, Vector2(jx + 22, h * 0.5 + 8 + down), "JOIN", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE))
	return b

func _join(ip: String) -> void:
	if connecting:
		return
	if ip.is_valid_ip_address() == false:
		status.text = "Invalid IP. Example: 192.168.43.1"
		return
	Settings.last_ip = ip
	Settings.save()
	var err := Net.join_game(ip)
	if err != OK:
		status.text = "Could not start connecting (error %d)" % err
		return
	connecting = true
	connect_timer = 8.0
	status.text = "Connecting to %s..." % ip

func _process(delta: float) -> void:
	for c in list.get_children():
		c.queue_redraw()
	if connecting:
		connect_timer -= delta
		if connect_timer <= 0.0:
			connecting = false
			Net.leave(false)
			status.text = "Could not connect. Are you on the same hotspot/WiFi as the host? Check the IP."

func _on_join_result(ok: bool, msg: String) -> void:
	connecting = false
	if ok:
		if not Net.in_game:
			get_tree().change_scene_to_file("res://scenes/WaitingRoom.tscn")
	else:
		status.text = msg
