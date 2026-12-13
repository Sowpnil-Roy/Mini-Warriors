extends Control
## Host a room: pick a map, mode and limits, then create the room.

const UI = preload("res://scripts/ui/UI.gd")
const Maps = preload("res://scripts/game/Maps.gd")

const TIMES := [3, 5, 10, 15]
const BOTS := [0, 1, 2, 3, 4, 5, 6]

var room_edit: LineEdit
var map_idx := 0
var mode := 0
var limit_caption: Label
var limit_step
var time_step
var bot_step
var status: Label

func _ready() -> void:
	var body := UI.screen(self, "Host Game", "Create a room, your friends tap Join", _back)
	var row := UI.hbox(26)
	body.add_child(row)

	# ---- Left: map picker + how-to ----
	var left := UI.vbox(12)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left)
	left.add_child(UI.caption("Choose a map", "map"))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	left.add_child(grid)
	var group := ButtonGroup.new()
	for i in Maps.NAMES.size():
		grid.add_child(UI.map_button(i, Maps.NAMES[i], Vector2(242, 136), i == map_idx, group, func(k): map_idx = k))
	var how := UI.card(Color(0, 0, 0, 0.4))
	var hv := UI.hbox(18)
	how.add_child(hv)
	for step in [["wifi", "1. Turn on your phone's\nhotspot (or share a WiFi)"], ["play", "2. Create the room\nhere"], ["users", "3. Friends tap\nJoin Game"]]:
		var s := UI.hbox(8)
		s.add_child(UI.icon(step[0], 26, UI.ORANGE))
		s.add_child(UI.label(step[1], 15, UI.MUTED))
		hv.add_child(s)
	left.add_child(how)

	# ---- Right: settings panel ----
	var panel := UI.panel()
	panel.custom_minimum_size = Vector2(430, 0)
	row.add_child(panel)
	var v := UI.vbox(10)
	panel.add_child(v)
	v.add_child(UI.caption("Room name", "edit"))
	room_edit = UI.line_edit(Settings.player_name + "'s room", "", 20, 370)
	room_edit.max_length = 20
	v.add_child(room_edit)
	v.add_child(UI.caption("Game mode", "flag"))
	v.add_child(UI.chips(Net.MODE_SHORT, 0, _on_mode, 18, 110))
	var grid2 := GridContainer.new()
	grid2.columns = 2
	grid2.add_theme_constant_override("h_separation", 16)
	grid2.add_theme_constant_override("v_separation", 8)
	v.add_child(grid2)
	var lc := UI.caption(Net.LIMIT_LABELS[0], "skull")
	limit_caption = lc.get_child(lc.get_child_count() - 1)
	grid2.add_child(lc)
	limit_step = UI.stepper(Net.LIMITS[0], 1, Callable(), 90)
	grid2.add_child(limit_step)
	grid2.add_child(UI.caption("Time", "clock"))
	time_step = UI.stepper(TIMES, 1, Callable(), 90, " min")
	grid2.add_child(time_step)
	grid2.add_child(UI.caption("Bots", "bot"))
	bot_step = UI.stepper(BOTS, 0, func(_i): _tip(), 90)
	grid2.add_child(bot_step)
	status = UI.label("", 16, UI.GOLD)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size = Vector2(370, 22)
	v.add_child(status)
	v.add_child(UI.button("Create Room", _create, 24, Vector2(370, 64), UI.GREEN, "play"))

func _back() -> void:
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")

func _on_mode(m: int) -> void:
	mode = m
	limit_caption.text = Net.LIMIT_LABELS[m].to_upper()
	limit_step.set_values(Net.LIMITS[m], 1)
	_tip()

func _tip() -> void:
	if mode != Net.MODE_FFA and int(bot_step.value()) == 0:
		status.text = "Tip: add a few bots if your teams are small."
	else:
		status.text = ""

func _create() -> void:
	var room := room_edit.text.strip_edges()
	if room == "":
		room = "Room"
	var err := Net.host_game(room)
	if err != OK:
		status.text = "Could not create the room (error %d). Is another app using the port?" % err
		return
	Net.update_settings({"map": map_idx, "mode": mode, "kill_limit": int(limit_step.value()),
		"time_limit": int(time_step.value()) * 60})
	Net.set_bot_count(int(bot_step.value()))
	get_tree().change_scene_to_file("res://scenes/WaitingRoom.tscn")
