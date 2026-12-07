extends Control
## Mini Militia style dual joysticks (floating) + action buttons. Multi-touch safe.
## Left stick: walk left/right, push up = jetpack. Right stick: aim, push far = shoot.

const STICK_R := 80.0
const FIRE_THRESHOLD := 0.55

var left_idx := -1
var right_idx := -1
var left_origin := Vector2.ZERO
var right_origin := Vector2.ZERO
var left_vec := Vector2.ZERO
var right_vec := Vector2.ZERO
var last_aim := Vector2.RIGHT
var touch_used := false
var buttons := {}        # name -> {pos, r, label, visible, sub}
var btn_touch := {}      # touch index -> button name
var pressed_queue := []
var font: Font

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	font = ThemeDB.fallback_font
	touch_used = Settings.is_touch()
	_layout()
	resized.connect(_layout)

func _layout() -> void:
	var s := size
	if s.x < 10:
		s = get_viewport_rect().size
	var old := buttons
	buttons = {
		"swap": {"pos": Vector2(s.x - 82, s.y - 330), "r": 42.0, "label": "SWAP"},
		"grenade": {"pos": Vector2(s.x - 200, s.y - 372), "r": 40.0, "label": "BOMB"},
		"reload": {"pos": Vector2(s.x - 318, s.y - 330), "r": 36.0, "label": "RELOAD"},
		"pick": {"pos": Vector2(s.x - 400, s.y - 190), "r": 46.0, "label": "PICK"},
	}
	for n in buttons:
		buttons[n]["visible"] = old.get(n, {}).get("visible", n != "pick")
		buttons[n]["sub"] = old.get(n, {}).get("sub", "")

func left_default() -> Vector2:
	return Vector2(190, size.y - 170)

func right_default() -> Vector2:
	return Vector2(size.x - 190, size.y - 165)

func set_button(n: String, vis: bool, sub: String = "") -> void:
	if buttons.has(n):
		buttons[n]["visible"] = vis
		buttons[n]["sub"] = sub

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

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		touch_used = true
		var p: Vector2 = event.position
		if event.pressed:
			for n in buttons:
				var b: Dictionary = buttons[n]
				if b["visible"] and p.distance_to(b["pos"]) < b["r"] * 1.2:
					btn_touch[event.index] = n
					pressed_queue.append(n)
					return
			if p.y < size.y * 0.25:
				return
			if p.x < size.x * 0.5:
				if left_idx == -1:
					left_idx = event.index
					left_origin = p
					left_vec = Vector2.ZERO
			else:
				if right_idx == -1:
					right_idx = event.index
					right_origin = p
					right_vec = Vector2.ZERO
		else:
			if event.index == left_idx:
				left_idx = -1
				left_vec = Vector2.ZERO
			elif event.index == right_idx:
				right_idx = -1
				right_vec = Vector2.ZERO
			btn_touch.erase(event.index)
	elif event is InputEventScreenDrag:
		var p2: Vector2 = event.position
		if event.index == left_idx:
			var d := p2 - left_origin
			if d.length() > STICK_R:
				left_origin = p2 - d.normalized() * STICK_R
				d = p2 - left_origin
			left_vec = d / STICK_R
		elif event.index == right_idx:
			var d2 := p2 - right_origin
			if d2.length() > STICK_R * 1.15:
				right_origin = p2 - d2.normalized() * STICK_R * 1.15
				d2 = p2 - right_origin
			right_vec = (d2 / STICK_R).limit_length(1.0)
			if right_vec.length() > 0.2:
				last_aim = right_vec.normalized()

func _process(_delta: float) -> void:
	queue_redraw()

func _stick(origin: Vector2, vec: Vector2, active: bool, firing: bool) -> void:
	var a := 0.55 if active else 0.28
	draw_circle(origin, STICK_R + 6, Color(0, 0, 0, a * 0.35))
	draw_arc(origin, STICK_R, 0, TAU, 48, Color(1, 1, 1, a), 3.0)
	if firing:
		draw_arc(origin, STICK_R * FIRE_THRESHOLD, 0, TAU, 36, Color(1, 0.3, 0.2, 0.7), 2.0)
	draw_circle(origin + vec * STICK_R, 34.0, Color(1, 0.3, 0.25, 0.75) if firing else Color(1, 1, 1, a + 0.15))

func _draw() -> void:
	if not touch_used:
		return
	var lo := left_origin if left_idx != -1 else left_default()
	var ro := right_origin if right_idx != -1 else right_default()
	_stick(lo, left_vec, left_idx != -1, false)
	_stick(ro, right_vec, right_idx != -1, is_firing())
	if left_idx == -1:
		draw_string(font, lo + Vector2(-34, STICK_R + 30), "MOVE / FLY", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.6))
	if right_idx == -1:
		draw_string(font, ro + Vector2(-38, STICK_R + 30), "AIM / FIRE", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.6))
	for n in buttons:
		var b: Dictionary = buttons[n]
		if not b["visible"]:
			continue
		var held := btn_touch.values().has(n)
		var bg := Color(0.95, 0.75, 0.2, 0.75) if n == "pick" else Color(0, 0, 0, 0.4)
		if held:
			bg = bg.lightened(0.3)
		draw_circle(b["pos"], b["r"], bg)
		draw_arc(b["pos"], b["r"], 0, TAU, 40, Color(1, 1, 1, 0.75), 2.5)
		var lbl: String = b["label"]
		var fs := 15
		var tw := font.get_string_size(lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, b["pos"] + Vector2(-tw / 2, 5 if b["sub"] == "" else -2), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
		if b["sub"] != "":
			var sub: String = b["sub"]
			var sw := font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			draw_string(font, b["pos"] + Vector2(-sw / 2, 16), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 0.8))
