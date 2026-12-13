extends Node
## Connection + player list management (ENet). The host is always peer id 1.

signal players_changed
signal join_result(ok: bool, message: String)

const PORT := 7777
const MAX_CLIENTS := 7          # + host = 8 humans
const PROTOCOL := "miniwarriors-0.4"
const BOT_ID_BASE := 1000
const Maps = preload("res://scripts/game/Maps.gd")
const Look = preload("res://scripts/game/Look.gd")
const BOT_NAMES := ["Rahim", "Karim", "Sumon", "Tanvir", "Nadia", "Joy", "Mitu", "Rafi", "Shuvo", "Lima"]

const MODE_FFA := 0
const MODE_TDM := 1
const MODE_CTF := 2
const MODE_NAMES := ["Deathmatch", "Team Deathmatch", "Capture the Flag"]
const MODE_SHORT := ["DM", "TDM", "CTF"]
const TEAM_NAMES := ["RED", "BLUE"]
## Score limit choices per mode (kills for DM, team kills for TDM, captures for CTF).
const LIMITS := [[10, 20, 30, 50], [25, 50, 75, 100], [3, 5, 7, 10]]
const LIMIT_LABELS := ["Kill limit", "Team kills", "Captures"]

var players := {}   # id -> {name, color, hat, team, bot}
## kill_limit is the score limit for the current mode (see LIMITS).
var settings := {"room": "Room", "map": 0, "mode": MODE_FFA, "kill_limit": 20, "time_limit": 300, "bots": 0}
var in_game := false
var last_message := ""  # shown on main menu (e.g. "Host disconnected")

func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	_dev_args.call_deferred()

## Developer test switches (only used from the command line on PC):
## --auto-practice, --auto-host, --auto-join=IP, --quit-after=SECONDS
func _dev_args() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--auto-practice":
			start_practice(5)
		elif a.begins_with("--practice="):
			# --practice=MODE:MAP  e.g. --practice=2:4 is Capture the Flag on Skyline
			var pm: PackedStringArray = a.substr(11).split(":")
			start_practice(5, int(pm[0]), int(pm[1]) if pm.size() > 1 else -1)
		elif a == "--auto-catacomb":
			host_game("Cave test")
			settings["map"] = 1
			set_bot_count(5)
			start_game()
		elif a == "--auto-lobby":
			host_game("Sowpnil's room")
			set_bot_count(2)
			get_tree().change_scene_to_file("res://scenes/WaitingRoom.tscn")
		elif a == "--short-match":
			start_practice(4)
			settings["time_limit"] = 6
		elif a.begins_with("--host-only"):
			# Host a room and stay in the waiting room (for UI work). --host-only=MODE
			host_game("Test room")
			update_settings({"mode": int(a.split("=")[1]) if "=" in a else MODE_FFA})
			set_bot_count(3)
			get_tree().change_scene_to_file.call_deferred("res://scenes/WaitingRoom.tscn")
		elif a == "--auto-host":
			host_game("Test room")
			set_bot_count(3)
			await get_tree().create_timer(3.0).timeout
			start_game()
		elif a.begins_with("--time="):
			settings["time_limit"] = int(a.substr(7))  # put after --practice / --auto-host
		elif a.begins_with("--auto-join="):
			join_game(a.split("=")[1])
		elif a.begins_with("--shot="):
			var spec: PackedStringArray = a.substr(7).split(":")
			get_tree().create_timer(float(spec[0])).timeout.connect(func():
				get_viewport().get_texture().get_image().save_png(spec[1]))
		elif a.begins_with("--frames="):
			# --frames=START:COUNT:INTERVAL:DIR  (used to make the README gif)
			var f: PackedStringArray = a.substr(9).split(":")
			_capture_frames(float(f[0]), int(f[1]), float(f[2]), f[3])
		elif a.begins_with("--scene="):
			get_tree().change_scene_to_file(a.substr(8))
		elif a.begins_with("--quit-after="):
			get_tree().create_timer(float(a.split("=")[1])).timeout.connect(func(): get_tree().quit())

