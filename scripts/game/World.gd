extends Node2D
## The match. The host (peer 1) is the authority for combat: shooting, damage, kills,
## pickups, grenades, rockets, respawns and bots. Each phone moves its own soldier and
## sends position/aim to the host 30x per second; the host sends a snapshot of everyone
## 20x per second.

const PlayerScript = preload("res://scripts/game/Player.gd")
const W = preload("res://scripts/game/Weapons.gd")
const Maps = preload("res://scripts/game/Maps.gd")
const BotBrain = preload("res://scripts/game/BotBrain.gd")
const FxScript = preload("res://scripts/game/Fx.gd")
const DrawLayer = preload("res://scripts/game/DrawLayer.gd")
const Scenery = preload("res://scripts/game/Scenery.gd")
const HUDScript = preload("res://scripts/ui/HUD.gd")

const SNAPSHOT_INTERVAL := 1.0 / 20.0
const CLIENT_SEND_INTERVAL := 1.0 / 30.0
const RESPAWN_TIME := 3.0
const SPAWN_INVULN := 1.6
const REGEN_DELAY := 4.0
const REGEN_RATE := 9.0
const PICKUP_RESPAWN := 20.0
const DROP_LIFETIME := 25.0
const PICK_RADIUS := 75.0
const HEADSHOT_MULT := 1.4
const GRENADE_ID := W.KILL_FRAG
const MELEE_ID := W.KILL_KNIFE
const ITEM_RADIUS := 50.0
const ITEM_RESPAWN := 22.0
const BURN_TIME := 2.5
const BURN_DPS := 12.0
const ARMOR_ABSORB := 0.6
const BOOST_TIME := 10.0
# Projectile types (index = network id) and their gravity.
const PTYPES := ["grenade", "rocket", "gl", "sticky", "toxic", "gas", "mine"]
const PGRAV := {"grenade": 1300.0, "gl": 800.0, "sticky": 1300.0, "toxic": 1300.0, "mine": 1300.0}
const NADE_PTYPE := ["grenade", "sticky", "toxic", "mine"]
const MELEE_DAMAGE := 55.0
const MELEE_RANGE := 80.0
const MELEE_COOLDOWN := 0.55
const FLAG_RADIUS := 58.0
const FLAG_RETURN_TIME := 15.0
enum FlagState { HOME, CARRIED, DROPPED }

var map := {}
var players := {}          # id -> Player
var local_player = null
var hud
var cam: Camera2D
var players_root: Node2D
var fx_root: Node2D
var scenery          # Scenery: backgrounds, props and solids drawing
var front_layers := []
var item_layer
var is_server := false
var my_id := 1

var ready_peers := {}      # server: peers that have loaded the world
var bots := {}             # server: id -> BotBrain
var projectiles := {}      # id -> {type, pos, vel, owner, t}
var proj_seq := 0
var pickups := {}          # id -> {id, pos, weapon, active, timer, dropped}
var pickup_seq := 0
var time_left := 300.0
var match_over := false
var last_results := []
var last_team_score := [0, 0]
var game_mode := 0
var team_score := [0, 0]   # TDM: team kills, CTF: captures
var flags := []            # CTF: per team {home, pos, state, carrier, drop_t}

var snap_acc := 0.0
var send_acc := 0.0
var got_full_state := false
var ready_retry := 0.0
var shake := 0.0
var cam_zoom := 0.8

func _now() -> float:
	return Time.get_ticks_msec() / 1000.0

# ================================================================ setup

func _ready() -> void:
	my_id = multiplayer.get_unique_id()
	is_server = multiplayer.is_server()
	game_mode = Net.mode()
	map = Maps.get_map(int(Net.settings.get("map", 0)))
	_reset_flags()
	RenderingServer.set_default_clear_color(map["sky_top"])
	_build_map()
	item_layer = DrawLayer.new()
	item_layer.animate = true
	item_layer.draw_cb = _draw_items
	add_child(item_layer)
	players_root = Node2D.new()
	add_child(players_root)
	fx_root = Node2D.new()
	add_child(fx_root)
	for n in front_layers:
		add_child(n)
	cam = Camera2D.new()
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 9.0
	var sz: Vector2 = map["size"]
	cam.limit_left = -60
	cam.limit_top = -60
	cam.limit_right = int(sz.x + 60)
	cam.limit_bottom = int(sz.y + 60)
	cam.zoom = Vector2.ONE * cam_zoom
	add_child(cam)
	cam.make_current()
	hud = HUDScript.new()
	hud.world = self
	add_child(hud)
	Net.players_changed.connect(_sync_player_nodes)
	_sync_player_nodes()
	time_left = float(Net.settings.get("time_limit", 300))
	if is_server:
		ready_peers[1] = true
		got_full_state = true
		for pk in map["pickups"]:
			_add_pickup(pk[0], pk[1], false, false)
		for id in players:
			if id == 1 or players[id].is_bot:
				_respawn(id)
	else:
		client_ready.rpc_id(1)
		ready_retry = 1.0

func _build_map() -> void:
	for s in map["solids"]:
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var cp := CollisionPolygon2D.new()
		cp.polygon = s["poly"]
		body.add_child(cp)
		add_child(body)
	scenery = Scenery.new(map)
	var built: Dictionary = scenery.build()
	for n in built["back"]:
		add_child(n)
	front_layers = built["front"]

func _sync_player_nodes() -> void:
	for id in Net.players:
		var info: Dictionary = Net.players[id]
		if not players.has(id):
			var p = PlayerScript.new()
			p.name = "P%d" % id
			p.peer_id = id
			p.is_bot = info["bot"]
			if id == my_id:
				p.mode = PlayerScript.Mode.LOCAL
				local_player = p
			elif p.is_bot and is_server:
				p.mode = PlayerScript.Mode.SERVER_SIM
			else:
				p.mode = PlayerScript.Mode.INTERP
			p.position = map["spawns"][0]
			players_root.add_child(p)
			p.set_alive(false)
			players[id] = p
			if is_server and p.is_bot:
				var b = BotBrain.new()
				b.difficulty = Settings.bot_difficulty
				bots[id] = b
		var pl = players[id]
		pl.pname = info["name"]
		pl.color_idx = info["color"]
		pl.hat = int(info.get("hat", 0))
		pl.team = int(info.get("team", 0)) if is_team_mode() else -1
	for id in players.keys():
		if not Net.players.has(id):
			players[id].queue_free()
			players.erase(id)
			bots.erase(id)
			ready_peers.erase(id)

# ================================================================ main loop

func _physics_process(delta: float) -> void:
	if local_player:
		_local_control(delta)
	if is_server:
		_server_tick(delta)
	else:
		if not got_full_state:
			ready_retry -= delta
			if ready_retry <= 0.0:
				ready_retry = 1.0
				client_ready.rpc_id(1)
		if not match_over:
			time_left = maxf(0.0, time_left - delta)
		for id in projectiles:
			var pr: Dictionary = projectiles[id]
			if pr.get("stuck", false):
				continue
			pr["vel"].y += float(PGRAV.get(pr["type"], 0.0)) * delta
			pr["pos"] += pr["vel"] * delta
	_update_flag_carriers()

var _dbg_t := 0.0
func _process(delta: float) -> void:
	_update_camera(delta)
	if OS.get_cmdline_user_args().has("--debug-log"):
		_dbg_t += delta
		if _dbg_t > 2.0:
			_dbg_t = 0.0
			var parts := []
			for p in players.values():
				parts.append("%s[%s hp%d k%d d%d w%s %s]" % [p.pname, "A" if p.alive else "D", int(p.hp), p.kills, p.deaths,
					W.get_def(p.weapon_id())["name"], str(Vector2i(p.global_position))])
			var extra := ""
			if is_team_mode():
				extra = " score=%d:%d" % [team_score[0], team_score[1]]
			if is_ctf():
				extra += " flags=%s/%s" % [flags[0]["state"], flags[1]["state"]]
			print("[%s t=%d proj=%d pk=%d%s] %s" % ["HOST" if is_server else "CLIENT", int(time_left), projectiles.size(), pickups.size(), extra, " ".join(parts)])

