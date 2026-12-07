extends Control

const UI = preload("res://scripts/ui/UI.gd")
const Maps = preload("res://scripts/game/Maps.gd")

const KILLS := [10, 20, 30, 50]
const TIMES := [3, 5, 10, 15]
const BOTS := [0, 1, 2, 3, 4, 5, 6]

var room_edit: LineEdit
var map_opt: OptionButton
var kill_opt: OptionButton
var time_opt: OptionButton
var bot_opt: OptionButton
var status: Label

func _ready() -> void:
	UI.background(self)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var panel := UI.panel()
	cc.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)
	vb.add_child(UI.label("Host Game", 34, Color(1, 0.65, 0.2)))
	vb.add_child(UI.label("1) Phone er Hotspot on koro (ba sobai ek WiFi te thako)\n2) Room banao  3) Bondhura Join e chap dibe", 17, Color(0.85, 0.9, 1)))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 10)
	vb.add_child(grid)
	grid.add_child(UI.label("Room naam", 20))
	room_edit = UI.line_edit(Settings.player_name + "'s room", "", 20, 240)
	room_edit.max_length = 20
	grid.add_child(room_edit)
	grid.add_child(UI.label("Map", 20))
	map_opt = UI.option(Maps.NAMES, 0, 20, 200)
	grid.add_child(map_opt)
	grid.add_child(UI.label("Kill limit", 20))
	kill_opt = UI.option(KILLS, 1, 20, 240)
	grid.add_child(kill_opt)
	grid.add_child(UI.label("Time (min)", 20))
	time_opt = UI.option(TIMES, 1, 20, 200)
	grid.add_child(time_opt)
	grid.add_child(UI.label("Bots", 20))
	bot_opt = UI.option(BOTS, 0, 20, 240)
	grid.add_child(bot_opt)
	status = UI.label("", 18, Color(1, 0.5, 0.45))
	vb.add_child(status)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(hb)
	hb.add_child(UI.button("Back", func(): get_tree().change_scene_to_file("res://scenes/MainMenu.tscn"), 22, Vector2(180, 60), Color(0.45, 0.45, 0.5)))
	hb.add_child(UI.button("Create Room", _create, 24, Vector2(260, 60)))

func _create() -> void:
	var room := room_edit.text.strip_edges()
	if room == "":
		room = "Room"
	var err := Net.host_game(room)
	if err != OK:
		status.text = "Room banano gelo na (error %d). Onno app port use korche?" % err
		return
	Net.update_settings({"map": map_opt.selected, "kill_limit": KILLS[kill_opt.selected],
		"time_limit": TIMES[time_opt.selected] * 60})
	Net.set_bot_count(BOTS[bot_opt.selected])
	get_tree().change_scene_to_file("res://scenes/WaitingRoom.tscn")
