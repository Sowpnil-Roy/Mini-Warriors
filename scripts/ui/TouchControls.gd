extends Control
## Touch controls: two joysticks and action buttons, placed by the player's layout
## (Settings.layout, see Layout.gd). Multi-touch safe.
## Left stick: walk left/right, push up = jetpack. Right stick: aim, push far = shoot.
## Taps on the top panels: weapon panel = swap gun, pause icon in the status panel = pause.
## With edit_mode on (Controls editor) every control is drawn and input is ignored.

const UI = preload("res://scripts/ui/UI.gd")
const Icons = preload("res://scripts/ui/Icons.gd")
const W = preload("res://scripts/game/Weapons.gd")
const Layout = preload("res://scripts/ui/Layout.gd")

## Button look: icon and fill color.
const BTN := {
	"zoom": ["target", Color(0.22, 0.26, 0.34)],
	"reload": ["reload", Color(0.22, 0.26, 0.34)],
	"score": ["list", Color(0.22, 0.26, 0.34)],
	"grenade": ["grenade", Color(0.28, 0.4, 0.2)],
	"melee": ["knife", Color(0.62, 0.17, 0.12)],
	"pick": ["hand", Color(0.95, 0.62, 0.12)],
}

var edit_mode := false
var layout: Dictionary = {}       # the layout to use; the HUD passes Settings.layout
var FIRE_THRESHOLD := 0.55

var left_idx := -1
var right_idx := -1
var left_origin := Vector2.ZERO
var right_origin := Vector2.ZERO
var left_vec := Vector2.ZERO
var right_vec := Vector2.ZERO
var last_aim := Vector2.RIGHT
var touch_used := false
var shown := {}          # button name -> visible
var subs := {}           # button name -> small text under the icon
var swap_ok := false     # the weapon panel swaps only with two guns
var btn_touch := {}      # touch index -> button name
var pressed_queue := []
var gren_type := 0       # current grenade type, drawn on the grenade button
var zoom_idx := 0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	touch_used = Settings.is_touch() or edit_mode
	FIRE_THRESHOLD = Settings.fire_threshold()
	if layout.is_empty():
		layout = Settings.layout
	zoom_idx = Settings.zoom_idx
	modulate.a = Settings.ctl_opacity
	for n in Layout.BUTTONS:
		shown[n] = n != "pick"
		subs[n] = ""

func _screen() -> Vector2:
	return size if size.x > 10 else get_viewport_rect().size

func stick_r(n: String) -> float:
	return Layout.radius(layout, n) - 10.0

func set_button(n: String, vis: bool, sub: String = "") -> void:
	shown[n] = vis
	subs[n] = sub

func take_actions() -> Array:
	var out := pressed_queue.duplicate()
	pressed_queue.clear()
	return out

func is_firing() -> bool:
	return right_idx != -1 and right_vec.length() > FIRE_THRESHOLD

func release_all() -> void:
	left_idx = -1
	right_idx = -1
	left_vec = Vector2.ZERO
	right_vec = Vector2.ZERO
	btn_touch.clear()

## Which control a touch at p hits: a button / panel action name, or "".
func _hit(p: Vector2) -> String:
	var s := _screen()
	for n in Layout.BUTTONS:
		if shown.get(n, false) and p.distance_to(Layout.center(layout, n, s)) < Layout.radius(layout, n) * 1.15:
			return n
	if Layout.pause_rect(layout, s).grow(6).has_point(p):
		return "pause"
	if swap_ok and Layout.rect(layout, "weapon", s).grow(6).has_point(p):
		return "swap"
	return ""

## Stick origin for a new touch: the stick's place, unless the thumb lands far from it.
func _origin(n: String, p: Vector2) -> Vector2:
	var c := Layout.center(layout, n, _screen())
	return c if p.distance_to(c) < stick_r(n) * 1.6 else p

func _input(event: InputEvent) -> void:
	if edit_mode or not is_visible_in_tree():
		return
	var s := _screen()
	if event is InputEventScreenTouch:
		touch_used = true
		var p: Vector2 = event.position
		if event.pressed:
			var hit := _hit(p)
			if hit != "":
				btn_touch[event.index] = hit
				pressed_queue.append(hit)
				return
			if p.y < s.y * 0.2:
				return
			if p.x < s.x * 0.5:
				if left_idx == -1:
					left_idx = event.index
					left_origin = _origin("lstick", p)
					_drag_left(p)
			else:
				if right_idx == -1:
					right_idx = event.index
					right_origin = _origin("rstick", p)
					_drag_right(p)
		else:
			if event.index == left_idx:
				left_idx = -1
				left_vec = Vector2.ZERO
			elif event.index == right_idx:
				right_idx = -1
				right_vec = Vector2.ZERO
			btn_touch.erase(event.index)
	elif event is InputEventScreenDrag:
		if event.index == left_idx:
			_drag_left(event.position)
		elif event.index == right_idx:
			_drag_right(event.position)