var demo_brain = null
func _local_control(delta: float) -> void:
	var inp: Dictionary = hud.get_input(local_player)
	if is_server and OS.get_cmdline_user_args().has("--demo"):
		# Developer demo: the local player is driven by the bot AI (used for README gifs).
		if demo_brain == null:
			demo_brain = BotBrain.new()
			demo_brain.difficulty = 2
		var o: Dictionary = demo_brain.think(local_player, self, delta)
		inp = {"move": o["move"], "aim": o["aim"], "shoot": o["shoot"], "actions": o["actions"]}
	if local_player.alive and not match_over:
		var a: Vector2 = inp["aim"]
		if a.length() > 0.1:
			local_player.aim = a.normalized()
		local_player.simulate(inp["move"], delta)
		local_player.shooting = inp["shoot"]
	else:
		local_player.shooting = false
	for act in inp["actions"]:
		_request_action(act)
	if not is_server and got_full_state:
		send_acc += delta
		if send_acc >= CLIENT_SEND_INTERVAL:
			send_acc = 0.0
			c_state.rpc_id(1, local_player.global_position, local_player.velocity, local_player.aim,
				local_player.flying, local_player.shooting, local_player.spawn_id)

func _update_camera(delta: float) -> void:
	if local_player and local_player.alive:
		cam.global_position = local_player.global_position + Vector2(0, -30)
	var vp := get_viewport_rect().size
	var base := clampf(minf(vp.x / 1300.0, vp.y / 760.0), 0.55, 1.2)
	var z := base
	if local_player and local_player.alive:
		z = base / float(W.get_def(local_player.weapon_id())["zoom"])
	if hud:
		z /= hud.zoom_factor()   # the zoom button shows more of the map
	cam_zoom = lerpf(cam_zoom, z, 1.0 - exp(-5.0 * delta))
	cam.zoom = Vector2.ONE * cam_zoom
	shake = maxf(0.0, shake - delta * 30.0)
	cam.offset = Vector2(randf_range(-shake, shake), randf_range(-shake, shake))
	scenery.update(cam.get_screen_center_position())

func _request_action(act: String) -> void:
	if act == "scoreboard":
		return
	if is_server:
		server_action(my_id, act)
	else:
		c_action.rpc_id(1, act)

# ================================================================ helpers

func _ray(from: Vector2, to: Vector2, mask: int, exclude: Array = []) -> Dictionary:
	var q := PhysicsRayQueryParameters2D.create(from, to, mask, exclude)
	return get_world_2d().direct_space_state.intersect_ray(q)

func line_clear(a: Vector2, b: Vector2) -> bool:
	return _ray(a, b, 1).is_empty()

func wall_ahead(pos: Vector2, dir: float) -> bool:
	return not _ray(pos + Vector2(0, -10), pos + Vector2(dir * 70.0, -10), 1).is_empty() \
		or not _ray(pos + Vector2(0, 18), pos + Vector2(dir * 70.0, 18), 1).is_empty()

## Nearest gun lying on the map (items are not included: they are picked up automatically).
func nearest_pickup(pos: Vector2, max_d: float):
	var best = null
	var bd := max_d
	for id in pickups:
		var pk: Dictionary = pickups[id]
		if not pk["active"] or W.is_item(pk["weapon"]):
			continue
		var d := pos.distance_to(pk["pos"])
		if d < bd:
			bd = d
			best = pk
	return best

## Nearest item of one kind (W.MEDKIT, W.ARMOR...), for bots.
func nearest_item(pos: Vector2, max_d: float, item: int):
	var best = null
	var bd := max_d
	for id in pickups:
		var pk: Dictionary = pickups[id]
		if not pk["active"] or pk["weapon"] != item:
			continue
		var d := pos.distance_to(pk["pos"])
		if d < bd:
			bd = d
			best = pk
	return best

func pname_of(id: int) -> String:
	if players.has(id):
		return players[id].pname
	return "?"

func is_team_mode() -> bool:
	return game_mode != Net.MODE_FFA

func is_ctf() -> bool:
	return game_mode == Net.MODE_CTF

## True if a and b (players) can hurt each other.
func is_enemy(a, b) -> bool:
	if a == b:
		return false
	return not is_team_mode() or a.team != b.team

## RIDs of the shooter and their teammates: bullets pass through these.
func _friendly_rids(shooter_id: int) -> Array:
	var out := []
	var s = players.get(shooter_id)
	if s == null:
		return out
	out.append(s.get_rid())
	if is_team_mode():
		for q in players.values():
			if q != s and q.team == s.team:
				out.append(q.get_rid())
	return out

## CTF goal for a bot (world position to move to), or null to just fight.
func bot_goal(bot):
	if not is_ctf() or bot.team < 0:
		return null
	var mine: Dictionary = flags[bot.team]
	var theirs: Dictionary = flags[1 - bot.team]
	if bot.carry_flag >= 0:
		return mine["home"]
	if mine["state"] == FlagState.DROPPED:
		return mine["pos"]
	# Roles alternate within the team: 1st bot attacks, 2nd defends, 3rd attacks...
	var idx := 0
	for q in players.values():
		if q.is_bot and q.team == bot.team and q.peer_id < bot.peer_id:
			idx += 1
	var attacker: bool = idx % 2 == 0
	if mine["state"] == FlagState.CARRIED and (not attacker or theirs["state"] == FlagState.CARRIED):
		var c = players.get(mine["carrier"])
		if c != null:
			return c.global_position
	if attacker and theirs["state"] != FlagState.CARRIED:
		return theirs["pos"]
	if not attacker and bot.global_position.distance_to(mine["home"]) > 700.0:
		return mine["home"]
	return null

func _bcast(method: String, args: Array, include_self: bool = true) -> void:
	for peer in ready_peers:
		if peer != 1:
			callv("rpc_id", [peer, method] + args)
	if include_self:
		callv(method, args)

# ================================================================ server

func _server_tick(delta: float) -> void:
	var now := _now()
	if not match_over:
		time_left -= delta
		if time_left <= 0.0:
			time_left = 0.0
			_end_match()
	for id in players:
		var p = players[id]
		if p.is_bot:
			_bot_step(id, p, delta)
		if not p.alive:
			if p.respawn_t > 0.0:
				p.respawn_t -= delta
				if p.respawn_t <= 0.0 and not match_over:
					_respawn(id)
			continue
		if p.invuln_t > 0.0:
			p.invuln_t -= delta
			p.invuln = p.invuln_t > 0.0
		if p.burn_t > 0.0:
			p.burn_t -= delta
			p.burning = p.burn_t > 0.0
			_damage(p, BURN_DPS * delta, p.burn_owner, W.FLAME)
			if not p.alive:
				continue
		if p.boost_t > 0.0:
			p.boost_t -= delta
			p.boost = p.boost_t > 0.0
		if now - p.last_hit_t > REGEN_DELAY and p.hp < PlayerScript.MAX_HP:
			p.hp = minf(PlayerScript.MAX_HP, p.hp + REGEN_RATE * delta)
		if p.reloading:
			p.reload_t -= delta
			if p.reload_t <= 0.0:
				_finish_reload(p)
		p.shoot_cd -= delta
		p.melee_cd -= delta
		var def: Dictionary = W.get_def(p.weapon_id())
		var trigger: bool = p.shooting or p.burst_left > 0
		var spun: bool = not def.has("spin") or p.spin >= 0.3
		if trigger and spun and not match_over and not p.reloading and p.shoot_cd <= 0.0:
			_try_fire(p)
	_step_projectiles(delta)
	_step_pickups(delta)
	if is_ctf() and not match_over:
		_step_flags(delta)
	snap_acc += delta
	if snap_acc >= SNAPSHOT_INTERVAL:
		snap_acc = 0.0
		_send_snapshot()

func _bot_step(id: int, p, delta: float) -> void:
	var brain = bots.get(id)
	if brain == null or match_over:
		if p.alive:
			p.shooting = false
			p.simulate(Vector2.ZERO, delta)
		return
	var out: Dictionary = brain.think(p, self, delta)
	if not p.alive:
		return
	var a: Vector2 = out["aim"]
	if a.length() > 0.1:
		p.aim = p.aim.slerp(a.normalized(), 0.35)
	p.shooting = out["shoot"]
	p.simulate(out["move"], delta)
	for act in out["actions"]:
		server_action(id, act)

