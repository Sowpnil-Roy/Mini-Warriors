extends RefCounted
## Mini Warriors UI kit ("Tactical Night" style): fonts, colors, skewed 3D buttons,
## chamfered gunmetal panels, chips, steppers, switches, icons, map thumbnails and the
## animated map backdrop. Every screen is built in code with these helpers.

const Icons = preload("res://scripts/ui/Icons.gd")
const Backdrop = preload("res://scripts/ui/Backdrop.gd")
const DISPLAY = preload("res://assets/fonts/RussoOne-Regular.ttf")
const BODY = preload("res://assets/fonts/Rajdhani-Bold.ttf")

const ORANGE := Color(1.0, 0.55, 0.12)
const GOLD := Color(1.0, 0.8, 0.26)
const GREEN := Color(0.27, 0.68, 0.3)
const BLUE := Color(0.18, 0.5, 0.9)
const RED := Color(0.86, 0.22, 0.2)
const STEEL := Color(0.27, 0.31, 0.39)
const INK := Color(0.05, 0.06, 0.09)
const PANEL := Color(0.08, 0.1, 0.15, 0.93)
const TEXT := Color(0.96, 0.97, 1.0)
const MUTED := Color(0.64, 0.7, 0.8)
const SKEW := 0.22
const DEPTH := 5

# ---------------------------------------------------------------------------
# Style boxes

## Chamfered box (corner_detail 1 cuts the corners straight).
static func _box(c: Color, radius: int = 10, border: Color = Color(0, 0, 0, 0), bw: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(radius)
	sb.corner_detail = 1
	sb.anti_aliasing = true
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	if border.a > 0:
		sb.border_color = border
		sb.set_border_width_all(bw)
	return sb

static func _btn_box(col: Color, depth: int, skew: float) -> StyleBoxFlat:
	var sb := _box(col, 8)
	sb.skew = Vector2(skew, 0)
	sb.border_color = col.darkened(0.5)
	sb.border_width_bottom = depth
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(2, 4)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 6 + (DEPTH - depth)
	sb.content_margin_bottom = 6 + depth
	return sb

# ---------------------------------------------------------------------------
# Text

static func label(text: String, fs: int = 22, col: Color = TEXT, display: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", DISPLAY if display else BODY)
	l.add_theme_font_size_override("font_size", fs if display else int(fs * 1.12))
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.55))
	l.add_theme_constant_override("outline_size", 5 if display else 4)
	return l

static func title(text: String, fs: int = 34, col: Color = TEXT) -> Label:
	return label(text.to_upper(), fs, col, true)

## Section header: an accent slash, a title and an optional muted subtitle.
static func header(text: String, sub: String = "", accent: Color = ORANGE, fs: int = 34) -> VBoxContainer:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	vb.add_child(row)
	var slash := Control.new()
	slash.custom_minimum_size = Vector2(16, fs)
	slash.draw.connect(func():
		var hh := slash.size.y
		slash.draw_colored_polygon(PackedVector2Array([Vector2(6, 0), Vector2(16, 0), Vector2(10, hh), Vector2(0, hh)]), accent))
	row.add_child(slash)
	row.add_child(title(text, fs))
	if sub != "":
		var s := label(sub, 17, MUTED)
		vb.add_child(s)
	return vb

# ---------------------------------------------------------------------------
# Buttons

