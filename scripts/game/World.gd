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
const GRENADE_ID := -2

var map := {}
var players := {}          # id -> Player
var local_player = null
var hud
var cam: Camera2D
var players_root: Node2D
var fx_root: Node2D
var map_layer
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
	map = Maps.get_map(int(Net.settings.get("map", 0)))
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
	map_layer = DrawLayer.new()
	map_layer.draw_cb = _draw_map
	add_child(map_layer)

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
			if pr["type"] == "grenade":
				pr["vel"].y += 1300.0 * delta
			pr["pos"] += pr["vel"] * delta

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
			print("[%s t=%d proj=%d pk=%d] %s" % ["HOST" if is_server else "CLIENT", int(time_left), projectiles.size(), pickups.size(), " ".join(parts)])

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
	cam_zoom = lerpf(cam_zoom, z, 1.0 - exp(-5.0 * delta))
	cam.zoom = Vector2.ONE * cam_zoom
	shake = maxf(0.0, shake - delta * 30.0)
	cam.offset = Vector2(randf_range(-shake, shake), randf_range(-shake, shake))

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

func nearest_pickup(pos: Vector2, max_d: float):
	var best = null
	var bd := max_d
	for id in pickups:
		var pk: Dictionary = pickups[id]
		if not pk["active"]:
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
		if now - p.last_hit_t > REGEN_DELAY and p.hp < PlayerScript.MAX_HP:
			p.hp = minf(PlayerScript.MAX_HP, p.hp + REGEN_RATE * delta)
		if p.reloading:
			p.reload_t -= delta
			if p.reload_t <= 0.0:
				_finish_reload(p)
		p.shoot_cd -= delta
		if p.shooting and not match_over and not p.reloading and p.shoot_cd <= 0.0:
			_try_fire(p)
	_step_projectiles(delta)
	_step_pickups(delta)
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

func _try_fire(p) -> void:
	var wid: int = p.weapon_id()
	var def: Dictionary = W.get_def(wid)
	var s: int = p.cur_slot
	if p.ammo[s] <= 0:
		_start_reload(p)
		return
	p.ammo[s] -= 1
	p.shoot_cd = 1.0 / float(def["rate"])
	var dir: Vector2 = p.aim.normalized()
	var shoulder: Vector2 = p.global_position + Vector2(0, -6)
	var muzzle: Vector2 = shoulder + dir * float(def["len"])
	var wall := _ray(shoulder, muzzle, 1)
	if not wall.is_empty():
		muzzle = wall["position"] - dir * 3.0
	var ends := PackedVector2Array()
	var kinds := PackedByteArray()
	if def["proj"]:
		_spawn_proj("rocket", muzzle, dir * W.ROCKET_SPEED, p.peer_id)
	else:
		for i in int(def["pellets"]):
			var d := dir.rotated(randf_range(-float(def["spread"]), float(def["spread"])))
			var to: Vector2 = muzzle + d * float(def["range"])
			var r := _ray(muzzle, to, 3, [p.get_rid()])
			var end := to
			var kind := 0
			if not r.is_empty():
				end = r["position"]
				var col = r["collider"]
				if col is CharacterBody2D and col.alive:
					kind = 2
					var dmg := float(def["dmg"])
					if end.y < col.global_position.y - 15.0:
						dmg *= HEADSHOT_MULT
					_damage(col, dmg, p.peer_id, wid)
				else:
					kind = 1
			ends.append(end)
			kinds.append(kind)
	_bcast("s_shot", [p.peer_id, muzzle, ends, kinds, wid])
	if p.ammo[s] <= 0:
		_start_reload(p)

func _damage(victim, amount: float, attacker_id: int, wid: int) -> void:
	if not victim.alive or victim.invuln or match_over:
		return
	victim.hp -= amount
	victim.last_hit_t = _now()
	victim.last_attacker = attacker_id
	if victim.hp <= 0.0:
		_kill(victim, attacker_id, wid)

func _kill(victim, attacker_id: int, wid: int) -> void:
	victim.set_alive(false)
	victim.hp = 0.0
	victim.deaths += 1
	victim.respawn_t = RESPAWN_TIME
	victim.shooting = false
	if attacker_id != victim.peer_id and players.has(attacker_id):
		players[attacker_id].kills += 1
	if victim.slots[1] != -1:
		_add_pickup(victim.global_position, victim.slots[1], true, true)
	_bcast("s_kill", [attacker_id, victim.peer_id, wid, victim.global_position])
	var limit := int(Net.settings.get("kill_limit", 20))
	if attacker_id != victim.peer_id and players.has(attacker_id) and players[attacker_id].kills >= limit:
		_end_match()

