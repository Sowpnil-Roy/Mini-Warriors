extends Node
## Player settings (saved on the phone) + input map setup.

const PATH := "user://settings.cfg"

const FIRE_THRESHOLDS := [0.7, 0.55, 0.4]      # how far to push the aim stick to fire: low / normal / high

var player_name: String = ""
var sound_on: bool = true
var last_ip: String = ""
var bot_difficulty: int = 1  # 0 easy, 1 normal, 2 hard
var practice_mode: int = 0   # game mode used by Practice (see Net.MODE_NAMES)

# Soldier look
var color_idx: int = 0
var hat: int = 0

# Touch controls
var fire_sens: int = 1
## Where each control / HUD panel sits and its size: name -> [x fraction, y fraction, scale].
## Missing names use the defaults in scripts/ui/Layout.gd.
var layout: Dictionary = {}
var ctl_opacity: float = 0.8   # opacity of the touch buttons and sticks
var zoom_idx: int = 0          # zoom button step (see Layout.ZOOMS)

func _ready() -> void:
	randomize()
	_setup_inputs()
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		player_name = cfg.get_value("player", "name", "")
		sound_on = cfg.get_value("player", "sound", true)
		last_ip = cfg.get_value("player", "last_ip", "")
		bot_difficulty = cfg.get_value("player", "bot_difficulty", 1)
		practice_mode = cfg.get_value("player", "practice_mode", 0)
		color_idx = cfg.get_value("look", "color", randi() % 10)
		hat = cfg.get_value("look", "hat", 0)
		fire_sens = cfg.get_value("controls", "fire_sens", 1)
		layout = cfg.get_value("controls", "layout", {})
		ctl_opacity = cfg.get_value("controls", "opacity", 0.8)
		zoom_idx = cfg.get_value("controls", "zoom", 0)
	else:
		color_idx = randi() % 10
	if player_name.strip_edges() == "":
		player_name = "Player%d" % (randi() % 900 + 100)

func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("player", "name", player_name)
	cfg.set_value("player", "sound", sound_on)
	cfg.set_value("player", "last_ip", last_ip)
	cfg.set_value("player", "bot_difficulty", bot_difficulty)
	cfg.set_value("player", "practice_mode", practice_mode)
	cfg.set_value("look", "color", color_idx)
	cfg.set_value("look", "hat", hat)
	cfg.set_value("controls", "fire_sens", fire_sens)
	cfg.set_value("controls", "layout", layout)
	cfg.set_value("controls", "opacity", ctl_opacity)
	cfg.set_value("controls", "zoom", zoom_idx)
	cfg.save(PATH)

func fire_threshold() -> float:
	return FIRE_THRESHOLDS[clampi(fire_sens, 0, 2)]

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

func _add_mouse(action: String, button: MouseButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var mb := InputEventMouseButton.new()
	mb.button_index = button
	InputMap.action_add_event(action, mb)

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
	_add_key("melee", [KEY_F, KEY_V])
	_add_key("scoreboard", [KEY_TAB])
	_add_key("zoom", [KEY_Z])
	if not InputMap.has_action("shoot"):
		_add_mouse("shoot", MOUSE_BUTTON_LEFT)
	_add_mouse("melee", MOUSE_BUTTON_RIGHT)