## Where the shooter's body is for a shot. A remote human is only interpolated here, so the
## position they last reported is closer to what they see on their own screen.
func _shot_origin(p) -> Vector2:
	if p.mode == PlayerScript.Mode.INTERP and p.target_time > 0.0 \
			and p.target_pos.distance_to(p.global_position) < 260.0:
		return p.target_pos
	return p.global_position

## The gun's muzzle for a body at pos: shoulder + aim * barrel length, pulled back from walls.
func _muzzle_of(p, pos: Vector2, wid: int) -> Vector2:
	var dir: Vector2 = p.aim.normalized()
	var shoulder: Vector2 = pos + W.SHOULDER
	var muzzle: Vector2 = shoulder + dir * float(W.get_def(wid)["len"])
	var wall := _ray(shoulder, muzzle, 1)
	if not wall.is_empty():
		muzzle = wall["position"] - dir * 3.0
	return muzzle

func _try_fire(p) -> void:
	var wid: int = p.weapon_id()
	var def: Dictionary = W.get_def(wid)
	var s: int = p.cur_slot
	if p.ammo[s] <= 0:
		p.burst_left = 0
		_start_reload(p)
		return
	p.ammo[s] -= 1
	var rate := float(def["rate"])
	if def.has("spin"):
		rate *= maxf(0.3, p.spin)
	p.shoot_cd = 1.0 / rate
	var burst := int(def.get("burst", 0))
	if burst > 0:
		if p.burst_left <= 0:
			p.burst_left = burst
		p.burst_left -= 1
		if p.burst_left > 0:
			p.shoot_cd = 0.075
	var dir: Vector2 = p.aim.normalized()
	var muzzle := _muzzle_of(p, _shot_origin(p), wid)
	var ends := PackedVector2Array()
	var kinds := PackedByteArray()
	# No random spread: a bullet flies exactly along the barrel / laser line. Guns that fire
	# several pellets (shotgun, flamethrower) fan them evenly around that line.
	var spread := float(def["spread"])
	match str(def["proj"]):
		"rocket":
			_spawn_proj("rocket", muzzle, dir * W.ROCKET_SPEED, p.peer_id)
		"gl":
			_spawn_proj("gl", muzzle, dir * W.GL_SPEED + p.velocity * 0.3, p.peer_id)
		_:
			var friendly := _friendly_rids(p.peer_id)
			var pierce := int(def.get("pierce", 0))
			var burn: bool = def.get("burn", false)
			var n := int(def["pellets"])
			for i in n:
				var d := dir if n == 1 else dir.rotated(lerpf(-spread, spread, i / float(n - 1)))
				var to: Vector2 = muzzle + d * float(def["range"])
				var from := muzzle
				var excl: Array = friendly.duplicate()
				var end := to
				var kind := 0
				# A bullet can pass through `pierce` players; walls always stop it.
				for hit_n in pierce + 1:
					var r := _ray(from, to, 3, excl)
					if r.is_empty():
						end = to
						kind = 0
						break
					end = r["position"]
					var col = r["collider"]
					if col is CharacterBody2D and col.alive:
						kind = 2
						var dmg := float(def["dmg"])
						if end.y < col.global_position.y - 15.0:
							dmg *= HEADSHOT_MULT
						_damage(col, dmg, p.peer_id, wid)
						if burn:
							_ignite(col, p.peer_id)
						excl.append(col.get_rid())
						from = end
						if hit_n < pierce:
							ends.append(end)
							kinds.append(2)
					else:
						kind = 1
						break
				ends.append(end)
				kinds.append(kind)
	_bcast("s_shot", [p.peer_id, muzzle, ends, kinds, wid])
	if p.ammo[s] <= 0:
		_start_reload(p)

func _damage(victim, amount: float, attacker_id: int, wid: int) -> void:
	if not victim.alive or victim.invuln or match_over:
		return
	var attacker = players.get(attacker_id)
	if attacker != null and attacker != victim and not is_enemy(attacker, victim):
		return  # no friendly fire
	if victim.armor > 0.0:
		var absorbed := minf(victim.armor, amount * ARMOR_ABSORB)
		victim.armor -= absorbed
		amount -= absorbed
	victim.hp -= amount
	victim.last_hit_t = _now()
	victim.last_attacker = attacker_id
	if victim.hp <= 0.0:
		_kill(victim, attacker_id, wid)

## Flamethrower: sets an enemy on fire for a few seconds.
func _ignite(victim, attacker_id: int) -> void:
	var attacker = players.get(attacker_id)
	if not victim.alive or victim.invuln or (attacker != null and not is_enemy(attacker, victim)):
		return
	victim.burn_t = BURN_TIME
	victim.burn_owner = attacker_id
	victim.burning = true

func _kill(victim, attacker_id: int, wid: int) -> void:
	var carried: int = victim.carry_flag
	var death_pos: Vector2 = victim.global_position
	victim.set_alive(false)
	victim.hp = 0.0
	victim.burn_t = 0.0
	victim.burning = false
	victim.boost_t = 0.0
	victim.boost = false
	victim.burst_left = 0
	victim.deaths += 1
	victim.respawn_t = RESPAWN_TIME
	victim.shooting = false
	var real_kill: bool = attacker_id != victim.peer_id and players.has(attacker_id)
	if real_kill:
		players[attacker_id].kills += 1
		if game_mode == Net.MODE_TDM:
			team_score[players[attacker_id].team] += 1
	if victim.slots[1] != -1:
		_add_pickup(death_pos, victim.slots[1], true, true)
	if carried >= 0:
		_drop_flag(carried, death_pos)
	_bcast("s_kill", [attacker_id, victim.peer_id, wid, death_pos])
	var limit := int(Net.settings.get("kill_limit", 20))
	if real_kill:
		if game_mode == Net.MODE_FFA and players[attacker_id].kills >= limit:
			_end_match()
		elif game_mode == Net.MODE_TDM and team_score[players[attacker_id].team] >= limit:
			_end_match()

func _pick_spawn(p) -> Vector2:
	var all: Array = map["spawns"]
	var pool := all
	if is_team_mode() and p.team >= 0:
		var mid: float = map["size"].x * 0.5
		pool = []
		for sp in all:
			if (sp.x < mid - 1.0 and p.team == 0) or (sp.x > mid + 1.0 and p.team == 1):
				pool.append(sp)
		if is_ctf():
			# Spawn near our own base.
			var home: Vector2 = map["flags"][p.team]
			pool.sort_custom(func(a, b): return a.distance_to(home) < b.distance_to(home))
			pool = pool.slice(0, 4)
		if pool.is_empty():
			pool = all
	var options := []
	for sp in pool:
		var md := 99999.0
		for q in players.values():
			if q == p or not q.alive:
				continue
			var qd: float = sp.distance_to(q.global_position)
			if is_enemy(p, q) or qd < 90.0:  # avoid enemies, and don't stack on a teammate
				md = minf(md, qd)
		options.append([md, sp])
	options.sort_custom(func(a, b): return a[0] > b[0])
	return options[randi() % mini(3, options.size())][1]

func _respawn(id: int) -> void:
	var p = players.get(id)
	if p == null:
		return
	var pos := _pick_spawn(p)
	p.global_position = pos
	p.velocity = Vector2.ZERO
	p.hp = PlayerScript.MAX_HP
	p.slots = [W.PISTOL, -1]
	p.cur_slot = 0
	p.ammo = [W.DEFS[W.PISTOL]["mag"], 0]
	p.reserve = [-1, 0]
	p.reloading = false
	p.grenades = 3
	p.gren_type = W.G_FRAG
	p.armor = 0.0
	p.boost = false
	p.boost_t = 0.0
	p.burning = false
	p.burn_t = 0.0
	p.burst_left = 0
	p.spin = 0.0
	p.fuel = PlayerScript.FUEL_MAX
	p.invuln_t = SPAWN_INVULN
	p.invuln = true
	p.shooting = false
	p.melee_cd = 0.0
	p.spawn_id += 1
	_bcast("s_respawn", [id, pos, p.spawn_id])

