extends Control

const UI = preload("res://scripts/ui/UI.gd")
const Maps = preload("res://scripts/game/Maps.gd")
const PlayerScript = preload("res://scripts/game/Player.gd")

var list: VBoxContainer
var info: Label
var bot_label: Label

func _ready() -> void:
	UI.background(self)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var panel := UI.panel()
	cc.add_child(panel)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 40)
	panel.add_child(hb)

	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 10)
	left.custom_minimum_size = Vector2(380, 0)
	hb.add_child(left)
	left.add_child(UI.label(str(Net.settings.get("room", "Room")), 30, Color(1, 0.65, 0.2)))
	info = UI.label("", 18, Color(0.85, 0.9, 1))
	left.add_child(info)
	left.add_child(UI.label("Players:", 20, Color(0.8, 0.8, 0.8)))
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	left.add_child(list)

	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 14)
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_child(right)
	if Net.is_host():
		var ips := Lobby.local_ipv4()
		var ip_text := "Tomar IP: " + (", ".join(ips) if ips.size() > 0 else "(network nai)")
		right.add_child(UI.label(ip_text, 20, Color(0.6, 1, 0.6)))
		right.add_child(UI.label("Bondhuder Join e room dekha na gele\nei IP diye join korte bolo.", 16, Color(0.8, 0.8, 0.8)))
		var bots := HBoxContainer.new()
		bots.add_theme_constant_override("separation", 10)
		right.add_child(bots)
		bots.add_child(UI.button("-", func(): Net.set_bot_count(int(Net.settings["bots"]) - 1), 26, Vector2(60, 56), Color(0.4, 0.4, 0.5)))
		bot_label = UI.label("Bots: 0", 22)
		bots.add_child(bot_label)
		bots.add_child(UI.button("+", func(): Net.set_bot_count(int(Net.settings["bots"]) + 1), 26, Vector2(60, 56), Color(0.4, 0.4, 0.5)))
		right.add_child(UI.button("START", func(): Net.start_game(), 28, Vector2(300, 70), Color(0.3, 0.7, 0.3)))
	else:
		right.add_child(UI.label("Host START chaple khela shuru hobe...", 20, Color(0.9, 0.9, 0.6)))
	right.add_child(UI.button("Leave", func(): Net.leave(), 22, Vector2(300, 56), Color(0.45, 0.45, 0.5)))
	Net.players_changed.connect(_refresh)
	_refresh()

func _refresh() -> void:
	if not is_inside_tree():
		return
	for c in list.get_children():
		c.queue_free()
	var s := Net.settings
	info.text = "Map: %s\nKill limit: %d   Time: %d min" % [Maps.NAMES[int(s.get("map", 0)) % Maps.NAMES.size()],
		int(s.get("kill_limit", 20)), int(s.get("time_limit", 300)) / 60]
	if bot_label:
		bot_label.text = "Bots: %d" % int(s.get("bots", 0))
	var ids := Net.players.keys()
	ids.sort()
	for id in ids:
		var p: Dictionary = Net.players[id]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var sw := ColorRect.new()
		sw.custom_minimum_size = Vector2(18, 18)
		sw.color = PlayerScript.COLORS[int(p["color"]) % PlayerScript.COLORS.size()]
		row.add_child(sw)
		var tag := ""
		if id == 1:
			tag = "  (host)"
		elif p["bot"]:
			tag = "  (bot)"
		if id == Net.my_id():
			tag += "  <- tumi"
		row.add_child(UI.label(str(p["name"]) + tag, 20))
		list.add_child(row)