## Skewed 3D button. icon: an Icons name drawn left of the text (or alone if text is "").
static func button(text: String, cb: Callable, fs: int = 24, min_size: Vector2 = Vector2(320, 64), col: Color = ORANGE, icon: String = "") -> Button:
	var b := Button.new()
	b.text = text.to_upper()
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", DISPLAY)
	b.add_theme_font_size_override("font_size", fs)
	var skew := SKEW * clampf(56.0 / maxf(min_size.y, 30.0), 0.5, 1.0)
	var normal := _btn_box(col, DEPTH, skew)
	var hover := _btn_box(col.lightened(0.12), DEPTH, skew)
	var pressed := _btn_box(col.darkened(0.08), 1, skew)
	var disabled := _btn_box(Color(0.3, 0.32, 0.36), DEPTH, skew)
	if icon != "":
		var pad := fs * 1.5 if text != "" else 0.0
		for sb in [normal, hover, pressed, disabled]:
			sb.content_margin_left += pad
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("hover_pressed", pressed)
	b.add_theme_stylebox_override("disabled", disabled)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.45))
	b.add_theme_color_override("font_outline_color", col.darkened(0.6))
	b.add_theme_constant_override("outline_size", 6)
	if icon != "":
		b.draw.connect(func():
			var down := DEPTH - 1 if b.button_pressed or b.is_pressed() else 0
			var isz := fs * 1.15
			var cx := b.size.x * 0.5 if b.text == "" else 22.0 + isz * 0.6
			Icons.draw(b, icon, Vector2(cx, (b.size.y - DEPTH) * 0.5 + down * 0.6), isz, Color(1, 1, 1, 0.45 if b.disabled else 1.0), col))
	if cb.is_valid():
		b.pressed.connect(func(): Sfx.play("pickup", -14.0, 1.5); cb.call())
	return b

## Square icon-only button.
static func icon_button(icon: String, cb: Callable, size: float = 58.0, col: Color = STEEL) -> Button:
	return button("", cb, int(size * 0.42), Vector2(size, size), col, icon)

## Big menu tile: icon, title and a one-line description.
static func tile(title_text: String, sub: String, icon: String, cb: Callable, col: Color, min_size: Vector2 = Vector2(380, 96)) -> Button:
	var b := button("", cb, 30, min_size, col)
	b.draw.connect(func():
		var h := b.size.y - DEPTH
		var down := 3.0 if b.is_pressed() else 0.0
		# Icon in a darker badge on the left
		var bc := Vector2(h * 0.62, h * 0.5 + down)
		b.draw_colored_polygon(PackedVector2Array([bc + Vector2(-h * 0.36, -h * 0.4), bc + Vector2(h * 0.44, -h * 0.4),
			bc + Vector2(h * 0.36, h * 0.4), bc + Vector2(-h * 0.44, h * 0.4)]), col.darkened(0.3))
		Icons.draw(b, icon, bc, h * 0.48, Color.WHITE, col.darkened(0.3))
		var x := h * 1.2
		b.draw_string_outline(DISPLAY, Vector2(x, h * 0.5 + down), title_text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 28, 6, col.darkened(0.6))
		b.draw_string(DISPLAY, Vector2(x, h * 0.5 + down), title_text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color.WHITE)
		b.draw_string(BODY, Vector2(x, h * 0.5 + 28 + down), sub, HORIZONTAL_ALIGNMENT_LEFT, b.size.x - x - 20, 19, Color(1, 1, 1, 0.82))
		# Chevrons on the right
		for i in 2:
			var cx := b.size.x - 34.0 + i * 12.0
			b.draw_polyline(PackedVector2Array([Vector2(cx - 6, h * 0.5 - 10 + down), Vector2(cx + 2, h * 0.5 + down), Vector2(cx - 6, h * 0.5 + 10 + down)]),
				Color(1, 1, 1, 0.35 + 0.3 * i), 3.0))
	return b

# ---------------------------------------------------------------------------
# Containers

## Gunmetal panel with chamfered corners and a small accent tab on the top edge.
static func panel(accent: Color = ORANGE) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := _box(PANEL, 16, Color(1, 1, 1, 0.09))
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	sb.content_margin_top = 22
	sb.content_margin_bottom = 22
	sb.shadow_color = Color(0, 0, 0, 0.4)
	sb.shadow_size = 14
	p.add_theme_stylebox_override("panel", sb)
	p.draw.connect(func():
		p.draw_colored_polygon(PackedVector2Array([Vector2(24, 0), Vector2(110, 0), Vector2(104, 4), Vector2(18, 4)]), accent)
		p.draw_rect(Rect2(p.size.x - 40, p.size.y - 4, 22, 2), Color(1, 1, 1, 0.15)))
	return p

## A flat inner card (darker inset) for grouping inside a panel.
static func card(col: Color = Color(1, 1, 1, 0.05)) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := _box(col, 10, Color(1, 1, 1, 0.06))
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	p.add_theme_stylebox_override("panel", sb)
	return p

