extends Control
## Main menu: logo and your soldier card on the left, play tiles on the right.

const UI = preload("res://scripts/ui/UI.gd")
const Logo = preload("res://scripts/ui/Logo.gd")
const PlayerScript = preload("res://scripts/game/Player.gd")
const W = preload("res://scripts/game/Weapons.gd")
const LOGO_SCALE := 0.62

var status: Label
var logo: Control
var preview
var char_label: Label

func _ready() -> void:
	UI.background(self)

	# ---- Left: logo, tagline, soldier card ----
	var left := MarginContainer.new()
	left.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	left.offset_right = 600
	left.add_theme_constant_override("margin_left", 52)
	left.add_theme_constant_override("margin_top", 34)
	add_child(left)
	var lv := UI.vbox(10)
	left.add_child(lv)
	logo = Control.new()
	logo.custom_minimum_size = Logo.lockup_size(LOGO_SCALE)
	logo.draw.connect(func(): Logo.draw_lockup(logo, Vector2.ZERO, LOGO_SCALE, Time.get_ticks_msec() / 1000.0))
	lv.add_child(logo)
	lv.add_child(UI.label("Jetpack shooter  •  Hotspot / WiFi multiplayer  •  No internet needed", 17, UI.MUTED))
	lv.add_child(UI.spacer(0, 14))
	lv.add_child(_soldier_card())
	status = UI.label(Net.last_message, 18, Color(1, 0.55, 0.45))
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size = Vector2(500, 0)
	lv.add_child(status)
	Net.last_message = ""

	# ---- Right: play tiles ----
	var right := MarginContainer.new()
	right.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	right.offset_left = -500
	right.add_theme_constant_override("margin_right", 52)
	add_child(right)
	var rv := UI.vbox(14)
	rv.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_child(rv)
	rv.add_child(UI.caption("Start playing", "play"))
	rv.add_child(UI.tile("Practice", "Play against bots right now", "target", _practice, UI.GREEN, Vector2(440, 92)))
	var opts := UI.card(Color(0, 0, 0, 0.35))
	var ov := UI.vbox(8)
	opts.add_child(ov)
	var r1 := UI.hbox(10)
	r1.add_child(UI.icon("flag", 20, UI.MUTED))
	r1.add_child(UI.chips(Net.MODE_SHORT, clampi(Settings.practice_mode, 0, Net.MODE_SHORT.size() - 1),
		func(i): Settings.practice_mode = i; Settings.save(), 16, 84, UI.GREEN))
	ov.add_child(r1)
	var r2 := UI.hbox(10)
	r2.add_child(UI.icon("bot", 20, UI.MUTED))
	r2.add_child(UI.chips(["Easy", "Normal", "Hard"], Settings.bot_difficulty,
		func(i): Settings.bot_difficulty = i; Settings.save(), 16, 84, UI.GREEN))
	ov.add_child(r2)
	rv.add_child(opts)
	rv.add_child(UI.spacer(0, 4))
	rv.add_child(UI.tile("Host Game", "Create a room on hotspot / WiFi", "wifi",
		func(): get_tree().change_scene_to_file("res://scenes/HostMenu.tscn"), UI.ORANGE, Vector2(440, 92)))
	rv.add_child(UI.tile("Join Game", "Find and join a friend's room", "signal",
		func(): get_tree().change_scene_to_file("res://scenes/JoinMenu.tscn"), UI.BLUE, Vector2(440, 92)))

	# ---- Bottom bar ----
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 12)
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	bottom.position = Vector2(52, -86)
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(bottom)
	bottom.add_child(UI.button("Settings", func(): get_tree().change_scene_to_file("res://scenes/SettingsMenu.tscn"), 17, Vector2(170, 54), UI.STEEL, "gear"))
	if DevReload.active:
		bottom.add_child(UI.button("Gallery", func(): get_tree().change_scene_to_file("res://scenes/DesignGallery.tscn"), 17, Vector2(160, 54), UI.STEEL, "star"))
	if not OS.has_feature("web"):
		bottom.add_child(UI.icon_button("power", func(): get_tree().quit(), 54, Color(0.5, 0.2, 0.2)))
	# Credits, bottom right: creator above the version.
	var credits := UI.vbox(0)
	credits.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	credits.offset_left = -420
	credits.offset_right = -30
	credits.offset_top = -84
	credits.offset_bottom = -22
	credits.alignment = BoxContainer.ALIGNMENT_END
	credits.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(credits)
	var by := UI.hbox(8)
	by.alignment = BoxContainer.ALIGNMENT_END
	credits.add_child(by)
	var by_l := UI.label("CREATED BY", 14, Color(1, 1, 1, 0.55))
	by_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	by.add_child(by_l)
	by.add_child(UI.label("Sowpnil Roy", 20, UI.GOLD, true))
	var ver := UI.label("v%s  •  LAN" % ProjectSettings.get_setting("application/config/version", ""), 14, Color(1, 1, 1, 0.42))
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	credits.add_child(ver)
	_refresh_soldier()

