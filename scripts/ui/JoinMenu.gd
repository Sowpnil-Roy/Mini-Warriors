extends Control

const UI = preload("res://scripts/ui/UI.gd")
const Maps = preload("res://scripts/game/Maps.gd")

var list: VBoxContainer
var ip_edit: LineEdit
var status: Label
var empty_label: Label
var connecting := false
var connect_timer := 0.0

func _ready() -> void:
	UI.background(self)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var panel := UI.panel()
	cc.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	vb.custom_minimum_size = Vector2(640, 0)
	panel.add_child(vb)
	vb.add_child(UI.label("Join Game", 34, Color(0.4, 0.75, 1)))
	vb.add_child(UI.label("Host er hotspot/WiFi te connect koro. Room nijei niche chole ashbe.", 17, Color(0.85, 0.9, 1)))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(620, 210)
	vb.add_child(scroll)
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	empty_label = UI.label("Room khujchi...", 20, Color(0.8, 0.8, 0.8))
	list.add_child(empty_label)
	vb.add_child(UI.label("Room na ashle host er IP diye join koro (host er screen e lekha thake):", 16, Color(0.8, 0.8, 0.8)))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	vb.add_child(hb)
	ip_edit = UI.line_edit(Settings.last_ip if Settings.last_ip != "" else "192.168.43.1", "192.168.x.x", 22, 300)
	hb.add_child(ip_edit)
	hb.add_child(UI.button("Join IP", func(): _join(ip_edit.text.strip_edges()), 22, Vector2(160, 56), Color(0.2, 0.55, 0.9)))
	status = UI.label("", 18, Color(1, 0.8, 0.4))
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(status)
	vb.add_child(UI.button("Back", _back, 22, Vector2(180, 56), Color(0.45, 0.45, 0.5)))
	Lobby.rooms_updated.connect(_refresh)
	Net.join_result.connect(_on_join_result)
	Lobby.start_listening()

func _exit_tree() -> void:
	Lobby.stop_listening()

func _back() -> void:
	Net.leave(false)
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")

func _refresh() -> void:
	for c in list.get_children():
		c.queue_free()
	if Lobby.rooms.is_empty():
		empty_label = UI.label("Room khujchi...", 20, Color(0.8, 0.8, 0.8))
		list.add_child(empty_label)
		return
	for ip in Lobby.rooms:
		var r: Dictionary = Lobby.rooms[ip]
		var map_name: String = Maps.NAMES[int(r.get("map", 0)) % Maps.NAMES.size()]
		var txt := "%s   |  %d/%d  |  %s%s" % [r.get("n", "Room"), int(r.get("p", 1)), int(r.get("mx", 8)), map_name,
			"  |  khela choltese" if r.get("g", false) else ""]
		var b := UI.button(txt, func(): _join(ip), 20, Vector2(600, 56), Color(0.25, 0.5, 0.35))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		list.add_child(b)

func _join(ip: String) -> void:
	if connecting:
		return
	if ip.is_valid_ip_address() == false:
		status.text = "IP thik na. Udahoron: 192.168.43.1"
		return
	Settings.last_ip = ip
	Settings.save()
	var err := Net.join_game(ip)
	if err != OK:
		status.text = "Connect shuru kora gelo na (error %d)" % err
		return
	connecting = true
	connect_timer = 8.0
	status.text = "%s e connect hocche..." % ip

func _process(delta: float) -> void:
	if connecting:
		connect_timer -= delta
		if connect_timer <= 0.0:
			connecting = false
			Net.leave(false)
			status.text = "Connect hoy nai. Host er sathe same hotspot/WiFi te acho? IP check koro."

func _on_join_result(ok: bool, msg: String) -> void:
	connecting = false
	if ok:
		if not Net.in_game:
			get_tree().change_scene_to_file("res://scenes/WaitingRoom.tscn")
	else:
		status.text = msg