func _drag_left(p: Vector2) -> void:
	var r := stick_r("lstick")
	var d := p - left_origin
	if d.length() > r:
		# Past the rim: the stick follows the thumb.
		left_origin = p - d.normalized() * r
		d = p - left_origin
	left_vec = d / r

func _drag_right(p: Vector2) -> void:
	var r := stick_r("rstick")
	var d := p - right_origin
	if d.length() > r * 1.15:
		right_origin = p - d.normalized() * r * 1.15
		d = p - right_origin
	right_vec = (d / r).limit_length(1.0)
	if right_vec.length() > 0.2:
		last_aim = right_vec.normalized()

func _process(_delta: float) -> void:
	queue_redraw()

func _stick(n: String, origin: Vector2, vec: Vector2, active: bool, firing: bool) -> void:
	var r := stick_r(n)
	var a := 0.75 if active else 0.5
	draw_circle(origin, r + 8, Color(0.03, 0.04, 0.08, a * 0.55))
	draw_arc(origin, r + 8, 0, TAU, 64, Color(1, 1, 1, a * 0.7), 3.0, true)
	draw_arc(origin, r * 0.62, 0, TAU, 48, Color(1, 1, 1, a * 0.18), 2.0, true)
	for i in 4:
		var d := Vector2.from_angle(i * PI / 2)
		var tip := origin + d * (r - 8)
		draw_colored_polygon(PackedVector2Array([tip + d * 7, tip - d * 3 + d.rotated(PI / 2) * 7, tip - d * 3 - d.rotated(PI / 2) * 7]), Color(1, 1, 1, a * 0.45))
	if n == "rstick":
		# Fire ring: pushing the knob past it shoots.
		var fc := Color(1, 0.3, 0.2, 0.85) if firing else Color(1, 0.35, 0.25, 0.35)
		draw_arc(origin, r * FIRE_THRESHOLD, 0, TAU, 48, fc, 2.5, true)
	var knob := origin + vec * r
	var kc := Color(1, 0.3, 0.22, 0.9) if firing else Color(0.92, 0.94, 1.0, a + 0.2)
	draw_circle(knob, r * 0.46, Color(0, 0, 0, 0.3))
	draw_circle(knob, r * 0.42, kc)
	draw_circle(knob, r * 0.3, kc.lightened(0.2))
	if not active:
		Icons.draw(self, "fire" if n == "rstick" else "joystick", knob, r * 0.34, Color(0.2, 0.22, 0.28, 0.85), kc)

func _button(n: String, s: Vector2, t: float) -> void:
	var c := Layout.center(layout, n, s)
	var r := Layout.radius(layout, n)
	var held := btn_touch.values().has(n)
	var spec: Array = BTN[n]
	var col: Color = spec[1]
	if n == "pick" and not edit_mode:
		r *= 1.0 + 0.05 * sin(t * 6.0)
	draw_circle(c, r + 3, Color(0, 0, 0, 0.35))
	draw_circle(c, r, Color(col.r, col.g, col.b, 0.92 if held else 0.7))
	draw_arc(c, r, 0, TAU, 48, Color(1, 1, 1, 0.9 if held else 0.6), 3.0, true)
	var sub: String = subs.get(n, "")
	if n == "zoom":
		sub = Layout.ZOOM_LABELS[clampi(zoom_idx, 0, Layout.ZOOMS.size() - 1)]
	elif edit_mode and n == "pick":
		sub = "PICK"
	elif edit_mode and n == "grenade":
		sub = "x3"
	var has_sub := sub != ""
	var ic := c + Vector2(0, -r * 0.16 if has_sub else 0.0)
	if n == "grenade":
		W.draw_grenade(self, clampi(gren_type, 0, 3), ic, r / 24.0, t)
	else:
		Icons.draw(self, spec[0], ic, r * (0.8 if has_sub else 0.95), Color.WHITE, col)
	if has_sub:
		var fs := int(maxf(11.0, r * 0.3))
		var sw := UI.DISPLAY.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var sp := c + Vector2(-sw / 2, r * 0.72)
		draw_string_outline(UI.DISPLAY, sp, sub, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.75))
		draw_string(UI.DISPLAY, sp, sub, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 0.85))

func _draw() -> void:
	if not touch_used:
		return
	var s := _screen()
	var t := Time.get_ticks_msec() / 1000.0
	var lo := left_origin if left_idx != -1 else Layout.center(layout, "lstick", s)
	var ro := right_origin if right_idx != -1 else Layout.center(layout, "rstick", s)
	_stick("lstick", lo, left_vec, left_idx != -1, false)
	_stick("rstick", ro, right_vec, right_idx != -1, is_firing())
	for n in Layout.BUTTONS:
		if edit_mode or shown.get(n, false):
			_button(n, s, t)