## Your soldier: live preview, name field and a button to the Soldier screen.
func _soldier_card() -> Control:
	var p := UI.panel()
	var row := UI.hbox(18)
	p.add_child(row)
	var stage := Control.new()
	stage.custom_minimum_size = Vector2(150, 170)
	stage.clip_contents = true
	stage.draw.connect(func():
		var c := Vector2(stage.size.x * 0.5, stage.size.y - 22)
		stage.draw_circle(c + Vector2(0, -60), 70.0, Color(1, 0.6, 0.2, 0.08))
		stage.draw_colored_polygon(PackedVector2Array([c + Vector2(-56, 0), c + Vector2(56, 0), c + Vector2(44, 12), c + Vector2(-44, 12)]), Color(1, 1, 1, 0.12))
		stage.draw_line(c + Vector2(-56, 0), c + Vector2(56, 0), UI.ORANGE, 2.0))
	row.add_child(stage)
	preview = PlayerScript.new()
	preview.mode = PlayerScript.Mode.PREVIEW
	preview.slots = [W.AK, -1]
	preview.scale = Vector2(2.1, 2.1)
	preview.position = Vector2(70, 106)
	stage.add_child(preview)
	preview.set_alive(true)
	preview.collision_layer = 0
	preview.collision_mask = 0
	var info := UI.vbox(8)
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(info)
	info.add_child(UI.caption("Your name", "user"))
	var name_edit := UI.line_edit(Settings.player_name, "Enter your name", 22, 280)
	name_edit.max_length = 14
	name_edit.text_changed.connect(func(t):
		Settings.player_name = t.strip_edges() if t.strip_edges() != "" else Settings.player_name
		Settings.save())
	info.add_child(name_edit)
	var crow := UI.hbox(12)
	info.add_child(crow)
	char_label = UI.label("", 20, UI.GOLD, true)
	char_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	char_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	crow.add_child(char_label)
	crow.add_child(UI.button("Edit", func(): get_tree().change_scene_to_file("res://scenes/Customize.tscn"), 16, Vector2(110, 46), UI.STEEL, "edit"))
	return p

func _refresh_soldier() -> void:
	preview.color_idx = Settings.color_idx
	preview.hat = Settings.hat
	preview.pname = ""
	char_label.text = str(PlayerScript.HAT_NAMES[Settings.hat % PlayerScript.HAT_NAMES.size()]).to_upper()

func _process(_delta: float) -> void:
	logo.queue_redraw()
	var t := Time.get_ticks_msec() / 1000.0
	preview.aim = Vector2(1, -0.12 + sin(t * 1.3) * 0.12).normalized()

func _practice() -> void:
	var err := Net.start_practice(5, Settings.practice_mode)
	if err != OK:
		status.text = "Could not start practice (error %d)" % err
