extends Node
## Player settings (saved on the phone) + input map setup.

const PATH := "user://settings.cfg"

var player_name: String = ""
var sound_on: bool = true
var aim_sensitivity: float = 1.0
var last_ip: String = ""
var bot_difficulty: int = 1  # 0 easy, 1 normal, 2 hard

func _ready() -> void:
	randomize()
	_setup_inputs()
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		player_name = cfg.get_value("player", "name", "")
		sound_on = cfg.get_value("player", "sound", true)
		last_ip = cfg.get_value("player", "last_ip", "")
		bot_difficulty = cfg.get_value("player", "bot_difficulty", 1)
	if player_name.strip_edges() == "":
		player_name = "Player%d" % (randi() % 900 + 100)

func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("player", "name", player_name)
	cfg.set_value("player", "sound", sound_on)
	cfg.set_value("player", "last_ip", last_ip)
	cfg.set_value("player", "bot_difficulty", bot_difficulty)
	cfg.save(PATH)

func is_touch() -> bool:
	return DisplayServer.is_touchscreen_available() or OS.has_feature("mobile") \
		or OS.get_cmdline_user_args().has("--touch")

func _add_key(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)

func _setup_inputs() -> void:
	# PC keyboard + mouse controls (phone uses on-screen joysticks).
	_add_key("move_left", [KEY_A, KEY_LEFT])
	_add_key("move_right", [KEY_D, KEY_RIGHT])
	_add_key("fly", [KEY_W, KEY_UP, KEY_SPACE])
	_add_key("move_down", [KEY_S, KEY_DOWN])
	_add_key("swap", [KEY_Q])
	_add_key("grenade", [KEY_G])
	_add_key("reload", [KEY_R])
	_add_key("pick", [KEY_E])
	_add_key("scoreboard", [KEY_TAB])
	if not InputMap.has_action("shoot"):
		InputMap.add_action("shoot")
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("shoot", mb)