func _start_reload(p) -> void:
	var s: int = p.cur_slot
	var def: Dictionary = W.get_def(p.slots[s])
	if p.reloading or p.ammo[s] >= int(def["mag"]):
		return
	if p.reserve[s] == 0:
		if s == 1:  # out of ammo: drop back to pistol
			p.slots[1] = -1
			p.cur_slot = 0
		return
	p.reloading = true
	p.reload_t = float(def["reload"])
	if p.peer_id == my_id or not p.is_bot:
		_bcast("s_sfx", ["reload", p.global_position], true)

func _finish_reload(p) -> void:
	p.reloading = false
	var s: int = p.cur_slot
	var def: Dictionary = W.get_def(p.slots[s])
	var need: int = int(def["mag"]) - p.ammo[s]
	if p.reserve[s] < 0:
		p.ammo[s] = int(def["mag"])
	else:
		var take: int = mini(need, p.reserve[s])
		p.ammo[s] += take
		p.reserve[s] -= take

func server_action(id: int, act: String) -> void:
	var p = players.get(id)
	if p == null or not p.alive or match_over:
		return
	match act:
		"swap":
			if p.slots[1] != -1:
				p.cur_slot = 1 - p.cur_slot
				p.reloading = false
				p.burst_left = 0
				p.shoot_cd = maxf(p.shoot_cd, 0.2)
		"reload":
			p.burst_left = 0
			_start_reload(p)
		"grenade":
			if p.grenades > 0:
				p.grenades -= 1
				var start: Vector2 = p.global_position + Vector2(0, -10) + p.aim * 18.0
				if not line_clear(p.global_position + Vector2(0, -10), start):
					start = p.global_position + Vector2(0, -10)
				var gt: int = clampi(p.gren_type, 0, NADE_PTYPE.size() - 1)
				var speed := 650.0 if gt == W.G_MINE else 880.0
				_spawn_proj(NADE_PTYPE[gt], start, p.aim * speed + p.velocity * 0.4, id)
				_bcast("s_sfx", ["throw", start], true)
		"pickup":
			var pk = nearest_pickup(p.global_position, PICK_RADIUS)
			if pk != null:
				_do_pickup(p, pk)
		"melee":
			_do_melee(p)

## Knife: hits every enemy within reach in front of the attacker.
func _do_melee(p) -> void:
	if p.melee_cd > 0.0:
		return
	p.melee_cd = MELEE_COOLDOWN
	var facing := 1.0 if p.aim.x >= 0.0 else -1.0
	var origin: Vector2 = p.global_position + Vector2(0, -6)
	var hits := PackedVector2Array()
	for q in players.values():
		if not q.alive or not is_enemy(p, q):
			continue
		var d: Vector2 = (q.global_position + Vector2(0, -6)) - origin
		if d.length() > MELEE_RANGE or d.x * facing < -18.0:
			continue
		if not line_clear(origin, origin + d):
			continue
		hits.append(q.global_position + Vector2(0, -6))
		_damage(q, MELEE_DAMAGE, p.peer_id, MELEE_ID)
	_bcast("s_melee", [p.peer_id, hits])

func _do_pickup(p, pk: Dictionary) -> void:
	var wid: int = pk["weapon"]
	var def: Dictionary = W.get_def(wid)
	if p.slots[1] != -1 and p.slots[1] != wid:
		_add_pickup(p.global_position, p.slots[1], true, false)
	p.slots[1] = wid
	p.ammo[1] = int(def["mag"])
	p.reserve[1] = int(def["reserve"]) * int(def["mag"])
	p.cur_slot = 1
	p.reloading = false
	if pk["dropped"]:
		pickups.erase(pk["id"])
	else:
		pk["active"] = false
		pk["timer"] = PICKUP_RESPAWN
	_broadcast_pickups()
	_bcast("s_sfx", ["pickup", p.global_position], true)

func _add_pickup(pos: Vector2, wid: int, dropped: bool, drop_to_ground: bool, notify: bool = true) -> void:
	if drop_to_ground:
		var r := _ray(pos + Vector2(0, -10), pos + Vector2(0, 900), 1)
		if not r.is_empty():
			pos = r["position"] + Vector2(0, -22)
	elif dropped:
		pos += Vector2(randf_range(-20, 20), 0)
		var r2 := _ray(pos + Vector2(0, -10), pos + Vector2(0, 900), 1)
		if not r2.is_empty():
			pos = r2["position"] + Vector2(0, -22)
	pickup_seq += 1
	pickups[pickup_seq] = {"id": pickup_seq, "pos": pos, "weapon": wid, "active": true,
		"timer": DROP_LIFETIME if dropped else 0.0, "dropped": dropped}
	if notify:
		_broadcast_pickups()

func _step_pickups(delta: float) -> void:
	var changed := false
	for id in pickups.keys():
		var pk: Dictionary = pickups[id]
		if pk["dropped"]:
			pk["timer"] -= delta
			if pk["timer"] <= 0.0:
				pickups.erase(id)
				changed = true
		elif not pk["active"]:
			pk["timer"] -= delta
			if pk["timer"] <= 0.0:
				pk["active"] = true
				changed = true
		elif W.is_item(pk["weapon"]) and not match_over:
			# Items are used as soon as someone walks over them (if they need it).
			for p in players.values():
				if p.alive and p.global_position.distance_to(pk["pos"]) < ITEM_RADIUS and _use_item(p, pk["weapon"]):
					pk["active"] = false
					pk["timer"] = ITEM_RESPAWN
					changed = true
					_bcast("s_item", [p.peer_id, pk["weapon"], pk["pos"]])
					break
	if changed:
		_broadcast_pickups()

## Applies an item to a player. Returns false if they don't need it (it stays on the map).
func _use_item(p, item: int) -> bool:
	match item:
		W.MEDKIT:
			if p.hp >= PlayerScript.MAX_HP and p.burn_t <= 0.0:
				return false
			p.hp = minf(PlayerScript.MAX_HP, p.hp + 60.0)
			p.burn_t = 0.0
			p.burning = false
		W.ARMOR:
			if p.armor >= 100.0:
				return false
			p.armor = minf(100.0, p.armor + 50.0)
		W.FUEL:
			p.boost_t = BOOST_TIME
			p.boost = true
			p.fuel = PlayerScript.FUEL_MAX
		_:
			var gt := W.nade_type_of(item)
			if p.gren_type == gt and p.grenades >= 3:
				return false
			p.gren_type = gt
			p.grenades = 3
	return true

func _pickups_data() -> Array:
	var data := []
	for id in pickups:
		var pk: Dictionary = pickups[id]
		data.append([id, pk["pos"], pk["weapon"], pk["active"], pk["dropped"]])
	return data

func _broadcast_pickups() -> void:
	_bcast("s_pickups", [_pickups_data()], false)

func _spawn_proj(type: String, pos: Vector2, vel: Vector2, owner: int) -> void:
	var fuse := 4.0
	match type:
		"grenade":
			fuse = W.GREN[W.G_FRAG]["fuse"]
		"sticky":
			fuse = W.GREN[W.G_STICKY]["fuse"]
		"toxic":
			fuse = W.GREN[W.G_TOXIC]["fuse"]
		"mine":
			fuse = W.GREN[W.G_MINE]["fuse"]
		"gas":
			fuse = W.GAS_TIME
		"gl":
			fuse = W.GL_FUSE
	proj_seq += 1
	projectiles[proj_seq] = {"type": type, "pos": pos, "vel": vel, "owner": owner, "t": fuse, "age": 0.0,
		"stuck": type == "gas", "stick_to": -1, "stick_off": Vector2.ZERO, "bounces": 0, "boom": false}

