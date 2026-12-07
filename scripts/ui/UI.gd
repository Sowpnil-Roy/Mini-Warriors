extends RefCounted
## Small helpers to build good-looking, phone-friendly UI from code.

static func _box(c: Color, radius: int = 12, border: Color = Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	if border.a > 0:
		sb.border_color = border
		sb.set_border_width_all(2)
	return sb

static func button(text: String, cb: Callable, fs: int = 24, min_size: Vector2 = Vector2(320, 64), col: Color = Color(0.93, 0.55, 0.15)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", fs)
	b.add_theme_stylebox_override("normal", _box(col))
	b.add_theme_stylebox_override("hover", _box(col.lightened(0.15)))
	b.add_theme_stylebox_override("pressed", _box(col.darkened(0.2)))
	b.add_theme_stylebox_override("disabled", _box(Color(0.4, 0.4, 0.4)))
	b.add_theme_stylebox_override("focus", _box(Color(0, 0, 0, 0)))
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color(1, 1, 0.85))
	if cb.is_valid():
		b.pressed.connect(func(): Sfx.play("pickup", -14.0, 1.5); cb.call())
	return b

static func label(text: String, fs: int = 22, col: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("outline_size", 4)
	return l

static func panel() -> PanelContainer:
	var p := PanelContainer.new()
	var sb := _box(Color(0.08, 0.1, 0.16, 0.92), 18, Color(1, 1, 1, 0.15))
	sb.content_margin_left = 30
	sb.content_margin_right = 30
	sb.content_margin_top = 22
	sb.content_margin_bottom = 22
	p.add_theme_stylebox_override("panel", sb)
	return p

static func line_edit(text: String, placeholder: String, fs: int = 24, width: float = 320.0) -> LineEdit:
	var e := LineEdit.new()
	e.text = text
	e.placeholder_text = placeholder
	e.custom_minimum_size = Vector2(width, 56)
	e.add_theme_font_size_override("font_size", fs)
	e.add_theme_stylebox_override("normal", _box(Color(1, 1, 1, 0.12), 10, Color(1, 1, 1, 0.25)))
	e.add_theme_stylebox_override("focus", _box(Color(1, 1, 1, 0.18), 10, Color(0.95, 0.6, 0.2)))
	return e

static func option(items: Array, selected: int, fs: int = 22, width: float = 240.0) -> OptionButton:
	var o := OptionButton.new()
	for it in items:
		o.add_item(str(it))
	o.select(selected)
	o.custom_minimum_size = Vector2(width, 52)
	o.add_theme_font_size_override("font_size", fs)
	o.get_popup().add_theme_font_size_override("font_size", fs)
	o.add_theme_stylebox_override("normal", _box(Color(1, 1, 1, 0.12), 10))
	o.add_theme_stylebox_override("hover", _box(Color(1, 1, 1, 0.2), 10))
	o.add_theme_stylebox_override("pressed", _box(Color(1, 1, 1, 0.25), 10))
	return o

## Menu background: sky gradient with simple hills and a jetpack soldier silhouette.
static func background(parent: Control) -> void:
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.1, 0.16, 0.28)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(bg)
	var deco := Control.new()
	deco.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	deco.draw.connect(func():
		var s := deco.size
		deco.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(s.x, 0), Vector2(s.x, s.y), Vector2(0, s.y)]),
			PackedColorArray([Color(0.13, 0.25, 0.45), Color(0.13, 0.25, 0.45), Color(0.85, 0.5, 0.3), Color(0.85, 0.5, 0.3)]))
		var pts := PackedVector2Array([Vector2(0, s.y)])
		var x := 0.0
		var i := 0
		while x <= s.x + 200:
			pts.append(Vector2(x, s.y * 0.72 - (sin(i * 1.3) * 0.5 + 0.5) * s.y * 0.18))
			x += 160.0
			i += 1
		pts.append(Vector2(s.x + 200, s.y))
		deco.draw_colored_polygon(pts, Color(0.12, 0.12, 0.2))
	)
	parent.add_child(deco)

static func center_column(parent: Control, sep: int = 14) -> VBoxContainer:
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(cc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", sep)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	cc.add_child(vb)
	return vb