func _pick_spawn(p) -> Vector2:
	var options := []
	for sp in map["spawns"]:
		var md := 99999.0
		for q in players.values():
			if q != p and q.alive:
				md = minf(md, sp.distance_to(q.global_position))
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
	p.fuel = PlayerScript.FUEL_MAX
	p.invuln_t = SPAWN_INVULN
	p.invuln = true
	p.shooting = false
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
				p.shoot_cd = maxf(p.shoot_cd, 0.2)
		"reload":
			_start_reload(p)
		"grenade":
			if p.grenades > 0:
				p.grenades -= 1
				var start: Vector2 = p.global_position + Vector2(0, -10) + p.aim * 18.0
				if not line_clear(p.global_position + Vector2(0, -10), start):
					start = p.global_position + Vector2(0, -10)
				_spawn_proj("grenade", start, p.aim * 880.0 + p.velocity * 0.4, id)
				_bcast("s_sfx", ["throw", start], true)
		"pickup":
			var pk = nearest_pickup(p.global_position, PICK_RADIUS)
			if pk != null:
				_do_pickup(p, pk)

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
	if changed:
		_broadcast_pickups()

func _pickups_data() -> Array:
	var data := []
	for id in pickups:
		var pk: Dictionary = pickups[id]
		data.append([id, pk["pos"], pk["weapon"], pk["active"], pk["dropped"]])
	return data

func _broadcast_pickups() -> void:
	_bcast("s_pickups", [_pickups_data()], false)

func _spawn_proj(type: String, pos: Vector2, vel: Vector2, owner: int) -> void:
	proj_seq += 1
	projectiles[proj_seq] = {"type": type, "pos": pos, "vel": vel, "owner": owner,
		"t": W.GRENADE_FUSE if type == "grenade" else 4.0, "age": 0.0}

func _step_projectiles(delta: float) -> void:
	for id in projectiles.keys():
		var pr: Dictionary = projectiles[id]
		pr["t"] -= delta
		pr["age"] += delta
		var is_gren: bool = pr["type"] == "grenade"
		if is_gren:
			pr["vel"].y += 1300.0 * delta
		var motion: Vector2 = pr["vel"] * delta
		var exclude := []
		if players.has(pr["owner"]) and pr["age"] < 0.2:
			exclude.append(players[pr["owner"]].get_rid())
		var r := _ray(pr["pos"], pr["pos"] + motion, 1 if is_gren else 3, exclude)
		if not r.is_empty():
			if is_gren:
				var n: Vector2 = r["normal"]
				var v: Vector2 = pr["vel"]
				pr["vel"] = v.bounce(n) * 0.45
				pr["pos"] = r["position"] + n * 3.0
				if v.length() > 250.0:
					_bcast("s_sfx", ["bounce", pr["pos"]], true)
			else:
				_explode(r["position"], W.ROCKET_RADIUS, W.ROCKET_DAMAGE, pr["owner"], W.ROCKET)
				projectiles.erase(id)
				continue
		else:
			pr["pos"] += motion
		if pr["t"] <= 0.0:
			if is_gren:
				_explode(pr["pos"], W.GRENADE_RADIUS, W.GRENADE_DAMAGE, pr["owner"], GRENADE_ID)
			else:
				_explode(pr["pos"], W.ROCKET_RADIUS, W.ROCKET_DAMAGE, pr["owner"], W.ROCKET)
			projectiles.erase(id)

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
		rows.append([id, p.global_position, p.velocity, p.aim, flags, int(ceil(p.hp)), p.slots[0], p.slots[1],
			p.cur_slot, p.ammo[p.cur_slot], p.reserve[p.cur_slot], p.grenades, p.kills, p.deaths, p.fuel])
	var pr := []
	for id in projectiles:
		var x: Dictionary = projectiles[id]
		pr.append([id, 0 if x["type"] == "grenade" else 1, x["pos"], x["vel"]])
	for peer in ready_peers:
		if peer != 1:
			s_snapshot.rpc_id(peer, rows, pr, time_left)

func _end_match() -> void:
	if match_over:
		return
	var rows := []
	for id in players:
		var p = players[id]
		rows.append([p.pname, p.kills, p.deaths, p.color_idx, id])
	rows.sort_custom(func(a, b): return a[1] > b[1] or (a[1] == b[1] and a[2] < b[2]))
	_bcast("s_match_end", [rows])