func _step_projectiles(delta: float) -> void:
	for id in projectiles.keys():
		var pr: Dictionary = projectiles[id]
		var type: String = pr["type"]
		pr["t"] -= delta
		pr["age"] += delta
		if type == "gas":
			_step_gas(pr, delta)
			if pr["t"] <= 0.0:
				projectiles.erase(id)
			continue
		if pr["stuck"]:
			if pr["stick_to"] != -1:
				var host = players.get(pr["stick_to"])
				if host != null and host.alive:
					pr["pos"] = host.global_position + pr["stick_off"]
				else:
					pr["stick_to"] = -1
			if type == "mine" and pr["age"] > W.MINE_ARM and _mine_triggered(pr):
				pr["boom"] = true
				pr["t"] = 0.0
		else:
			pr["vel"].y += float(PGRAV.get(type, 0.0)) * delta
			var motion: Vector2 = pr["vel"] * delta
			var exclude := []
			if players.has(pr["owner"]):
				exclude = _friendly_rids(pr["owner"])
				if pr["age"] >= 0.2:
					exclude.erase(players[pr["owner"]].get_rid())
			var hits_players: bool = type == "rocket" or type == "gl" or type == "sticky"
			var r := _ray(pr["pos"], pr["pos"] + motion, 3 if hits_players else 1, exclude)
			if r.is_empty():
				pr["pos"] += motion
			else:
				var col = r["collider"]
				var on_player: bool = col is CharacterBody2D
				var n: Vector2 = r["normal"]
				match type:
					"rocket":
						pr["pos"] = r["position"]
						_proj_explode(id)
						continue
					"gl":
						if on_player or pr["bounces"] >= 1:
							pr["pos"] = r["position"]
							_proj_explode(id)
							continue
						pr["bounces"] += 1
						pr["vel"] = (pr["vel"] as Vector2).bounce(n) * 0.5
						pr["pos"] = r["position"] + n * 3.0
						_bcast("s_sfx", ["bounce", pr["pos"]], true)
					"sticky", "mine":
						pr["stuck"] = true
						pr["vel"] = Vector2.ZERO
						pr["pos"] = r["position"] + (Vector2.ZERO if on_player else n * 3.0)
						if on_player:
							pr["stick_to"] = col.peer_id
							pr["stick_off"] = r["position"] - col.global_position
						_bcast("s_sfx", ["stick", pr["pos"]], true)
					_:
						var v: Vector2 = pr["vel"]
						pr["vel"] = v.bounce(n) * 0.45
						pr["pos"] = r["position"] + n * 3.0
						if v.length() > 250.0:
							_bcast("s_sfx", ["bounce", pr["pos"]], true)
		if pr["t"] <= 0.0:
			if type == "mine" and not pr["boom"]:
				projectiles.erase(id)  # an old mine that nobody stepped on just fizzles out
			else:
				_proj_explode(id)

## Removes a projectile and sets it off.
func _proj_explode(id: int) -> void:
	var pr: Dictionary = projectiles[id]
	projectiles.erase(id)
	var pos: Vector2 = pr["pos"]
	var owner: int = pr["owner"]
	match pr["type"]:
		"rocket":
			_explode(pos, W.ROCKET_RADIUS, W.ROCKET_DAMAGE, owner, W.ROCKET)
		"gl":
			_explode(pos, W.GL_RADIUS, W.GL_DAMAGE, owner, W.GL)
		"toxic":
			# Bursts into a gas cloud instead of a blast.
			_spawn_proj("gas", pos, Vector2.ZERO, owner)
			_bcast("s_sfx", ["gas", pos], true)
		_:
			var gt: int = maxi(0, NADE_PTYPE.find(pr["type"]))
			var g: Dictionary = W.GREN[gt]
			_explode(pos, g["radius"], g["dmg"], owner, g["kill"])

## Toxic gas hurts enemies standing in the cloud (not through walls, not the thrower).
func _step_gas(pr: Dictionary, delta: float) -> void:
	var g: Dictionary = W.GREN[W.G_TOXIC]
	var center: Vector2 = pr["pos"] + Vector2(0, -20)
	for p in players.values():
		if not p.alive or p.peer_id == pr["owner"]:
			continue
		var c: Vector2 = p.global_position + Vector2(0, -6)
		if c.distance_to(center) > float(g["radius"]) or not line_clear(center, c):
			continue
		_damage(p, float(g["dmg"]) * delta, pr["owner"], W.KILL_TOXIC)

## A mine goes off when an enemy of its owner comes close.
func _mine_triggered(pr: Dictionary) -> bool:
	var owner = players.get(pr["owner"])
	for p in players.values():
		if not p.alive or p.peer_id == pr["owner"]:
			continue
		if owner != null and not is_enemy(owner, p):
			continue
		if p.global_position.distance_to(pr["pos"]) < W.MINE_TRIGGER:
			return true
	return false

func _explode(pos: Vector2, radius: float, dmg: float, owner: int, wid: int) -> void:
	_bcast("s_explode", [pos, radius])
	for p in players.values():
		if not p.alive:
			continue
		var c: Vector2 = p.global_position + Vector2(0, -4)
		var d := pos.distance_to(c)
		if d >= radius:
			continue
		var f := 1.0 - d / radius
		var amount := dmg * (0.25 + 0.75 * f)
		if not line_clear(pos + (c - pos).normalized() * 4.0, c):
			amount *= 0.35
		if p.peer_id == owner:
			amount *= 0.5
		_damage(p, amount, owner, wid)

# ================================================================ capture the flag

func _reset_flags() -> void:
	flags.clear()
	team_score = [0, 0]
	if not is_ctf():
		return
	for t in 2:
		var home: Vector2 = map["flags"][t]
		flags.append({"home": home, "pos": home, "state": FlagState.HOME, "carrier": -1, "drop_t": 0.0})

## Keeps Player.carry_flag and the carried flag position in step with the flag data.
func _update_flag_carriers() -> void:
	if not is_ctf():
		return
	for p in players.values():
		p.carry_flag = -1
	for t in 2:
		var f: Dictionary = flags[t]
		if f["state"] == FlagState.CARRIED:
			var c = players.get(f["carrier"])
			if c != null and c.alive:
				c.carry_flag = t
				f["pos"] = c.global_position

func _step_flags(delta: float) -> void:
	for t in 2:
		var f: Dictionary = flags[t]
		if f["state"] == FlagState.CARRIED:
			var c = players.get(f["carrier"])
			if c == null or not c.alive:
				_drop_flag(t, f["pos"])  # carrier left the game
		elif f["state"] == FlagState.DROPPED:
			f["drop_t"] -= delta
			if f["drop_t"] <= 0.0:
				_return_flag(t, -1)
	_update_flag_carriers()
	for p in players.values():
		if not p.alive or p.team < 0:
			continue
		var body: Vector2 = p.global_position
		for t in 2:
			var f: Dictionary = flags[t]
			if f["state"] == FlagState.CARRIED:
				continue
			if body.distance_to(f["pos"] + Vector2(0, -30)) > FLAG_RADIUS:
				continue
			if p.team == t:
				if f["state"] == FlagState.DROPPED:
					_return_flag(t, p.peer_id)
				elif p.carry_flag >= 0:
					_capture(p, p.carry_flag)
			elif p.carry_flag < 0:
				f["state"] = FlagState.CARRIED
				f["carrier"] = p.peer_id
				p.carry_flag = t
				_bcast("s_flag_event", ["take", t, p.peer_id])
		if match_over:
			return

func _drop_flag(t: int, pos: Vector2) -> void:
	var f: Dictionary = flags[t]
	var r := _ray(pos + Vector2(0, -10), pos + Vector2(0, 1200), 1)
	f["pos"] = r["position"] if not r.is_empty() else f["home"]
	f["state"] = FlagState.DROPPED
	f["carrier"] = -1
	f["drop_t"] = FLAG_RETURN_TIME
	_bcast("s_flag_event", ["drop", t, -1])

func _return_flag(t: int, by: int) -> void:
	var f: Dictionary = flags[t]
	f["pos"] = f["home"]
	f["state"] = FlagState.HOME
	f["carrier"] = -1
	_bcast("s_flag_event", ["return", t, by])

func _capture(p, enemy_flag: int) -> void:
	p.caps += 1
	team_score[p.team] += 1
	p.carry_flag = -1
	var f: Dictionary = flags[enemy_flag]
	f["pos"] = f["home"]
	f["state"] = FlagState.HOME
	f["carrier"] = -1
	_bcast("s_flag_event", ["capture", enemy_flag, p.peer_id])
	if team_score[p.team] >= int(Net.settings.get("kill_limit", 5)):
		_end_match()

func _flags_data() -> Array:
	var out := []
	for f in flags:
		out.append([f["state"], f["pos"], f["carrier"]])
	return out

func _apply_flags_data(data: Array) -> void:
	for t in mini(data.size(), flags.size()):
		flags[t]["state"] = data[t][0]
		flags[t]["pos"] = data[t][1]
		flags[t]["carrier"] = data[t][2]

# ================================================================ network sync

