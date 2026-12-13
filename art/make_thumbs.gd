extends SceneTree
## Renders a 640 x 360 thumbnail of every map's scenery to res://assets/maps/thumb_N.png.
## Needs a window (not --headless):
## Godot --path <project> --script res://art/make_thumbs.gd

const Maps = preload("res://scripts/game/Maps.gd")
const Scenery = preload("res://scripts/game/Scenery.gd")
const SIZE := Vector2i(640, 360)
const ZOOM := 0.3

var vps := []
var cams := []
var keep := []
var frames := 0

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/maps"))
	for i in Maps.NAMES.size():
		var map: Dictionary = Maps.get_map(i)
		var vp := SubViewport.new()
		vp.size = SIZE
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(vp)
		var sc = Scenery.new(map)
		var built: Dictionary = sc.build()
		for n in built["back"]:
			vp.add_child(n)
		for n in built["front"]:
			vp.add_child(n)
		var cam := Camera2D.new()
		cam.zoom = Vector2(ZOOM, ZOOM)
		var sz: Vector2 = map["size"]
		cam.position = Vector2(sz.x * 0.5, sz.y * 0.66)
		vp.add_child(cam)
		sc.update(cam.position)
		vps.append(vp)
		cams.append(cam)
		keep.append(sc)   # the layers draw through it, so it must stay alive

func _process(_delta: float) -> bool:
	frames += 1
	if frames == 1:
		for c in cams:
			c.make_current()
	if frames == 10:
		for i in vps.size():
			var img: Image = vps[i].get_texture().get_image()
			img.save_png(ProjectSettings.globalize_path("res://assets/maps/thumb_%d.png" % i))
			print("saved thumb_%d" % i)
		return true
	return false
