extends Control
## Controls editor: drag any in-game control (sticks, buttons, top panels) to move it,
## select one and change its size, set the buttons' opacity. Save writes Settings.layout.

const UI = preload("res://scripts/ui/UI.gd")
const Layout = preload("res://scripts/ui/Layout.gd")
const HudDraw = preload("res://scripts/ui/HudDraw.gd")
const TouchScript = preload("res://scripts/ui/TouchControls.gd")

## Hit-test order: small buttons first, then sticks, then the big panels.
const PICK_ORDER := ["zoom", "reload", "score", "grenade", "melee", "pick", "lstick", "rstick", "status", "weapon"]

var work := {}            # working copy of the layout
var opacity := 0.8
var selected := "rstick"
var dragging := false
var drag_off := Vector2.ZERO
var stage: Control
var overlay: Control
var touch
var sel_label: Label
var size_slider: HSlider
var size_value: Label
var op_slider: HSlider
var op_value: Label
var toolbar: Control

func _ready() -> void:
	for n in Layout.ELEMENTS:
		work[n] = Layout.entry(Settings.layout, n).duplicate()
	opacity = Settings.ctl_opacity
	UI.background(self)
	stage = Control.new()
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.mouse_filter = Control.MOUSE_FILTER_STOP
	stage.draw.connect(_draw_stage)
	stage.gui_input.connect(_stage_input)
	add_child(stage)
	touch = TouchScript.new()
	touch.edit_mode = true
	touch.layout = work
	add_child(touch)
	touch.modulate.a = opacity
	overlay = Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.draw.connect(_draw_overlay)
	add_child(overlay)
	_build_toolbar()
	_select(selected)

func _build_toolbar() -> void:
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cc)
	var p := UI.panel()
	p.custom_minimum_size = Vector2(540, 0)
	cc.add_child(p)
	toolbar = p
	var v := UI.vbox(10)
	p.add_child(v)
	v.add_child(UI.header("Customize Controls", "Drag any control to move it. Tap one to resize it.", UI.ORANGE, 24))
	var r1 := UI.hbox(10)
	v.add_child(r1)
	r1.add_child(UI.icon("edit", 22, UI.GOLD))
	sel_label = UI.label("", 18, UI.GOLD, true)
	sel_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r1.add_child(sel_label)
	var r2 := UI.hbox(10)
	v.add_child(r2)
	r2.add_child(_fixed_label("Size", 90))
	r2.add_child(UI.icon_button("minus", func(): size_slider.value -= 10, 44))
	size_slider = _slider(Layout.MIN_SCALE * 100, Layout.MAX_SCALE * 100, 5)
	size_slider.value_changed.connect(_on_size)
	r2.add_child(size_slider)
	r2.add_child(UI.icon_button("plus", func(): size_slider.value += 10, 44))
	size_value = _fixed_label("100%", 64)
	r2.add_child(size_value)
	var r3 := UI.hbox(10)
	v.add_child(r3)
	r3.add_child(_fixed_label("Opacity", 90))
	op_slider = _slider(30, 100, 5)
	op_slider.value = opacity * 100
	op_slider.value_changed.connect(_on_opacity)
	r3.add_child(op_slider)
	op_value = _fixed_label("%d%%" % int(opacity * 100), 64)
	r3.add_child(op_value)
	var r4 := UI.hbox(10)
	v.add_child(r4)
	r4.add_child(UI.button("Reset", _reset, 16, Vector2(130, 50), UI.STEEL, "reload"))
	r4.add_child(UI.spacer(0, 0, true))
	r4.add_child(UI.button("Cancel", _back, 16, Vector2(130, 50), UI.STEEL, "back"))
	r4.add_child(UI.button("Save", _save, 18, Vector2(150, 50), UI.GREEN, "check"))

func _fixed_label(t: String, w: float) -> Label:
	var l := UI.label(t, 16, UI.MUTED, true)
	l.custom_minimum_size = Vector2(w, 0)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l