func _send_snapshot() -> void:
	if ready_peers.size() <= 1:
		return
	var rows := []
	for id in players:
		var p = players[id]
		var flags := 0
		if p.alive: flags |= 1
		if p.flying: flags |= 2
		if p.reloading: flags |= 4
		if p.invuln: flags |= 8
		if p.boost: flags |= 16
		if p.burning: flags |= 32
		if p.shooting: flags |= 64
		# The small numbers go in one packed array so the snapshot fits in a single network packet.
		var v := PackedInt32Array([flags, int(ceil(p.hp)), p.slots[0], p.slots[1], p.cur_slot,
			p.ammo[p.cur_slot], p.reserve[p.cur_slot], p.grenades, p.kills, p.deaths, p.caps,
			int(ceil(p.fuel)), int(ceil(p.armor)), p.gren_type])
		rows.append([id, p.global_position, p.velocity, p.aim, v])
	var pr := []
	for id in projectiles:
		var x: Dictionary = projectiles[id]
		pr.append([id, PTYPES.find(x["type"]), x["pos"], x["vel"], x["stuck"]])
	var game := [team_score[0], team_score[1], _flags_data()]
	for peer in ready_peers:
		if peer != 1:
			s_snapshot.rpc_id(peer, rows, pr, time_left, game)

func _end_match() -> void:
	if match_over:
		return
	var rows := []
	for id in players:
		var p = players[id]
		rows.append([p.pname, p.kills, p.deaths, p.color_idx, id, p.team, p.caps])
	if is_ctf():
		rows.sort_custom(func(a, b): return a[6] > b[6] or (a[6] == b[6] and (a[1] > b[1] or (a[1] == b[1] and a[2] < b[2]))))
	else:
		rows.sort_custom(func(a, b): return a[1] > b[1] or (a[1] == b[1] and a[2] < b[2]))
	_bcast("s_match_end", [rows, team_score.duplicate()])

func restart_match() -> void:
	if not is_server:
		return
	for p in players.values():
		p.kills = 0
		p.deaths = 0
		p.caps = 0
		p.set_alive(false)
		p.respawn_t = 0.0
	projectiles.clear()
	pickups.clear()
	_reset_flags()
	for pk in map["pickups"]:
		_add_pickup(pk[0], pk[1], false, false, false)
	time_left = float(Net.settings.get("time_limit", 300))
	_bcast("s_restart", [time_left])
	_broadcast_pickups()
	for id in players:
		if ready_peers.has(id) or players[id].is_bot:
			_respawn(id)

# ================================================================ RPC: client -> server

@rpc("any_peer", "call_remote", "unreliable_ordered")
func c_state(pos: Vector2, vel: Vector2, aim: Vector2, flying: bool, shooting: bool, spawn_id: int) -> void:
	if not is_server:
		return
	var p = players.get(multiplayer.get_remote_sender_id())
	if p == null or not p.alive or spawn_id != p.spawn_id:
		return
	var sz: Vector2 = map["size"]
	p.target_pos = Vector2(clampf(pos.x, 0, sz.x), clampf(pos.y, -50, sz.y + 100))
	p.target_vel = vel
	p.target_time = _now()
	if aim.length() > 0.1:
		p.aim = aim.normalized()
	p.flying = flying
	p.shooting = shooting

@rpc("any_peer", "call_remote", "reliable")
func c_action(act: String) -> void:
	if is_server:
		server_action(multiplayer.get_remote_sender_id(), act)

@rpc("any_peer", "call_remote", "reliable")
func client_ready() -> void:
	if not is_server:
		return
	var id := multiplayer.get_remote_sender_id()
	if not players.has(id):
		_sync_player_nodes()
	ready_peers[id] = true
	var rows := []
	for pid in players:
		var p = players[pid]
		rows.append([pid, p.global_position, p.alive, p.kills, p.deaths, int(p.hp), p.spawn_id, p.caps])
	var game := [team_score[0], team_score[1], _flags_data()]
	s_full_state.rpc_id(id, rows, _pickups_data(), time_left, match_over, last_results, game, last_team_score)
	var me = players.get(id)
	if me != null and not me.alive and me.respawn_t <= 0.0 and not match_over:
		_respawn(id)

# ================================================================ RPC: server -> clients

@rpc("authority", "call_remote", "reliable")
func s_full_state(rows: Array, pk: Array, tl: float, over: bool, results: Array, game: Array, end_score: Array) -> void:
	got_full_state = true
	_sync_player_nodes()
	for r in rows:
		var p = players.get(r[0])
		if p == null:
			continue
		p.kills = r[3]
		p.deaths = r[4]
		p.hp = r[5]
		p.global_position = r[1]
		p.target_pos = r[1]
		p.spawn_id = r[6]
		p.caps = r[7]
		p.set_alive(r[2])
	s_pickups(pk)
	_apply_game_data(game)
	time_left = tl
	match_over = over
	if over:
		hud.show_match_end(results, end_score)

func _apply_game_data(game: Array) -> void:
	team_score = [game[0], game[1]]
	_apply_flags_data(game[2])
	_update_flag_carriers()

@rpc("authority", "call_remote", "unreliable_ordered")
func s_snapshot(rows: Array, pr: Array, tl: float, game: Array) -> void:
	time_left = tl
	_apply_game_data(game)
	var now := _now()
	for r in rows:
		var p = players.get(r[0])
		if p == null:
			continue
		var v: PackedInt32Array = r[4]   # see _send_snapshot for the order
		var flags: int = v[0]
		if p != local_player:
			var alive := (flags & 1) != 0
			p.target_pos = r[1]
			p.target_vel = r[2]
			p.target_time = now
			p.aim = r[3]
			p.flying = (flags & 2) != 0
			if alive and not p.alive:
				p.global_position = r[1]
			p.set_alive(alive)
			p.fuel = v[11]
		p.reloading = (flags & 4) != 0
		p.invuln = (flags & 8) != 0
		p.boost = (flags & 16) != 0
		p.burning = (flags & 32) != 0
		if p != local_player:
			p.shooting = (flags & 64) != 0
		p.hp = v[1]
		p.slots = [v[2], v[3]]
		p.cur_slot = v[4]
		p.ammo[p.cur_slot] = v[5]
		p.reserve[p.cur_slot] = v[6]
		p.grenades = v[7]
		p.kills = v[8]
		p.deaths = v[9]
		p.caps = v[10]
		p.armor = v[12]
		p.gren_type = v[13]
	var seen := {}
	for x in pr:
		seen[x[0]] = true
		projectiles[x[0]] = {"type": PTYPES[clampi(x[1], 0, PTYPES.size() - 1)], "pos": x[2], "vel": x[3], "stuck": x[4]}
	for id in projectiles.keys():
		if not seen.has(id):
			projectiles.erase(id)

@rpc("authority", "call_remote", "reliable")
func s_pickups(data: Array) -> void:
	if is_server:
		return
	pickups.clear()
	for d in data:
		pickups[d[0]] = {"id": d[0], "pos": d[1], "weapon": d[2], "active": d[3], "dropped": d[4], "timer": 0.0}

@rpc("authority", "call_remote", "unreliable")
func s_shot(shooter: int, muzzle: Vector2, ends: PackedVector2Array, kinds: PackedByteArray, wid: int) -> void:
	var def: Dictionary = W.get_def(wid)
	if shooter == my_id and not is_server and local_player and local_player.alive:
		# Our own shot: start the tracer at the gun we see, not where the host had us.
		muzzle = _muzzle_of(local_player, local_player.global_position, wid)
	var listener := _listener()
	Sfx.play_at(def["snd"], muzzle, listener)
	var tcol: Color = def.get("tracer", Color(1, 0.95, 0.6))
	var tw := float(def.get("tw", 2.5))
	if wid == W.FLAME:
		for i in ends.size():
			_fx_flame(muzzle, ends[i])
	elif def["proj"] != "":
		_fx_flash(muzzle, 20.0)
	else:
		_fx_flash(muzzle, 14.0 if def["pellets"] == 1 else 20.0)
		for i in ends.size():
			_fx_tracer(muzzle, ends[i], tcol, tw)
	for i in ends.size():
		if kinds[i] == 2:
			if wid == W.FLAME:
				_fx_particles(ends[i], Color(1, 0.55, 0.1), 3, 160.0, 3.5, Vector2.ZERO, Vector2(0, -300))
			else:
				_fx_particles(ends[i], Color(0.8, 0.05, 0.05), 8, 260.0, 4.0, (muzzle - ends[i]).normalized() * -1.0)
		elif kinds[i] == 1 and wid != W.FLAME:
			_fx_particles(ends[i], Color(1, 0.85, 0.4), 5, 220.0, 2.5, (muzzle - ends[i]).normalized())
	var p = players.get(shooter)
	if p:
		p.on_fired(float(def["kick"]))
		if p == local_player:
			shake = maxf(shake, float(def["kick"]) / 25.0)
	if local_player:
		for i in ends.size():
			if kinds[i] == 2 and local_player.alive and ends[i].distance_to(local_player.global_position) < 40.0:
				local_player.on_hit()
				Sfx.play("hit", -6.0)
			elif kinds[i] == 2 and shooter == my_id:
				Sfx.play("hit", -10.0, 1.4)