static func vbox(sep: int = 12) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v

static func hbox(sep: int = 12) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h

static func spacer(w: float = 0.0, h: float = 0.0, expand: bool = false) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if expand:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c

## A small icon as a control.
static func icon(name: String, size: float = 28.0, col: Color = TEXT) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(size, size)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func(): Icons.draw(c, name, c.size * 0.5, size, col))
	return c

## Field caption: icon + uppercase muted label.
static func caption(text: String, icon_name: String = "") -> HBoxContainer:
	var row := hbox(8)
	if icon_name != "":
		row.add_child(icon(icon_name, 20, MUTED))
	row.add_child(label(text.to_upper(), 15, MUTED, true))
	return row

# ---------------------------------------------------------------------------
# Inputs

static func line_edit(text: String, placeholder: String, fs: int = 24, width: float = 320.0) -> LineEdit:
	var e := LineEdit.new()
	e.text = text
	e.placeholder_text = placeholder
	e.custom_minimum_size = Vector2(width, 54)
	e.add_theme_font_override("font", BODY)
	e.add_theme_font_size_override("font_size", int(fs * 1.12))
	var n := _box(Color(0, 0, 0, 0.35), 8, Color(1, 1, 1, 0.14))
	var f := _box(Color(0, 0, 0, 0.45), 8, ORANGE)
	e.add_theme_stylebox_override("normal", n)
	e.add_theme_stylebox_override("focus", f)
	e.add_theme_color_override("caret_color", ORANGE)
	e.add_theme_color_override("selection_color", Color(ORANGE.r, ORANGE.g, ORANGE.b, 0.4))
	e.add_theme_color_override("font_placeholder_color", Color(1, 1, 1, 0.35))
	return e

static func option(items: Array, selected: int, fs: int = 22, width: float = 240.0) -> OptionButton:
	var o := OptionButton.new()
	for it in items:
		o.add_item(str(it))
	o.select(selected)
	o.custom_minimum_size = Vector2(width, 52)
	o.focus_mode = Control.FOCUS_NONE
	o.add_theme_font_override("font", BODY)
	o.add_theme_font_size_override("font_size", int(fs * 1.12))
	o.get_popup().add_theme_font_override("font", BODY)
	o.get_popup().add_theme_font_size_override("font_size", int(fs * 1.12))
	o.add_theme_stylebox_override("normal", _box(Color(0, 0, 0, 0.35), 8, Color(1, 1, 1, 0.14)))
	o.add_theme_stylebox_override("hover", _box(Color(0, 0, 0, 0.45), 8, Color(1, 1, 1, 0.3)))
	o.add_theme_stylebox_override("pressed", _box(Color(0, 0, 0, 0.5), 8, ORANGE))
	return o

## Row of toggle chips (one selected). cb(i) is called when the selection changes.
static func chips(items: Array, selected: int, cb: Callable, fs: int = 18, min_w: float = 0.0, col: Color = ORANGE) -> HBoxContainer:
	var row := hbox(6)
	var group := ButtonGroup.new()
	for i in items.size():
		var b := Button.new()
		b.text = str(items[i]).to_upper()
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = i == selected
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(min_w, 46)
		b.add_theme_font_override("font", DISPLAY)
		b.add_theme_font_size_override("font_size", fs)
		var off := _box(Color(1, 1, 1, 0.07), 6, Color(1, 1, 1, 0.12))
		off.skew = Vector2(SKEW * 0.7, 0)
		off.content_margin_left = 14
		off.content_margin_right = 14
		var hov := off.duplicate()
		hov.bg_color = Color(1, 1, 1, 0.14)
		var on := _box(col, 6, col.lightened(0.25))
		on.skew = Vector2(SKEW * 0.7, 0)
		on.content_margin_left = 14
		on.content_margin_right = 14
		b.add_theme_stylebox_override("normal", off)
		b.add_theme_stylebox_override("hover", hov)
		b.add_theme_stylebox_override("pressed", on)
		b.add_theme_stylebox_override("hover_pressed", on)
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.add_theme_color_override("font_color", MUTED)
		b.add_theme_color_override("font_hover_color", TEXT)
		b.add_theme_color_override("font_pressed_color", Color.WHITE)
		b.add_theme_color_override("font_hover_pressed_color", Color.WHITE)
		b.toggled.connect(func(on_now: bool):
			if on_now:
				Sfx.play("pickup", -16.0, 1.8)
				cb.call(i))
		row.add_child(b)
	return row

