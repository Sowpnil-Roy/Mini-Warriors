extends CharacterBody2D
## A soldier with a jetpack. Movement code is shared by the local player and server-side bots.

const W = preload("res://scripts/game/Weapons.gd")

const GRAVITY := 1500.0
const RUN_SPEED := 340.0
const GROUND_ACCEL := 2800.0
const AIR_ACCEL := 1700.0
const JET_FORCE := 3000.0
const MAX_RISE := 540.0
const MAX_FALL := 950.0
const FUEL_MAX := 100.0
const FUEL_DRAIN := 30.0
const FUEL_REGEN_GROUND := 45.0
const FUEL_REGEN_AIR := 12.0
const MAX_HP := 100.0

const COLORS := [Color(0.9, 0.25, 0.25), Color(0.25, 0.5, 0.95), Color(0.3, 0.75, 0.3), Color(0.95, 0.8, 0.2),
	Color(0.65, 0.35, 0.85), Color(0.95, 0.55, 0.15), Color(0.2, 0.8, 0.85), Color(0.95, 0.45, 0.7),
	Color(0.55, 0.55, 0.6), Color(0.6, 0.4, 0.25)]

enum Mode { LOCAL, SERVER_SIM, INTERP }

var peer_id := 0
var pname := ""
var color_idx := 0
var is_bot := false
var mode := Mode.INTERP

# Synced state
var hp := MAX_HP
var alive := false
var aim := Vector2.RIGHT
var flying := false
var fuel := FUEL_MAX
var slots := [W.PISTOL, -1]
var cur_slot := 0
var ammo := [12, 0]
var reserve := [-1, 0]
var reloading := false
var grenades := 3
var kills := 0
var deaths := 0
var invuln := false
var spawn_id := 0

# Server-only state
var shooting := false
var shoot_cd := 0.0
var reload_t := 0.0
var respawn_t := 0.0
var invuln_t := 0.0
var last_hit_t := -100.0
var last_attacker := 0
var bot_input := {}

# Interpolation (remote players)
var target_pos := Vector2.ZERO
var target_vel := Vector2.ZERO
var target_time := 0.0

# Visuals
var anim_t := 0.0
var flash_t := 0.0
var recoil := 0.0
var font: Font

func _ready() -> void:
	font = ThemeDB.fallback_font
	collision_layer = 2
	collision_mask = 1
	floor_max_angle = deg_to_rad(52)
	floor_snap_length = 10.0
	var shape := CollisionShape2D.new()
	var cap := CapsuleShape2D.new()
	cap.radius = 15.0
	cap.height = 56.0
	shape.shape = cap
	shape.position = Vector2(0, -2)
	add_child(shape)
	target_pos = global_position
	visible = alive

func set_alive(v: bool) -> void:
	alive = v
	visible = v
	collision_layer = 2 if v else 0
	if not v:
		flying = false
		shooting = false

func weapon_id() -> int:
	return slots[cur_slot]

func color() -> Color:
	return COLORS[color_idx % COLORS.size()]

## Moves the player. move: x = walk (-1..1), y < -0.35 means jetpack up.
func simulate(move: Vector2, delta: float) -> void:
	if not alive:
		return
	var mx := move.x if absf(move.x) > 0.15 else 0.0
	var want_fly := move.y < -0.35
	flying = want_fly and fuel > 0.5
	if flying:
		var thrust := clampf((-move.y - 0.35) / 0.45, 0.55, 1.0)
		velocity.y -= JET_FORCE * thrust * delta
		fuel = maxf(0.0, fuel - FUEL_DRAIN * delta)
	else:
		fuel = minf(FUEL_MAX, fuel + (FUEL_REGEN_GROUND if is_on_floor() else FUEL_REGEN_AIR) * delta)
	if move.y > 0.6 and not is_on_floor():
		velocity.y += GRAVITY * 0.6 * delta  # dive down faster
	velocity.y += GRAVITY * delta
	velocity.y = clampf(velocity.y, -MAX_RISE, MAX_FALL)
	var accel := GROUND_ACCEL if is_on_floor() else AIR_ACCEL
	velocity.x = move_toward(velocity.x, mx * RUN_SPEED, accel * delta)
	move_and_slide()

