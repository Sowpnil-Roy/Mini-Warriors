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
const TEAM_COLORS := [Color(0.88, 0.24, 0.2), Color(0.22, 0.46, 0.95)]
const Look = preload("res://scripts/game/Look.gd")
const HAT_NAMES = Look.NAMES   # character names (the "hat" field picks the character)

enum Mode { LOCAL, SERVER_SIM, INTERP, PREVIEW }

var peer_id := 0
var pname := ""
var color_idx := 0
var hat := 0
var team := -1          # -1 in free-for-all, 0 red, 1 blue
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
var gren_type := 0      # W.G_FRAG, G_STICKY, G_TOXIC or G_MINE
var armor := 0.0        # absorbs part of the damage (Armor item)
var boost := false      # Fuel Cell: endless jetpack fuel
var burning := false
var kills := 0
var deaths := 0
var caps := 0
var invuln := false
var spawn_id := 0
var carry_flag := -1    # team index of the flag this player is carrying, or -1

# Server-only state
var shooting := false
var shoot_cd := 0.0
var melee_cd := 0.0
var reload_t := 0.0
var respawn_t := 0.0
var invuln_t := 0.0
var last_hit_t := -100.0
var last_attacker := 0
var bot_input := {}
var boost_t := 0.0
var burn_t := 0.0
var burn_owner := 0
var burst_left := 0     # shots left in the current Burst Rifle burst

# Interpolation (remote players)
var target_pos := Vector2.ZERO
var target_vel := Vector2.ZERO
var target_time := 0.0

# Visuals
var anim_t := 0.0
var flash_t := 0.0
var recoil := 0.0
var melee_t := 0.0
var spin := 0.0         # minigun spin-up, 0..1 (also gates firing on the host)
var spin_rot := 0.0     # minigun barrel angle (visual)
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
	cap.height = 68.0
	shape.shape = cap
	shape.position = Vector2(0, -8)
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
		carry_flag = -1

func weapon_id() -> int:
	return slots[cur_slot]

## Body color: the team color in team modes, otherwise the player's own color.
func color() -> Color:
	if team >= 0:
		return TEAM_COLORS[team & 1]
	return COLORS[color_idx % COLORS.size()]

func own_color() -> Color:
	return COLORS[color_idx % COLORS.size()]

## Moves the player. move: x = walk (-1..1), y < -0.35 means jetpack up.
func simulate(move: Vector2, delta: float) -> void:
	if not alive:
		return
	var mx := move.x if absf(move.x) > 0.15 else 0.0
	var want_fly := move.y < -0.35
	if boost:
		fuel = FUEL_MAX
	flying = want_fly and fuel > 0.5
	if flying:
		var thrust := clampf((-move.y - 0.35) / 0.45, 0.55, 1.0)
		velocity.y -= JET_FORCE * thrust * delta
		if not boost:
			fuel = maxf(0.0, fuel - FUEL_DRAIN * delta)
	else:
		fuel = minf(FUEL_MAX, fuel + (FUEL_REGEN_GROUND if is_on_floor() else FUEL_REGEN_AIR) * delta)
	if move.y > 0.6 and not is_on_floor():
		velocity.y += GRAVITY * 0.6 * delta  # dive down faster
	velocity.y += GRAVITY * delta
	velocity.y = clampf(velocity.y, -MAX_RISE, MAX_FALL)
	var accel := GROUND_ACCEL if is_on_floor() else AIR_ACCEL
	var speed := RUN_SPEED * float(W.get_def(weapon_id()).get("move", 1.0))
	velocity.x = move_toward(velocity.x, mx * speed, accel * delta)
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
	melee_t = maxf(0.0, melee_t - delta)
	# Minigun: barrels spin up while the trigger is held.
	var spin_time := float(W.get_def(weapon_id()).get("spin", 0.0))
	if spin_time > 0.0 and shooting and alive:
		spin = minf(1.0, spin + delta / spin_time)
	else:
		spin = maxf(0.0, spin - delta * 1.5)
	spin_rot += spin * delta * 40.0
	visible = alive
	if alive:
		queue_redraw()

func on_fired(kick: float) -> void:
	recoil = minf(10.0, kick / 12.0)

func on_hit() -> void:
	flash_t = 0.12

func on_melee() -> void:
	melee_t = 0.22

func _draw() -> void:
	Look.draw(self, self)
	var facing := 1.0 if aim.x >= 0.0 else -1.0
	if burning:
		for k in 6:
			var ph := anim_t * 11.0 + k * 2.3
			var c := Vector2(-11.0 + k * 4.4, 10.0 - fmod(k * 13.0, 34.0))
			var h := 11.0 + 4.0 * sin(ph)
			var tip := c + Vector2(sin(ph) * 2.5, -h)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-4.5, 0), c + Vector2(4.5, 0), tip]), Color(1, 0.42, 0.08, 0.85))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-2.2, 0), c + Vector2(2.2, 0), c + (tip - c) * 0.6]), Color(1, 0.9, 0.4, 0.9))
	# Knife slash
	if melee_t > 0.0:
		var k := 1.0 - melee_t / 0.22
		var base := Vector2(facing * 10.0, -8)
		var a0 := -PI * 0.55 if facing > 0 else -PI * 0.45
		var sweep := lerpf(0.0, PI * 0.9, k) * facing
		draw_arc(base, 34.0, a0, a0 + sweep, 12, Color(1, 1, 1, 0.75 * (1.0 - k)), 5.0)
		var tip := base + Vector2.from_angle(a0 + sweep) * 30.0
		draw_line(base, tip, Color(0.85, 0.88, 0.92), 3.0)
	if reloading:
		draw_arc(Vector2(0, -88), 9.0, 0, TAU, 20, Color(1, 1, 1, 0.8), 3.0)
	# Name + HP bar (other players)
	if mode == Mode.INTERP or mode == Mode.SERVER_SIM:
		var w := 44.0
		draw_rect(Rect2(-w / 2, -66, w, 6), Color(0, 0, 0, 0.55))
		var hc := Color(0.3, 0.9, 0.3) if hp > 50 else (Color(0.95, 0.75, 0.2) if hp > 25 else Color(0.95, 0.25, 0.2))
		draw_rect(Rect2(-w / 2 + 1, -65, (w - 2) * clampf(hp / MAX_HP, 0, 1), 4), hc)
		var ts := font.get_string_size(pname, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
		var nc := Color.WHITE if team < 0 else (TEAM_COLORS[team & 1] as Color).lightened(0.45)
		draw_string_outline(font, Vector2(-ts.x / 2, -72), pname, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, Color(0, 0, 0, 0.7))
		draw_string(font, Vector2(-ts.x / 2, -72), pname, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, nc)