## "< value >" stepper. Keep the returned object to change values or read the index.
class Stepper extends HBoxContainer:
	var values: Array = []
	var index := 0
	var on_change: Callable
	var value_label: Label
	var suffix := ""

	func setup(vals: Array, idx: int, cb: Callable, width: float, sfx: String) -> void:
		values = vals
		index = clampi(idx, 0, vals.size() - 1)
		on_change = cb
		suffix = sfx
		add_theme_constant_override("separation", 6)
		var ui = load("res://scripts/ui/UI.gd")
		add_child(ui.button("", func(): step(-1), 16, Vector2(46, 46), ui.STEEL, "left"))
		var box := PanelContainer.new()
		box.add_theme_stylebox_override("panel", ui._box(Color(0, 0, 0, 0.35), 6, Color(1, 1, 1, 0.12)))
		box.custom_minimum_size = Vector2(width, 46)
		value_label = ui.label("", 22, ui.TEXT, true)
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		box.add_child(value_label)
		add_child(box)
		add_child(ui.button("", func(): step(1), 16, Vector2(46, 46), ui.STEEL, "right"))
		_show()

	func step(d: int) -> void:
		set_index(clampi(index + d, 0, values.size() - 1))

	func set_index(i: int) -> void:
		if i == index:
			return
		index = i
		_show()
		if on_change.is_valid():
			on_change.call(index)

	func set_values(vals: Array, idx: int) -> void:
		values = vals
		index = clampi(idx, 0, vals.size() - 1)
		_show()

	func value():
		return values[index]

	func _show() -> void:
		value_label.text = str(values[index]) + suffix

static func stepper(values: Array, idx: int, cb: Callable = Callable(), width: float = 120.0, suffix: String = "") -> Stepper:
	var s := Stepper.new()
	s.setup(values, idx, cb, width, suffix)
	return s

## Pill-shaped on/off switch.
static func switch(on: bool, cb: Callable) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.button_pressed = on
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(84, 44)
	for k in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		b.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	b.draw.connect(func():
		var r := Rect2(Vector2(2, 4), b.size - Vector2(4, 8))
		var rad := r.size.y * 0.5
		var col := GREEN if b.button_pressed else Color(0.25, 0.27, 0.32)
		b.draw_circle(r.position + Vector2(rad, rad), rad, col)
		b.draw_circle(r.end - Vector2(rad, rad), rad, col)
		b.draw_rect(Rect2(r.position + Vector2(rad, 0), Vector2(r.size.x - rad * 2, r.size.y)), col)
		var kx := r.end.x - rad if b.button_pressed else r.position.x + rad
		b.draw_circle(Vector2(kx, r.get_center().y), rad - 4, Color.WHITE))
	b.toggled.connect(func(v: bool): Sfx.play("pickup", -16.0, 1.8); cb.call(v))
	return b

# ---------------------------------------------------------------------------
# Maps

## Thumbnail of map i (made by art/make_thumbs.gd), or null.
static func map_thumb(i: int) -> Texture2D:
	var p := "res://assets/maps/thumb_%d.png" % i
	return load(p) if ResourceLoader.exists(p) else null

## A map picture with the name on a dark strip. Returns a control of the given size.
static func map_card(i: int, map_name: String, size: Vector2, selected: bool = false) -> Control:
	var c := Control.new()
	c.custom_minimum_size = size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex := map_thumb(i)
	c.draw.connect(func():
		var r := Rect2(Vector2.ZERO, c.size)
		if tex:
			c.draw_texture_rect(tex, r, false)
		else:
			c.draw_rect(r, STEEL)
		c.draw_rect(Rect2(0, r.size.y - 30, r.size.x, 30), Color(0, 0, 0, 0.6))
		c.draw_string(DISPLAY, Vector2(10, r.size.y - 9), map_name.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color.WHITE)
		c.draw_rect(r, ORANGE if selected else Color(1, 1, 1, 0.18), false, 4.0 if selected else 2.0))
	return c