## Android back button: in game -> open menu (HUD handles it), other screens -> go back.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		var scene := get_tree().current_scene
		if scene == null:
			return
		match scene.name:
			"World":
				var hud = scene.get("hud")
				if hud:
					hud.call("_open_menu")
			"MainMenu":
				get_tree().quit()
			"Customize", "SettingsMenu":
				get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
			_:
				leave(true)

func _capture_frames(start: float, count: int, interval: float, dir: String) -> void:
	await get_tree().create_timer(start).timeout
	for i in count:
		get_viewport().get_texture().get_image().save_png("%s/f%03d.png" % [dir, i])
		await get_tree().create_timer(interval).timeout

func is_online() -> bool:
	return multiplayer.multiplayer_peer != null and not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer)

func my_id() -> int:
	return multiplayer.get_unique_id()

func is_host() -> bool:
	return is_online() and multiplayer.is_server()

func mode() -> int:
	return int(settings.get("mode", MODE_FFA))

func is_team_mode() -> bool:
	return mode() != MODE_FFA

# ---------------------------------------------------------------- host / join

func host_game(room_name: String) -> int:
	leave(false)
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(PORT, MAX_CLIENTS)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = peer
	settings["room"] = room_name
	players.clear()
	players[1] = {"name": Settings.player_name, "color": Settings.color_idx, "hat": Settings.hat, "team": 0, "bot": false}
	in_game = false
	Lobby.start_advertising(_room_info)
	players_changed.emit()
	return OK

func join_game(ip: String) -> int:
	leave(false)
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(ip, PORT)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = peer
	return OK

func leave(go_to_menu: bool = true) -> void:
	Lobby.stop_advertising()
	if multiplayer.multiplayer_peer and not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer):
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	players.clear()
	in_game = false
	if go_to_menu:
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")

func _room_info() -> Dictionary:
	var humans := 0
	for id in players:
		if not players[id]["bot"]:
			humans += 1
	return {"n": settings["room"], "p": humans, "mx": MAX_CLIENTS + 1, "g": in_game,
		"map": settings["map"], "md": mode(), "port": PORT}

# ---------------------------------------------------------------- events

func _on_peer_connected(_id: int) -> void:
	pass  # wait for register()

func _on_peer_disconnected(id: int) -> void:
	if multiplayer.is_server() and players.has(id):
		players.erase(id)
		_broadcast_players()

func _on_connected() -> void:
	register.rpc_id(1, Settings.player_name, PROTOCOL)

func _on_connection_failed() -> void:
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	join_result.emit(false, "Could not connect. Is the IP right? Are you on the same hotspot/WiFi?")

func _on_server_disconnected() -> void:
	last_message = "Lost the connection to the host."
	leave(true)

# ---------------------------------------------------------------- RPCs

@rpc("any_peer", "reliable")
func register(pname: String, protocol: String) -> void:
	if not multiplayer.is_server():
		return
	var id := multiplayer.get_remote_sender_id()
	if protocol != PROTOCOL:
		_kick(id, "Game version mismatch. Everyone needs the same version.")
		return
	var humans := 0
	for pid in players:
		if not players[pid]["bot"]:
			humans += 1
	if humans > MAX_CLIENTS:
		_kick(id, "Room full.")
		return
	players[id] = {"name": _unique_name(pname.strip_edges().left(14)), "color": _free_color(), "hat": 0,
		"team": _smaller_team(id), "bot": false}
	_rebalance_bots()
	_broadcast_players()
	welcome.rpc_id(id)
	if in_game:
		start_game_rpc.rpc_id(id)

func _kick(id: int, reason: String) -> void:
	kicked.rpc_id(id, reason)
	await get_tree().create_timer(0.5).timeout
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		(multiplayer.multiplayer_peer as ENetMultiplayerPeer).disconnect_peer(id)

@rpc("authority", "reliable")
func kicked(reason: String) -> void:
	last_message = reason
	leave(true)

@rpc("authority", "reliable")
func welcome() -> void:
	set_look.rpc_id(1, Settings.color_idx, Settings.hat)
	join_result.emit(true, "")