@rpc("authority", "call_remote", "reliable")
func s_kill(attacker: int, victim: int, wid: int, pos: Vector2) -> void:
	var v = players.get(victim)
	if v:
		v.set_alive(false)
		v.hp = 0
		_fx_particles(pos + Vector2(0, -10), v.color(), 14, 380.0, 6.0, Vector2.ZERO, Vector2(0, 900))
		_fx_particles(pos + Vector2(0, -10), Color(0.75, 0.05, 0.05), 16, 320.0, 4.0, Vector2.ZERO, Vector2(0, 900))
	Sfx.play_at("death", pos, _listener())
	var wname := W.kill_name(wid)
	if OS.get_cmdline_user_args().has("--debug-log"):
		print("[kill] %s -> %s (%s)" % [pname_of(attacker), pname_of(victim), wname])
	hud.add_kill_feed(pname_of(attacker), pname_of(victim), wname, attacker == victim,
		attacker == my_id or victim == my_id, wid, attacker, victim)
	if victim == my_id:
		hud.show_death(pname_of(attacker) if attacker != victim else "")
	elif attacker == my_id:
		hud.notify("+1  You eliminated %s!" % pname_of(victim))

@rpc("authority", "call_remote", "reliable")
func s_respawn(id: int, pos: Vector2, spawn_id: int) -> void:
	var p = players.get(id)
	if p == null:
		return
	p.global_position = pos
	p.target_pos = pos
	p.target_vel = Vector2.ZERO
	p.spawn_id = spawn_id
	p.set_alive(true)
	if p == local_player:
		p.velocity = Vector2.ZERO
		p.fuel = PlayerScript.FUEL_MAX
		p.hp = PlayerScript.MAX_HP
		p.grenades = 3
		p.gren_type = W.G_FRAG
		p.armor = 0.0
		p.boost = false
		p.burning = false
		p.slots = [W.PISTOL, -1]
		p.cur_slot = 0
		hud.hide_death()

@rpc("authority", "call_remote", "reliable")
func s_explode(pos: Vector2, radius: float) -> void:
	var f = FxScript.new()
	f.kind = "explosion"
	f.radius = radius
	f.max_life = 0.55
	f.position = pos
	f.setup_particles(14, 500.0, 9.0, Vector2(0, 700))
	fx_root.add_child(f)
	Sfx.play_at("explosion", pos, _listener())
	var push_targets := []
	if local_player and local_player.alive:
		push_targets.append(local_player)
	if is_server:
		for b in bots:
			if players.has(b) and players[b].alive:
				push_targets.append(players[b])
	for p in push_targets:
		var d: Vector2 = p.global_position - pos
		var reach := radius * 1.35
		if d.length() < reach:
			p.velocity += d.normalized() * 950.0 * (1.0 - d.length() / reach)
	if local_player:
		var dist := pos.distance_to(local_player.global_position)
		shake = maxf(shake, clampf(18.0 - dist / 60.0, 0.0, 16.0))

@rpc("authority", "call_remote", "reliable")
func s_sfx(sname: String, pos: Vector2) -> void:
	Sfx.play_at(sname, pos, _listener())

@rpc("authority", "call_remote", "reliable")
func s_item(who: int, item: int, pos: Vector2) -> void:
	var text := "+" + W.item_name(item)
	var col := Color(0.6, 0.85, 1.0)
	var snd := "pickup"
	match item:
		W.MEDKIT:
			text = "+60 HP"
			col = Color(0.5, 1, 0.5)
			snd = "heal"
		W.ARMOR:
			text = "+50 Armor"
			snd = "armor"
		W.FUEL:
			text = "Unlimited Jet!"
			col = Color(0.4, 0.95, 1.0)
			snd = "boost"
	Sfx.play_at(snd, pos, _listener())
	if OS.get_cmdline_user_args().has("--debug-log"):
		print("[item] %s took %s" % [pname_of(who), W.item_name(item)])
	var f = FxScript.new()
	f.kind = "text"
	f.col = col
	f.max_life = 1.2
	f.position = pos + Vector2(0, -40)
	f.set_meta("t", text)
	fx_root.add_child(f)
	if who == my_id:
		hud.notify(text, col)

@rpc("authority", "call_remote", "reliable")
func s_melee(attacker: int, hits: PackedVector2Array) -> void:
	var p = players.get(attacker)
	if p == null:
		return
	p.on_melee()
	Sfx.play_at("swish", p.global_position, _listener())
	for h in hits:
		_fx_particles(h, Color(0.8, 0.05, 0.05), 10, 280.0, 4.0, Vector2(1.0 if p.aim.x >= 0.0 else -1.0, -0.3))
		Sfx.play_at("stab", h, _listener())
		if local_player and local_player.alive and h.distance_to(local_player.global_position + Vector2(0, -6)) < 30.0:
			local_player.on_hit()
			shake = maxf(shake, 6.0)
		elif attacker == my_id:
			Sfx.play("hit", -10.0, 1.4)

@rpc("authority", "call_remote", "reliable")
func s_flag_event(kind: String, flag_team: int, who: int) -> void:
	if not is_ctf():
		return
	var my_team: int = local_player.team if local_player else -1
	var flag_name: String = Net.TEAM_NAMES[flag_team] + " flag"
	var whon := pname_of(who)
	var ours := flag_team == my_team
	var text := ""
	var snd := ""
	match kind:
		"take":
			text = "%s took the %s!" % [whon, flag_name] if who != my_id else "You have the %s! Bring it home!" % flag_name
			snd = "flag_take"
		"drop":
			text = "%s dropped!" % flag_name
			snd = "flag_return"
		"return":
			text = "%s returned to base" % flag_name if who == -1 else "%s returned the %s" % [whon, flag_name]
			snd = "flag_return"
		"capture":
			var team_name: String = Net.TEAM_NAMES[1 - flag_team]
			text = "%s CAPTURE! (%s)" % [team_name, whon]
			snd = "capture"
	var col := Color(1, 0.9, 0.3)
	if my_team >= 0:
		var good := (kind == "capture" and not ours) or (kind == "return" and ours) or (kind == "take" and not ours) \
			or (kind == "drop" and ours)
		col = Color(0.5, 1, 0.5) if good else Color(1, 0.5, 0.45)
	hud.notify(text, col)
	Sfx.play(snd, -4.0)

@rpc("authority", "call_remote", "reliable")
func s_match_end(rows: Array, scores: Array) -> void:
	match_over = true
	last_results = rows
	last_team_score = scores
	for p in players.values():
		p.shooting = false
	hud.show_match_end(rows, scores)

@rpc("authority", "call_remote", "reliable")
func s_restart(tl: float) -> void:
	match_over = false
	time_left = tl
	projectiles.clear()
	if not is_server:
		_reset_flags()
	for p in players.values():
		p.kills = 0
		p.deaths = 0
		p.caps = 0
	hud.hide_match_end()

# ================================================================ effects

func _listener() -> Vector2:
	if cam:
		return cam.global_position
	return Vector2.ZERO

func _fx_tracer(a: Vector2, b: Vector2, c: Color, w: float = 2.5) -> void:
	var f = FxScript.new()
	f.kind = "tracer"
	f.a = a
	f.b = b
	f.col = c
	f.width = w
	f.max_life = 0.22 if w > 5.0 else 0.1   # short, so a tracer never lags far behind a flying shooter
	fx_root.add_child(f)