func _physics_process(delta: float) -> void:
	if mode == Mode.INTERP and alive:
		var age := minf(Time.get_ticks_msec() / 1000.0 - target_time, 0.12)
		var goal := target_pos + target_vel * age
		if global_position.distance_to(goal) > 260.0:
			global_position = goal
		else:
			global_position = global_position.lerp(goal, 1.0 - exp(-22.0 * delta))
		velocity = target_vel

func _process(delta: float) -> void:
	anim_t += delta
	flash_t = maxf(0.0, flash_t - delta)
	recoil = move_toward(recoil, 0.0, delta * 60.0)
	visible = alive
	if alive:
		queue_redraw()

func on_fired(kick: float) -> void:
	recoil = minf(10.0, kick / 12.0)

func on_hit() -> void:
	flash_t = 0.12

func _draw() -> void:
	var c := color()
	var dark := c.darkened(0.35)
	var facing := 1.0 if aim.x >= 0.0 else -1.0
	var on_floor_now := absf(velocity.y) < 5.0 and not flying
	var walking := on_floor_now and absf(velocity.x) > 30.0
	var swing := sin(anim_t * 16.0) * 7.0 if walking else 0.0
	if invuln:
		draw_circle(Vector2(0, -4), 40.0, Color(1, 1, 1, 0.18 + 0.1 * sin(anim_t * 10.0)))
	# Jetpack (on the back)
	var jx := -facing * 15.0
	draw_rect(Rect2(jx - 6, -16, 12, 26), Color(0.35, 0.37, 0.42))
	draw_rect(Rect2(jx - 4, 9, 8, 5), Color(0.2, 0.2, 0.22))
	if flying:
		var fl := 16.0 + randf() * 12.0
		draw_colored_polygon(PackedVector2Array([Vector2(jx - 5, 14), Vector2(jx + 5, 14), Vector2(jx, 14 + fl)]), Color(1, 0.6, 0.1))
		draw_colored_polygon(PackedVector2Array([Vector2(jx - 3, 14), Vector2(jx + 3, 14), Vector2(jx, 14 + fl * 0.6)]), Color(1, 0.95, 0.5))
	# Legs
	draw_line(Vector2(-4, 12), Vector2(-4 + swing, 28), dark, 7.0)
	draw_line(Vector2(4, 12), Vector2(4 - swing, 28), dark, 7.0)
	draw_rect(Rect2(-8 + swing, 26, 9, 4), Color(0.15, 0.15, 0.15))
	draw_rect(Rect2(-1 - swing, 26, 9, 4), Color(0.15, 0.15, 0.15))
	# Body
	var body_col := c.lerp(Color.WHITE, 0.7) if flash_t > 0.0 else c
	draw_rect(Rect2(-11, -14, 22, 28), body_col)
	draw_rect(Rect2(-11, 8, 22, 4), Color(0.2, 0.17, 0.12))
	# Head
	draw_circle(Vector2(0, -24), 11.0, Color(0.96, 0.8, 0.64))
	draw_rect(Rect2(-12, -36, 24, 9), dark)
	draw_rect(Rect2(-12 if facing < 0 else 0, -30, 12, 3), dark)
	draw_rect(Rect2(facing * 4.0 - 2.0, -26, 4, 4), Color(0.1, 0.1, 0.1))
	# Gun + arm
	var shoulder := Vector2(0, -6)
	var ang := aim.angle()
	draw_set_transform(shoulder - aim * recoil, ang, Vector2(1, facing))
	draw_line(Vector2(-6, 0), Vector2(10, 2), c.darkened(0.2), 6.0)
	W.draw_gun(self, weapon_id())
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if reloading:
		draw_arc(Vector2(0, -56), 9.0, 0, TAU, 20, Color(1, 1, 1, 0.8), 3.0)
	# Name + HP bar (other players)
	if mode != Mode.LOCAL:
		var w := 44.0
		draw_rect(Rect2(-w / 2, -50, w, 6), Color(0, 0, 0, 0.55))
		var hc := Color(0.3, 0.9, 0.3) if hp > 50 else (Color(0.95, 0.75, 0.2) if hp > 25 else Color(0.95, 0.25, 0.2))
		draw_rect(Rect2(-w / 2 + 1, -49, (w - 2) * clampf(hp / MAX_HP, 0, 1), 4), hc)
		var ts := font.get_string_size(pname, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
		draw_string_outline(font, Vector2(-ts.x / 2, -56), pname, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, Color(0, 0, 0, 0.7))
		draw_string(font, Vector2(-ts.x / 2, -56), pname, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