## Selectable map card (toggle in a ButtonGroup). cb(i) runs when it gets picked.
static func map_button(i: int, map_name: String, size: Vector2, selected: bool, group: ButtonGroup, cb: Callable) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.button_group = group
	b.button_pressed = selected
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = size
	for k in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		b.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	var tex := map_thumb(i)
	b.draw.connect(func():
		var on := b.button_pressed
		var r := Rect2(Vector2.ZERO, b.size)
		if tex:
			b.draw_texture_rect(tex, r, false, Color(1, 1, 1) if on or b.is_hovered() else Color(0.7, 0.72, 0.78))
		else:
			b.draw_rect(r, STEEL)
		b.draw_rect(Rect2(0, r.size.y - 32, r.size.x, 32), Color(0, 0, 0, 0.65))
		b.draw_string(DISPLAY, Vector2(12, r.size.y - 10), map_name.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE if on else Color(1, 1, 1, 0.8))
		if on:
			b.draw_rect(r.grow(-2), ORANGE, false, 4.0)
			b.draw_colored_polygon(PackedVector2Array([Vector2(r.size.x - 40, 0), Vector2(r.size.x, 0), Vector2(r.size.x, 40)]), ORANGE)
			Icons.draw(b, "check", Vector2(r.size.x - 13, 12), 16, Color.WHITE)
		else:
			b.draw_rect(r, Color(1, 1, 1, 0.2), false, 2.0))
	b.toggled.connect(func(on_now: bool):
		if on_now:
			Sfx.play("pickup", -16.0, 1.8)
			cb.call(i))
	return b

# ---------------------------------------------------------------------------
# Screens

## Animated map backdrop + a dark gradient so text stays readable.
static func background(parent: Control) -> void:
	RenderingServer.set_default_clear_color(Color(0.06, 0.08, 0.13))
	var bd := Backdrop.new()
	parent.add_child(bd)
	var shade := Control.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.draw.connect(func():
		var s := shade.size
		var c0 := Color(0.04, 0.05, 0.09, 0.82)
		var c1 := Color(0.04, 0.05, 0.09, 0.35)
		shade.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0), s, Vector2(0, s.y)]),
			PackedColorArray([c0, c1, c1, c0]))
		shade.draw_polygon(PackedVector2Array([Vector2(0, s.y * 0.75), Vector2(s.x, s.y * 0.75), s, Vector2(0, s.y)]),
			PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.55), Color(0, 0, 0, 0.55)]))
		# Thin hazard stripe along the bottom edge
		var y := s.y - 6
		var x := -20.0
		while x < s.x:
			shade.draw_colored_polygon(PackedVector2Array([Vector2(x, s.y), Vector2(x + 14, y), Vector2(x + 28, y), Vector2(x + 14, s.y)]), Color(ORANGE.r, ORANGE.g, ORANGE.b, 0.8))
			x += 28.0)
	parent.add_child(shade)

## Standard screen: backdrop, a top bar with a back button and a title, and a content
## area below it. Returns the content container (fills the rest of the screen).
static func screen(parent: Control, title_text: String, sub: String, back_cb: Callable, accent: Color = ORANGE) -> MarginContainer:
	background(parent)
	var top := MarginContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = 96
	for side in ["left", "right"]:
		top.add_theme_constant_override("margin_" + side, 36)
	top.add_theme_constant_override("margin_top", 22)
	parent.add_child(top)
	var row := hbox(22)
	top.add_child(row)
	row.add_child(button("Back", back_cb, 18, Vector2(130, 52), STEEL, "back"))
	row.add_child(header(title_text, sub, accent, 32))
	var body := MarginContainer.new()
	body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body.offset_top = 104
	for side in ["left", "right"]:
		body.add_theme_constant_override("margin_" + side, 36)
	body.add_theme_constant_override("margin_bottom", 26)
	parent.add_child(body)
	return body

static func center_column(parent: Control, sep: int = 14) -> VBoxContainer:
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(cc)
	var vb := vbox(sep)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	cc.add_child(vb)
	return vb