## Flamethrower: a puff of fire flying from the nozzle to b.
func _fx_flame(a: Vector2, b: Vector2) -> void:
	var f = FxScript.new()
	f.kind = "flame"
	f.max_life = 0.32
	f.position = a
	var d := b - a
	var life := 0.32
	for i in 3:
		var v: Vector2 = d.rotated(randf_range(-0.12, 0.12)) * randf_range(0.7, 1.0) / life
		f.parts.append([Vector2.ZERO, v, randf_range(5.0, 9.0)])
	f.set_meta("g", Vector2(0, -250))
	fx_root.add_child(f)

func _fx_flash(pos: Vector2, r: float) -> void:
	var f = FxScript.new()
	f.kind = "flash"
	f.radius = r
	f.max_life = 0.06
	f.position = pos
	fx_root.add_child(f)

func _fx_particles(pos: Vector2, c: Color, n: int, speed: float, size: float, dir: Vector2 = Vector2.ZERO, grav: Vector2 = Vector2(0, 600)) -> void:
	var f = FxScript.new()
	f.kind = "particles"
	f.col = c
	f.max_life = 0.5
	f.position = pos
	f.setup_particles(n, speed, size, grav, dir)
	fx_root.add_child(f)

# ================================================================ drawing

func _draw_flag(ci: CanvasItem, pos: Vector2, team: int, t: float) -> void:
	var tc: Color = PlayerScript.TEAM_COLORS[team]
	var wave := sin(t * 5.0 + team) * 5.0
	ci.draw_circle(pos + Vector2(0, -40), 46.0, Color(tc.r, tc.g, tc.b, 0.12 + 0.06 * sin(t * 4.0)))
	ci.draw_line(pos, pos + Vector2(0, -90), Color(0.88, 0.88, 0.82), 4.0)
	ci.draw_circle(pos + Vector2(0, -91), 4.0, Color(1, 0.85, 0.3))
	ci.draw_colored_polygon(PackedVector2Array([pos + Vector2(2, -88), pos + Vector2(46, -78 + wave),
		pos + Vector2(42, -62 + wave), pos + Vector2(2, -56)]), tc)
	ci.draw_polyline(PackedVector2Array([pos + Vector2(2, -88), pos + Vector2(46, -78 + wave),
		pos + Vector2(42, -62 + wave), pos + Vector2(2, -56)]), tc.darkened(0.35), 2.0)

func _draw_items(ci: CanvasItem) -> void:
	var t := _now()
	if is_ctf():
		# Team base pads under the flags
		for bt in 2:
			var home: Vector2 = map["flags"][bt]
			var tc: Color = PlayerScript.TEAM_COLORS[bt]
			ci.draw_rect(Rect2(home + Vector2(-48, -5), Vector2(96, 9)), tc.darkened(0.3))
			ci.draw_rect(Rect2(home + Vector2(-42, -9), Vector2(84, 5)), tc.lightened(0.15))
			ci.draw_circle(home + Vector2(0, -40), 60.0, Color(tc.r, tc.g, tc.b, 0.08))
		for ft in flags.size():
			var f: Dictionary = flags[ft]
			if f["state"] != FlagState.CARRIED:
				_draw_flag(ci, f["pos"], ft, t)
	for id in pickups:
		var pk: Dictionary = pickups[id]
		if not pk["active"]:
			continue
		var bob := sin(t * 3.0 + float(id)) * 4.0
		var pos: Vector2 = pk["pos"] + Vector2(0, bob)
		var wid: int = pk["weapon"]
		if W.is_item(wid):
			var glow := Color(0.5, 1, 0.5) if wid == W.MEDKIT else (Color(0.4, 0.9, 1) if wid == W.FUEL else Color(0.7, 0.8, 1))
			glow.a = 0.2 + 0.08 * sin(t * 4.0)
			ci.draw_circle(pos, 24.0, glow)
			ci.draw_set_transform(pos, 0.0, Vector2.ONE)
			W.draw_item(ci, wid, t)
		else:
			ci.draw_circle(pos, 26.0, Color(1, 1, 0.6, 0.18 + 0.08 * sin(t * 4.0)))
			var gl := float(W.get_def(wid)["len"])
			ci.draw_set_transform(pos + Vector2(-gl * 0.38, 0), 0.0, Vector2(0.9, 0.9))
			W.draw_gun(ci, wid, t)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for id in projectiles:
		var pr: Dictionary = projectiles[id]
		var pos: Vector2 = pr["pos"]
		match str(pr["type"]):
			"grenade":
				W.draw_grenade(ci, W.G_FRAG, pos, 1.0, t)
				if fmod(t * 6.0, 1.0) < 0.5:
					ci.draw_circle(pos, 2.2, Color(1, 0.2, 0.1))
			"sticky":
				W.draw_grenade(ci, W.G_STICKY, pos, 1.0, t * 2.0)
			"toxic":
				W.draw_grenade(ci, W.G_TOXIC, pos, 1.0, t)
			"mine":
				W.draw_grenade(ci, W.G_MINE, pos, 1.0, t)
				if fmod(t * 1.5, 1.0) < 0.3:
					ci.draw_circle(pos + Vector2(0, -6), 9.0, Color(1, 0.2, 0.1, 0.25))
			"gas":
				_draw_gas(ci, pos, t, id)
			"gl":
				ci.draw_circle(pos, 6.5, Color(0.08, 0.07, 0.09))
				ci.draw_circle(pos, 5.2, W.OLV)
				ci.draw_circle(pos + Vector2(-1.5, -1.5), 1.6, Color(1, 1, 1, 0.35))
				var tv: Vector2 = pr["vel"]
				ci.draw_line(pos, pos - tv.normalized() * 16.0, Color(0.8, 0.8, 0.8, 0.4), 4.0)
			_:
				var v: Vector2 = pr["vel"]
				ci.draw_set_transform(pos, v.angle(), Vector2.ONE)
				ci.draw_rect(Rect2(-12, -4, 22, 8), Color(0.35, 0.4, 0.25))
				ci.draw_colored_polygon(PackedVector2Array([Vector2(10, -4), Vector2(18, 0), Vector2(10, 4)]), Color(0.8, 0.2, 0.1))
				ci.draw_colored_polygon(PackedVector2Array([Vector2(-12, -4), Vector2(-28 - randf() * 10, 0), Vector2(-12, 4)]), Color(1, 0.6, 0.1))
				ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Laser sight for long guns (local player only)
	if local_player and local_player.alive:
		var wid: int = local_player.weapon_id()
		if W.has_laser(wid):
			var lc := Color(0.3, 0.95, 1.0) if wid == W.RAIL else Color(1, 0.1, 0.1)
			# Same start point and direction the server uses for the bullet (see _try_fire).
			var from := _muzzle_of(local_player, local_player.global_position, wid)
			var to: Vector2 = from + local_player.aim.normalized() * float(W.get_def(wid)["range"])
			var r := _ray(from, to, 3, _friendly_rids(my_id))
			if not r.is_empty():
				to = r["position"]
			ci.draw_dashed_line(from, to, Color(lc.r, lc.g, lc.b, 0.55), 2.0, 12.0)
			ci.draw_circle(to, 4.0, Color(lc.r, lc.g, lc.b, 0.8))

## Toxic gas: a slowly churning green cloud.
func _draw_gas(ci: CanvasItem, pos: Vector2, t: float, id: int) -> void:
	var r := float(W.GREN[W.G_TOXIC]["radius"])
	var c := pos + Vector2(0, -20)
	ci.draw_circle(c, r * 0.62, Color(0.45, 0.85, 0.2, 0.12))
	for k in 7:
		var a := t * 0.6 + k * 0.9 + float(id)
		var off := Vector2(cos(a) * r * 0.45, sin(a * 1.3) * r * 0.28)
		ci.draw_circle(c + off, r * (0.34 + 0.06 * sin(t * 2.0 + k)), Color(0.5, 0.9, 0.22, 0.14))
	for k in 5:
		var a2 := -t * 0.9 + k * 1.3
		ci.draw_circle(c + Vector2(cos(a2), sin(a2)) * r * 0.25, 9.0, Color(0.75, 1, 0.4, 0.18))
