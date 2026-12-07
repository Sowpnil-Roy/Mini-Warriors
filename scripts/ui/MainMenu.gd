extends Control

const UI = preload("res://scripts/ui/UI.gd")

var status: Label

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.1, 0.16, 0.28))
	UI.background(self)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 70)
	cc.add_child(hb)

	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 12)
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_child(left)
	left.add_child(UI.label("MINI WARRIORS", 64, Color(1, 0.65, 0.2)))
	left.add_child(UI.label("Jetpack shooter - Hotspot / WiFi multiplayer", 20, Color(0.85, 0.9, 1)))
	left.add_child(UI.label(" ", 10))
	left.add_child(UI.label("Tomar naam:", 20, Color(0.85, 0.85, 0.85)))
	var name_edit := UI.line_edit(Settings.player_name, "Naam lekho", 24, 360)
	name_edit.max_length = 14
	name_edit.text_changed.connect(func(t):
		Settings.player_name = t.strip_edges() if t.strip_edges() != "" else Settings.player_name
		Settings.save())
	left.add_child(name_edit)
	left.add_child(UI.label("Bot level:", 20, Color(0.85, 0.85, 0.85)))
	var lvl := UI.option(["Easy", "Normal", "Hard"], Settings.bot_difficulty, 22, 360)
	lvl.item_selected.connect(func(i): Settings.bot_difficulty = i; Settings.save())
	left.add_child(lvl)
	status = UI.label(Net.last_message, 18, Color(1, 0.5, 0.45))
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size = Vector2(360, 0)
	left.add_child(status)
	Net.last_message = ""

	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 16)
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_child(right)
	right.add_child(UI.button("Host Game", func(): get_tree().change_scene_to_file("res://scenes/HostMenu.tscn")))
	right.add_child(UI.button("Join Game", func(): get_tree().change_scene_to_file("res://scenes/JoinMenu.tscn"), 24, Vector2(320, 64), Color(0.2, 0.55, 0.9)))
	right.add_child(UI.button("Practice (Bots)", _practice, 24, Vector2(320, 64), Color(0.3, 0.65, 0.3)))
	var snd := CheckButton.new()
	snd.text = "Sound"
	snd.button_pressed = Settings.sound_on
	snd.add_theme_font_size_override("font_size", 22)
	snd.toggled.connect(func(v): Settings.sound_on = v; Settings.save())
	right.add_child(snd)
	if not OS.has_feature("web"):
		right.add_child(UI.button("Exit", func(): get_tree().quit(), 22, Vector2(320, 54), Color(0.45, 0.45, 0.5)))

func _practice() -> void:
	var err := Net.start_practice(5)
	if err != OK:
		status.text = "Practice shuru kora gelo na (error %d)" % err
