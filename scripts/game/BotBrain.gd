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
var melee_cd := 0.0
var refueling := false
var last_aim := Vector2.RIGHT

func think(bot, world, delta: float) -> Dictionary:
	var out := {"move": Vector2.ZERO, "shoot": false, "aim": last_aim, "actions": []}
	if not bot.alive:
		see_time = 0.0
		return out
	grenade_cd -= delta
	pickup_cd -= delta
	melee_cd -= delta
	wander_t -= delta
	hover_t -= delta
	var pos: Vector2 = bot.global_position
	var eye := pos + Vector2(0, -6)

	# --- choose target
	var target = null
	var best := INF
	var target_vis := false
	for p in world.players.values():
		if p == bot or not p.alive or p.invuln or not world.is_enemy(bot, p):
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
	var dist := INF

	if target != null:
		var tp: Vector2 = target.global_position
		var to := tp - pos
		dist = to.length()
		if target_vis:
			see_time += delta
			aim_err_t -= delta
			if aim_err_t <= 0.0:
				aim_err = randf_range(-1.0, 1.0) * [0.24, 0.14, 0.07][difficulty]
				aim_err_t = 0.35
			var lead: Vector2 = target.velocity * (dist / 3000.0)
			out["aim"] = (to + lead).normalized().rotated(aim_err)
			if def["proj"] == "gl":
				# Lob grenade launcher shells: aim higher the further away the target is.
				out["aim"] = (out["aim"] as Vector2).rotated(-signf(to.x) * clampf(dist / 2000.0, 0.0, 0.45))
			var rng: float = float(def["range"])
			var react: float = [0.75, 0.45, 0.22][difficulty]
			if see_time > react and dist < rng * 0.95:
				out["shoot"] = true
			if grenade_cd <= 0.0 and bot.grenades > 0 and dist < 480.0 and dist > 160.0 and randf() < 0.03:
				out["actions"].append("grenade")
				grenade_cd = randf_range(6.0, 12.0)
			if dist < 72.0 and melee_cd <= 0.0 and see_time > [0.5, 0.3, 0.15][difficulty]:
				out["actions"].append("melee")
				melee_cd = [1.2, 0.8, 0.6][difficulty]
		else:
			see_time = 0.0
			out["aim"] = to.normalized()
		var ideal := float(def.get("ideal", 600.0))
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

	# Capture the flag: head for the objective unless busy in a close fight.
	var goal = world.bot_goal(bot)
	# Hurt and not in a fight: go get a medkit. Nothing to do: grab armor.
	if goal == null and (target == null or not target_vis):
		var item = null
		if bot.hp < 45.0:
			item = world.nearest_item(pos, 1100.0, W.MEDKIT)
		elif target == null and bot.armor < 50.0:
			item = world.nearest_item(pos, 700.0, W.ARMOR)
		if item != null:
			goal = item["pos"]
	var on_mission := false
	if goal != null and (bot.carry_flag >= 0 or target == null or not target_vis or dist > 450.0):
		on_mission = true
		var tg: Vector2 = goal - pos
		if absf(tg.x) > 25.0:
			mx = signf(tg.x)
		elif tg.y > 60.0:
			# Goal is below us: walk off the ledge.
			if wander_t <= 0.0 or wander_x == 0.0:
				wander_x = [-1.0, 1.0].pick_random()
				wander_t = 1.5
			mx = wander_x
		else:
			mx = 0.0
		fly = tg.y < -50.0
		if target == null:
			out["aim"] = Vector2(signf(mx) if mx != 0.0 else signf(last_aim.x), 0.0).normalized()
			if out["aim"] == Vector2.ZERO:
				out["aim"] = Vector2.RIGHT

	if hover_t > 0.0 and bot.fuel > 25.0 and not on_mission:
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
	# Fuel management: when the tank runs dry, land and refuel almost fully before
	# flying again, so tall walls are climbed in one long burst instead of tiny hops.
	if bot.fuel < 8.0:
		refueling = true
	elif bot.fuel > 85.0:
		refueling = false
	if refueling:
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
