extends RefCounted
## Simple bot AI (runs only on the host). Finds the nearest enemy, keeps a good distance
## for its weapon, flies over obstacles, picks up guns and throws grenades sometimes.

const W = preload("res://scripts/game/Weapons.gd")

var difficulty := 1
var see_time := 0.0
var aim_err := 0.0
var aim_err_t := 0.0
var wander_x := 1.0
var wander_t := 0.0
var stuck_t := 0.0
var last_x := 0.0
var hover_t := 0.0
var grenade_cd := 6.0
var pickup_cd := 0.0
var last_aim := Vector2.RIGHT

func think(bot, world, delta: float) -> Dictionary:
	var out := {"move": Vector2.ZERO, "shoot": false, "aim": last_aim, "actions": []}
	if not bot.alive:
		see_time = 0.0
		return out
	grenade_cd -= delta
	pickup_cd -= delta
	wander_t -= delta
	hover_t -= delta
	var pos: Vector2 = bot.global_position
	var eye := pos + Vector2(0, -6)

	# --- choose target
	var target = null
	var best := INF
	var target_vis := false
	for p in world.players.values():
		if p == bot or not p.alive or p.invuln:
			continue
		var d: float = pos.distance_to(p.global_position)
		if d > 2600.0:
			continue
		var vis: bool = world.line_clear(eye, p.global_position + Vector2(0, -6))
		var score := d * (0.45 if vis else 1.0)
		if score < best:
			best = score
			target = p
			target_vis = vis

	var def: Dictionary = W.get_def(bot.weapon_id())
	var mx := 0.0
	var fly := false

	if target != null:
		var tp: Vector2 = target.global_position
		var to := tp - pos
		var dist := to.length()
		if target_vis:
			see_time += delta
			aim_err_t -= delta
			if aim_err_t <= 0.0:
				aim_err = randf_range(-1.0, 1.0) * [0.2, 0.11, 0.05][difficulty]
				aim_err_t = 0.35
			var lead: Vector2 = target.velocity * (dist / 3000.0)
			out["aim"] = (to + lead).normalized().rotated(aim_err)
			var rng: float = 1400.0 if def["proj"] else float(def["range"])
			var react: float = [0.75, 0.45, 0.22][difficulty]
			if see_time > react and dist < rng * 0.95:
				out["shoot"] = true
			if grenade_cd <= 0.0 and bot.grenades > 0 and dist < 480.0 and dist > 160.0 and randf() < 0.03:
				out["actions"].append("grenade")
				grenade_cd = randf_range(6.0, 12.0)
		else:
			see_time = 0.0
			out["aim"] = to.normalized()
		var ideal := 600.0
		match bot.weapon_id():
			W.SHOTGUN, W.UZI:
				ideal = 300.0
			W.SNIPER, W.M14:
				ideal = 1000.0
			W.ROCKET:
				ideal = 700.0
		if not target_vis:
			ideal = 120.0
		if absf(to.x) > ideal:
			mx = signf(to.x)
		elif absf(to.x) < ideal * 0.45:
			mx = -signf(to.x)
		else:
			if wander_t <= 0.0:
				wander_x = [-1.0, 0.0, 1.0].pick_random()
				wander_t = randf_range(0.5, 1.4)
			mx = wander_x
		if to.y < -70.0 and (not target_vis or dist > ideal * 0.6):
			fly = true
		if target_vis and hover_t <= 0.0 and randf() < 0.01:
			hover_t = randf_range(0.4, 1.0)
	else:
		# No target: go grab a weapon or wander.
		var pk = world.nearest_pickup(pos, 1200.0)
		if bot.slots[1] == -1 and pk != null:
			var to2: Vector2 = pk["pos"] - pos
			mx = signf(to2.x) if absf(to2.x) > 20.0 else 0.0
			fly = to2.y < -60.0
		else:
			if wander_t <= 0.0:
				wander_x = [-1.0, 1.0].pick_random()
				wander_t = randf_range(1.5, 3.5)
			mx = wander_x
			if randf() < 0.01:
				hover_t = randf_range(0.5, 1.2)
		out["aim"] = Vector2(signf(mx) if mx != 0.0 else signf(last_aim.x), 0.0).normalized()
		if out["aim"] == Vector2.ZERO:
			out["aim"] = Vector2.RIGHT

	if hover_t > 0.0 and bot.fuel > 25.0:
		fly = true
	# Fly over walls in front.
	if mx != 0.0 and world.wall_ahead(pos, mx):
		fly = true
	# Stuck detection
	if absf(pos.x - last_x) < 1.0 and mx != 0.0:
		stuck_t += delta
	else:
		stuck_t = 0.0
	last_x = pos.x
	if stuck_t > 0.6:
		fly = true
		if stuck_t > 2.0:
			wander_x = -mx
			wander_t = 1.5
			stuck_t = 0.0
	# Fuel management: stop flying when nearly empty (land and refuel).
	if bot.fuel < 8.0:
		fly = false

	# Pick up a better weapon if standing on one.
	if pickup_cd <= 0.0 and bot.slots[1] == -1:
		var near = world.nearest_pickup(pos, 60.0)
		if near != null:
			out["actions"].append("pickup")
			pickup_cd = 1.0

	out["move"] = Vector2(mx, -1.0 if fly else 0.0)
	last_aim = out["aim"]
	return out
