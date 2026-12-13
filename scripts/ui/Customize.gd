extends Control
## Soldier screen: pick a character and shirt color, with a big live preview.

const UI = preload("res://scripts/ui/UI.gd")
const Icons = preload("res://scripts/ui/Icons.gd")
const PlayerScript = preload("res://scripts/game/Player.gd")
const W = preload("res://scripts/game/Weapons.gd")

const GUNS := [W.AK, W.SNIPER, W.MINIGUN, W.SHOTGUN, W.RAIL, W.BURST, W.ROCKET, W.FLAME]

var preview
var stage: Control
var name_label: Label
var char_buttons := []
var minis := []
var swatches := []

func _ready() -> void:
	var body := UI.screen(self, "Soldier", "Choose your character and shirt color", _done)
	var row := UI.hbox(26)
	body.add_child(row)

	# ---- Left: stage ----
	var sp := UI.panel()
	row.add_child(sp)
	var sv := UI.vbox(8)
	sp.add_child(sv)
	stage = Control.new()
	stage.custom_minimum_size = Vector2(340, 380)
	stage.clip_contents = true
	stage.draw.connect(_draw_stage)
	sv.add_child(stage)
	preview = PlayerScript.new()
	preview.mode = PlayerScript.Mode.PREVIEW
	preview.slots = [W.AK, -1]
	preview.scale = Vector2(3.2, 3.2)
	preview.position = Vector2(140, 260)
	stage.add_child(preview)
	preview.set_alive(true)
	preview.collision_layer = 0
	preview.collision_mask = 0
	var nrow := UI.hbox(10)
	nrow.alignment = BoxContainer.ALIGNMENT_CENTER
	sv.add_child(nrow)
	nrow.add_child(UI.button("", func(): _pick_hat(Settings.hat - 1), 16, Vector2(52, 52), UI.STEEL, "left"))
	name_label = UI.title("", 30, UI.GOLD)
	name_label.custom_minimum_size = Vector2(190, 0)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nrow.add_child(name_label)
	nrow.add_child(UI.button("", func(): _pick_hat(Settings.hat + 1), 16, Vector2(52, 52), UI.STEEL, "right"))

	# ---- Right: characters + colors ----
	var rp := UI.panel()
	rp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(rp)
	var rv := UI.vbox(12)
	rp.add_child(rv)
	rv.add_child(UI.caption("Character", "user"))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	rv.add_child(grid)
	for i in PlayerScript.HAT_NAMES.size():
		grid.add_child(_char_card(i))
	rv.add_child(UI.caption("Shirt color (team modes use the team color)", "shirt"))
	var colors := UI.hbox(10)
	rv.add_child(colors)
	for i in PlayerScript.COLORS.size():
		colors.add_child(_swatch(i))
	rv.add_child(UI.spacer(0, 0, true))
	var done := UI.hbox(0)
	done.alignment = BoxContainer.ALIGNMENT_END
	done.add_child(UI.button("Done", _done, 22, Vector2(220, 60), UI.GREEN, "check"))
	rv.add_child(done)
	_refresh()

func _draw_stage() -> void:
	var s := stage.size
	var c := Vector2(s.x * 0.5, s.y - 40)
	# Spotlight cone and glow
	stage.draw_colored_polygon(PackedVector2Array([Vector2(s.x * 0.5 - 40, 0), Vector2(s.x * 0.5 + 40, 0), c + Vector2(120, 0), c + Vector2(-120, 0)]),
		Color(1, 0.85, 0.55, 0.07))
	stage.draw_circle(c + Vector2(0, -150), 150, Color(1, 0.6, 0.2, 0.06))
	# Pedestal
	stage.draw_colored_polygon(PackedVector2Array([c + Vector2(-120, 0), c + Vector2(120, 0), c + Vector2(100, 24), c + Vector2(-100, 24)]), Color(0.2, 0.23, 0.3))
	stage.draw_line(c + Vector2(-120, 0), c + Vector2(120, 0), UI.ORANGE, 3.0)
	for i in 6:
		var x := -100.0 + i * 40.0
		stage.draw_colored_polygon(PackedVector2Array([c + Vector2(x, 24), c + Vector2(x + 16, 24), c + Vector2(x + 26, 6), c + Vector2(x + 10, 6)]), Color(1, 0.55, 0.12, 0.35))

func _char_card(i: int) -> Control:
	var b := Button.new()
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(118, 124)
	for k in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		b.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	b.clip_contents = true
	b.draw.connect(func():
		var on := i == Settings.hat
		var r := Rect2(Vector2.ZERO, b.size)
		b.draw_rect(r, Color(1, 0.55, 0.12, 0.22) if on else (Color(1, 1, 1, 0.1) if b.is_hovered() else Color(1, 1, 1, 0.05)))
		b.draw_rect(Rect2(0, r.size.y - 26, r.size.x, 26), Color(0, 0, 0, 0.5))
		var nm := str(PlayerScript.HAT_NAMES[i]).to_upper()
		var w := UI.DISPLAY.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		b.draw_string(UI.DISPLAY, Vector2((r.size.x - w) * 0.5, r.size.y - 8), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE if on else UI.MUTED)
		b.draw_rect(r, UI.ORANGE if on else Color(1, 1, 1, 0.12), false, 3.0 if on else 1.5))
	b.pressed.connect(func(): Sfx.play("pickup", -16.0, 1.8); _pick_hat(i))
	var mini = PlayerScript.new()
	mini.mode = PlayerScript.Mode.PREVIEW
	mini.slots = [GUNS[i % GUNS.size()], -1]
	mini.scale = Vector2(1.25, 1.25)
	mini.position = Vector2(46, 64)
	mini.hat = i
	b.add_child(mini)
	mini.set_alive(true)
	mini.collision_layer = 0
	mini.collision_mask = 0
	mini.pname = ""
	minis.append(mini)
	char_buttons.append(b)
	return b

func _swatch(i: int) -> Control:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(52, 52)
	for k in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		b.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	var col: Color = PlayerScript.COLORS[i]
	b.draw.connect(func():
		var c := b.size * 0.5
		var on := i == Settings.color_idx
		if on:
			b.draw_circle(c, 25, Color.WHITE)
		b.draw_circle(c, 21 if on else 19, col.darkened(0.35))
		b.draw_circle(c, 17 if on else 15, col)
		if on:
			Icons.draw(b, "check", c, 18, Color.WHITE))
	b.pressed.connect(func(): Sfx.play("pickup", -16.0, 1.8); _pick_color(i))
	swatches.append(b)
	return b

func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	preview.aim = Vector2(1, -0.15 + sin(t * 1.3) * 0.12).normalized()
	for m in minis:
		m.aim = Vector2(1, sin(t * 1.1 + m.hat) * 0.1).normalized()

func _done() -> void:
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")

func _pick_color(i: int) -> void:
	Settings.color_idx = i
	Settings.save()
	_refresh()

func _pick_hat(i: int) -> void:
	var n := PlayerScript.HAT_NAMES.size()
	Settings.hat = (i % n + n) % n
	Settings.save()
	_refresh()

func _refresh() -> void:
	preview.color_idx = Settings.color_idx
	preview.hat = Settings.hat
	preview.pname = ""
	preview.slots = [GUNS[Settings.hat % GUNS.size()], -1]
	name_label.text = str(PlayerScript.HAT_NAMES[Settings.hat % PlayerScript.HAT_NAMES.size()]).to_upper()
	for m in minis:
		m.color_idx = Settings.color_idx
	for b in char_buttons + swatches:
		b.queue_redraw()