func restart_match() -> void:
	if not is_server:
		return
	for p in players.values():
		p.kills = 0
		p.deaths = 0
		p.set_alive(false)
		p.respawn_t = 0.0
	projectiles.clear()
	pickups.clear()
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
		rows.append([pid, p.global_position, p.alive, p.kills, p.deaths, int(p.hp), p.spawn_id])
	s_full_state.rpc_id(id, rows, _pickups_data(), time_left, match_over, last_results)
	var me = players.get(id)
	if me != null and not me.alive and me.respawn_t <= 0.0 and not match_over:
		_respawn(id)

# ================================================================ RPC: server -> clients

@rpc("authority", "call_remote", "reliable")
func s_full_state(rows: Array, pk: Array, tl: float, over: bool, results: Array) -> void:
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
		p.set_alive(r[2])
	s_pickups(pk)
	time_left = tl
	match_over = over
	if over:
		hud.show_match_end(results)

@rpc("authority", "call_remote", "unreliable_ordered")
func s_snapshot(rows: Array, pr: Array, tl: float) -> void:
	time_left = tl
	var now := _now()
	for r in rows:
		var p = players.get(r[0])
		if p == null:
			continue
		var flags: int = r[4]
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
			p.fuel = r[14]
		p.reloading = (flags & 4) != 0
		p.invuln = (flags & 8) != 0
		p.hp = r[5]
		p.slots = [r[6], r[7]]
		p.cur_slot = r[8]
		p.ammo[p.cur_slot] = r[9]
		p.reserve[p.cur_slot] = r[10]
		p.grenades = r[11]
		p.kills = r[12]
		p.deaths = r[13]
	var seen := {}
	for x in pr:
		seen[x[0]] = true
		projectiles[x[0]] = {"type": "grenade" if x[1] == 0 else "rocket", "pos": x[2], "vel": x[3]}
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
	var listener := _listener()
	Sfx.play_at(def["snd"], muzzle, listener)
	_fx_flash(muzzle, 14.0 if def["pellets"] == 1 else 20.0)
	var tcol := Color(1, 0.95, 0.6)
	if wid == W.SNIPER:
		tcol = Color(0.7, 0.95, 1.0)
	for i in ends.size():
		_fx_tracer(muzzle, ends[i], tcol)
		if kinds[i] == 2:
			_fx_particles(ends[i], Color(0.8, 0.05, 0.05), 8, 260.0, 4.0, (muzzle - ends[i]).normalized() * -1.0)
		elif kinds[i] == 1:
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
	var wname := "Grenade" if wid == GRENADE_ID else str(W.get_def(wid)["name"])
	hud.add_kill_feed(pname_of(attacker), pname_of(victim), wname, attacker == victim,
		attacker == my_id or victim == my_id)
	if victim == my_id:
		hud.show_death(pname_of(attacker) if attacker != victim else "")
	elif attacker == my_id:
		hud.notify("+1  %s ke marle!" % pname_of(victim))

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
func s_match_end(rows: Array) -> void:
	match_over = true
	last_results = rows
	for p in players.values():
		p.shooting = false
	hud.show_match_end(rows)

@rpc("authority", "call_remote", "reliable")
func s_restart(tl: float) -> void:
	match_over = false
	time_left = tl
	projectiles.clear()
	for p in players.values():
		p.kills = 0
		p.deaths = 0
	hud.hide_match_end()

# ================================================================ effects

func _listener() -> Vector2:
	if cam:
		return cam.global_position
	return Vector2.ZERO

func _fx_tracer(a: Vector2, b: Vector2, c: Color) -> void:
	var f = FxScript.new()
	f.kind = "tracer"
	f.a = a
	f.b = b
	f.col = c
	f.max_life = 0.12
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