## A slider with a big round grabber that is easy to hit with a thumb.
func _slider(lo: float, hi: float, step: float) -> HSlider:
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.custom_minimum_size = Vector2(220, 44)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0, 0, 0, 0.5)
	track.set_corner_radius_all(5)
	track.content_margin_top = 5
	track.content_margin_bottom = 5
	var fill := track.duplicate()
	fill.bg_color = UI.ORANGE
	s.add_theme_stylebox_override("slider", track)
	s.add_theme_stylebox_override("grabber_area", fill)
	s.add_theme_stylebox_override("grabber_area_highlight", fill)
	var img := Image.create(30, 30, false, Image.FORMAT_RGBA8)
	for y in 30:
		for x in 30:
			var d := Vector2(x - 14.5, y - 14.5).length()
			var a := clampf(14.5 - d, 0.0, 1.0)
			var c := Color(1, 1, 1, a) if d < 11.0 else Color(0.9, 0.45, 0.08, a)
			img.set_pixel(x, y, c)
	var tex := ImageTexture.create_from_image(img)
	s.add_theme_icon_override("grabber", tex)
	s.add_theme_icon_override("grabber_highlight", tex)
	return s

func _select(n: String) -> void:
	selected = n
	sel_label.text = str(Layout.ELEMENTS[n][2]).to_upper()
	size_slider.set_value_no_signal(float(work[n][2]) * 100.0)
	size_value.text = "%d%%" % int(round(float(work[n][2]) * 100.0))
	_redraw()

func _on_size(v: float) -> void:
	work[selected][2] = v / 100.0
	size_value.text = "%d%%" % int(v)
	_keep_on_screen(selected)
	_redraw()

func _on_opacity(v: float) -> void:
	opacity = v / 100.0
	touch.modulate.a = opacity
	op_value.text = "%d%%" % int(v)

func _reset() -> void:
	for n in Layout.ELEMENTS:
		var d := Layout.default_entry(n)
		for i in 3:
			work[n][i] = d[i]
	op_slider.value = 80
	_select(selected)

func _save() -> void:
	Settings.layout = work.duplicate(true)
	Settings.ctl_opacity = opacity
	Settings.save()
	_back()

func _back() -> void:
	get_tree().change_scene_to_file("res://scenes/SettingsMenu.tscn")

func _redraw() -> void:
	stage.queue_redraw()
	overlay.queue_redraw()

func _hit(p: Vector2) -> String:
	var s := stage.size
	for n in PICK_ORDER:
		if n in ["status", "weapon"]:
			if Layout.rect(work, n, s).has_point(p):
				return n
		elif p.distance_to(Layout.center(work, n, s)) < Layout.radius(work, n) + 6.0:
			return n
	return ""

func _stage_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var n := _hit(event.position)
			if n != "":
				_select(n)
				dragging = true
				drag_off = Layout.center(work, n, stage.size) - event.position
		else:
			dragging = false
	elif event is InputEventMouseMotion and dragging:
		var s := stage.size
		var c: Vector2 = event.position + drag_off
		work[selected][0] = c.x / s.x
		work[selected][1] = c.y / s.y
		_keep_on_screen(selected)
		_redraw()

## Keeps the element fully inside the screen.
func _keep_on_screen(n: String) -> void:
	var s := stage.size
	var half := Layout.size_of(work, n) / 2.0
	var c := Layout.center(work, n, s)
	c.x = clampf(c.x, half.x, s.x - half.x)
	c.y = clampf(c.y, half.y, s.y - half.y)
	work[n][0] = c.x / s.x
	work[n][1] = c.y / s.y

func _process(_delta: float) -> void:
	stage.queue_redraw()

func _draw_stage() -> void:
	var s := stage.size
	var t := Time.get_ticks_msec() / 1000.0
	var d := HudDraw.sample()
	HudDraw.draw_status(stage, Layout.rect(work, "status", s), d, t)
	HudDraw.draw_weapon(stage, Layout.rect(work, "weapon", s), d, t)

func _draw_overlay() -> void:
	var s := overlay.size
	var r := Layout.rect(work, selected, s).grow(6)
	var col := UI.GOLD
	var pts := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]
	for i in 4:
		overlay.draw_dashed_line(pts[i], pts[i + 1], col, 2.5, 10.0)
	for c in pts.slice(0, 4):
		overlay.draw_rect(Rect2(c - Vector2(5, 5), Vector2(10, 10)), col)
	# Name tag above the selection
	var name_t := str(Layout.ELEMENTS[selected][2])
	var fs := 15
	var tw := UI.DISPLAY.get_string_size(name_t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var tp := Vector2(clampf(r.get_center().x - tw / 2, 6, s.x - tw - 6), r.position.y - 12)
	if tp.y < 20:
		tp.y = r.end.y + 26
	overlay.draw_rect(Rect2(tp + Vector2(-8, -19), Vector2(tw + 16, 26)), Color(0, 0, 0, 0.75))
	overlay.draw_string(UI.DISPLAY, tp, name_t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
