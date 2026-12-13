extends SubViewportContainer
## Menu background: a real map's scenery (sky, parallax hills, trees, water, weather)
## with the camera drifting slowly across it. The map and camera time are kept in Engine
## metadata, so the view carries on smoothly when you move between menu screens.

const Maps = preload("res://scripts/game/Maps.gd")
const Scenery = preload("res://scripts/game/Scenery.gd")

var vp: SubViewport
var cam: Camera2D
var scenery
var map: Dictionary
var t := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	vp = SubViewport.new()
	vp.disable_3d = true
	vp.handle_input_locally = false
	vp.gui_disable_input = true
	add_child(vp)
	if not Engine.has_meta("menu_map"):
		Engine.set_meta("menu_map", randi() % Maps.NAMES.size())
	map = Maps.get_map(int(Engine.get_meta("menu_map")))
	t = float(Engine.get_meta("menu_t", randf() * 100.0))
	scenery = Scenery.new(map)
	var built: Dictionary = scenery.build()
	for n in built["back"]:
		vp.add_child(n)
	for n in built["front"]:
		vp.add_child(n)
	cam = Camera2D.new()
	cam.zoom = Vector2(0.62, 0.62)
	vp.add_child(cam)
	cam.make_current()
	_place()

func _process(delta: float) -> void:
	t += delta
	Engine.set_meta("menu_t", t)
	_place()

func _place() -> void:
	var sz: Vector2 = map["size"]
	var half := Vector2(vp.size) / cam.zoom * 0.5
	var lo := half
	var hi := sz - half
	var x := lerpf(lo.x, maxf(lo.x, hi.x), 0.5 + 0.5 * sin(t * 0.035))
	var y := lerpf(lo.y, maxf(lo.y, hi.y), 0.62 + 0.25 * sin(t * 0.05 + 1.3))
	cam.position = Vector2(x, y)
	scenery.update(cam.position)