func _draw_map(ci: CanvasItem) -> void:
	var sz: Vector2 = map["size"]
	var top: Color = map["sky_top"]
	var bot: Color = map["sky_bottom"]
	ci.draw_polygon(PackedVector2Array([Vector2(-1500, -1200), Vector2(sz.x + 1500, -1200),
		Vector2(sz.x + 1500, sz.y + 1200), Vector2(-1500, sz.y + 1200)]), PackedColorArray([top, top, bot, bot]))
	# Background hills (decor only)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for layer in 2:
		var col: Color = map["far"] if layer == 0 else map["near"]
		var base_y := sz.y * (0.62 if layer == 0 else 0.75)
		var pts := PackedVector2Array([Vector2(-1500, sz.y + 1200)])
		var x := -1500.0
		while x < sz.x + 1600.0:
			pts.append(Vector2(x, base_y - rng.randf_range(80, 420) * (1.2 if layer == 0 else 0.8)))
			x += rng.randf_range(220, 420)
		pts.append(Vector2(sz.x + 1600, sz.y + 1200))
		ci.draw_colored_polygon(pts, col)
	if not map["dark"]:
		for i in 9:
			var cp := Vector2(rng.randf_range(0, sz.x), rng.randf_range(80, sz.y * 0.35))
			for k in 4:
				ci.draw_circle(cp + Vector2(k * 45 - 70, sin(k * 1.7) * 14), rng.randf_range(38, 60), Color(1, 1, 1, 0.75))
	for s in map["solids"]:
		var poly: PackedVector2Array = s["poly"]
		var kind: String = s["kind"]
		var fill: Color = map["ground"]
		match kind:
			"platform":
				fill = map["platform"]
			"rock":
				fill = map["rock"]
			"wall":
				fill = Color(0.18, 0.16, 0.15)
		ci.draw_colored_polygon(poly, fill)
		var closed := poly.duplicate()
		closed.append(poly[0])
		ci.draw_polyline(closed, fill.darkened(0.35), 3.0)
		if kind == "ground" or kind == "platform":
			for i in poly.size():
				var a: Vector2 = poly[i]
				var b: Vector2 = poly[(i + 1) % poly.size()]
				if b.x > a.x and absf(b.x - a.x) > absf(b.y - a.y) * 0.4 and a.y < sz.y + 50 and b.y < sz.y + 50:
					ci.draw_line(a + Vector2(0, 4), b + Vector2(0, 4), map["grass"], 10.0)
		if kind == "platform":
			var r := Rect2(poly[0], poly[2] - poly[0])
			var x2 := r.position.x + 30.0
			while x2 < r.end.x - 20.0:
				ci.draw_line(Vector2(x2, r.position.y + 12), Vector2(x2, r.end.y - 4), fill.darkened(0.2), 2.0)
				x2 += 60.0

func _draw_items(ci: CanvasItem) -> void:
	var t := _now()
	for id in pickups:
		var pk: Dictionary = pickups[id]
		if not pk["active"]:
			continue
		var bob := sin(t * 3.0 + float(id)) * 4.0
		var pos: Vector2 = pk["pos"] + Vector2(0, bob)
		ci.draw_circle(pos, 26.0, Color(1, 1, 0.6, 0.18 + 0.08 * sin(t * 4.0)))
		ci.draw_set_transform(pos + Vector2(-18, 0), 0.0, Vector2(0.9, 0.9))
		W.draw_gun(ci, pk["weapon"])
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for id in projectiles:
		var pr: Dictionary = projectiles[id]
		var pos: Vector2 = pr["pos"]
		if pr["type"] == "grenade":
			ci.draw_circle(pos, 7.0, Color(0.2, 0.35, 0.15))
			ci.draw_rect(Rect2(pos + Vector2(-2, -10), Vector2(4, 4)), Color(0.5, 0.5, 0.5))
			if fmod(t * 6.0, 1.0) < 0.5:
				ci.draw_circle(pos, 2.5, Color(1, 0.2, 0.1))
		else:
			var v: Vector2 = pr["vel"]
			ci.draw_set_transform(pos, v.angle(), Vector2.ONE)
			ci.draw_rect(Rect2(-12, -4, 22, 8), Color(0.35, 0.4, 0.25))
			ci.draw_colored_polygon(PackedVector2Array([Vector2(10, -4), Vector2(18, 0), Vector2(10, 4)]), Color(0.8, 0.2, 0.1))
			ci.draw_colored_polygon(PackedVector2Array([Vector2(-12, -4), Vector2(-28 - randf() * 10, 0), Vector2(-12, 4)]), Color(1, 0.6, 0.1))
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Laser sight for long guns (local player only)
	if local_player and local_player.alive:
		var wid: int = local_player.weapon_id()
		if wid == W.SNIPER or wid == W.M14:
			var from: Vector2 = local_player.global_position + Vector2(0, -6) + local_player.aim * 50.0
			var to: Vector2 = from + local_player.aim * 2200.0
			var r := _ray(from, to, 3, [local_player.get_rid()])
			if not r.is_empty():
				to = r["position"]
			ci.draw_dashed_line(from, to, Color(1, 0.1, 0.1, 0.55), 2.0, 12.0)
			ci.draw_circle(to, 4.0, Color(1, 0.1, 0.1, 0.8))