## Client -> host: my soldier's color and hat.
@rpc("any_peer", "reliable")
func set_look(color: int, hat: int) -> void:
	if not multiplayer.is_server():
		return
	var id := multiplayer.get_remote_sender_id()
	if not players.has(id):
		return
	var used := false
	for pid in players:
		if pid != id and int(players[pid]["color"]) == color:
			used = true
	if not used:
		players[id]["color"] = clampi(color, 0, 9)
	players[id]["hat"] = clampi(hat, 0, Look.NAMES.size() - 1)
	_broadcast_players()

## Ask to join a team (waiting room only).
func choose_team(team: int) -> void:
	if multiplayer.is_server():
		_set_team(1, team)
	else:
		request_team.rpc_id(1, team)

@rpc("any_peer", "reliable")
func request_team(team: int) -> void:
	if multiplayer.is_server():
		_set_team(multiplayer.get_remote_sender_id(), team)

func _set_team(id: int, team: int) -> void:
	if in_game or not players.has(id):
		return
	players[id]["team"] = clampi(team, 0, 1)
	_rebalance_bots()
	_broadcast_players()

## Team with fewer human players (ties go to RED).
func _smaller_team(skip_id: int = -1) -> int:
	var n := [0, 0]
	for pid in players:
		if pid != skip_id and not players[pid]["bot"]:
			n[int(players[pid].get("team", 0)) & 1] += 1
	return 0 if n[0] <= n[1] else 1

## Puts bots on whichever team is short, so teams stay even.
func _rebalance_bots() -> void:
	var n := [0, 0]
	var bot_ids := []
	for pid in players:
		if players[pid]["bot"]:
			bot_ids.append(pid)
		else:
			n[int(players[pid].get("team", 0)) & 1] += 1
	bot_ids.sort()
	for b in bot_ids:
		var t := 0 if n[0] <= n[1] else 1
		players[b]["team"] = t
		n[t] += 1

@rpc("authority", "reliable")
func set_players(p: Dictionary, s: Dictionary, g: bool) -> void:
	players = p
	settings = s
	in_game = g
	players_changed.emit()

func _broadcast_players() -> void:
	if not multiplayer.is_server():
		return
	set_players.rpc(players, settings, in_game)
	players_changed.emit()

func _unique_name(n: String) -> String:
	if n == "":
		n = "Player"
	var names := []
	for id in players:
		names.append(players[id]["name"])
	var out := n
	var k := 2
	while names.has(out):
		out = "%s%d" % [n, k]
		k += 1
	return out

func _free_color() -> int:
	var used := []
	for id in players:
		used.append(players[id]["color"])
	for c in 10:
		if not used.has(c):
			return c
	return randi() % 10

# ---------------------------------------------------------------- host controls

func set_bot_count(n: int) -> void:
	if not multiplayer.is_server():
		return
	settings["bots"] = clampi(n, 0, 8)
	for id in players.keys():
		if players[id]["bot"]:
			players.erase(id)
	var names := BOT_NAMES.duplicate()
	names.shuffle()
	for i in settings["bots"]:
		players[BOT_ID_BASE + i] = {"name": "Bot " + names[i % names.size()], "color": _free_color(),
			"hat": randi() % Look.NAMES.size(), "team": 0, "bot": true}
	_rebalance_bots()
	_broadcast_players()

func update_settings(s: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	for k in s:
		settings[k] = s[k]
	_rebalance_bots()
	_broadcast_players()

func start_game() -> void:
	if not multiplayer.is_server():
		return
	in_game = true
	_broadcast_players()
	start_game_rpc.rpc()
	start_game_rpc()

@rpc("authority", "reliable")
func start_game_rpc() -> void:
	in_game = true
	get_tree().change_scene_to_file("res://scenes/World.tscn")

## Practice mode: host a local game with bots and jump straight in.
## map_idx -1 picks a random map.
func start_practice(bots: int, game_mode: int = MODE_FFA, map_idx: int = -1) -> int:
	var err := host_game(Settings.player_name + " (practice)")
	if err != OK:
		return err
	game_mode = clampi(game_mode, 0, MODE_NAMES.size() - 1)
	settings["mode"] = game_mode
	settings["map"] = map_idx if map_idx >= 0 else randi() % Maps.NAMES.size()
	settings["kill_limit"] = [25, 50, 5][game_mode]
	settings["time_limit"] = 600
	set_bot_count(bots)
	start_game()
	return OK
