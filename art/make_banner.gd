extends SceneTree
## Renders docs/banner.png (1280 x 420) with the logo. Needs a window (not --headless):
## Godot --path <project> --resolution 1280x420 --script res://art/make_banner.gd

const Logo = preload("res://scripts/ui/Logo.gd")
const SZ := Vector2(1280, 420)

var frames := 0
var vp: SubViewport

func _init() -> void:
	# Render into an off-screen viewport so the project's stretch settings don't apply.
	vp = SubViewport.new()
	vp.size = Vector2i(SZ)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var n := Node2D.new()
	n.draw.connect(func(): _paint(n))
	vp.add_child(n)

func _process(_delta: float) -> bool:
	frames += 1
	if frames == 6:
		var img := vp.get_texture().get_image()
		img.save_png(ProjectSettings.globalize_path("res://docs/banner.png"))
		print("saved docs/banner.png ", img.get_size())
		return true
	return false

func _paint(ci: CanvasItem) -> void:
	# Sunset sky
	var sky := PackedVector2Array([Vector2.ZERO, Vector2(SZ.x, 0), SZ, Vector2(0, SZ.y)])
	ci.draw_polygon(sky, PackedColorArray([Color(0.12, 0.2, 0.42), Color(0.12, 0.2, 0.42), Color(0.93, 0.5, 0.25), Color(0.93, 0.5, 0.25)]))
	ci.draw_circle(Vector2(SZ.x * 0.5, SZ.y * 0.62), 260.0, Color(1, 0.75, 0.4, 0.18))
	ci.draw_circle(Vector2(SZ.x * 0.5, SZ.y * 0.62), 170.0, Color(1, 0.8, 0.45, 0.2))
	# Two ridges of hills
	_ridge(ci, 300.0, 50.0, 0.004, 1.3, Color(0.27, 0.22, 0.36))
	_ridge(ci, 350.0, 40.0, 0.007, 4.1, Color(0.12, 0.11, 0.18))
	# Logo, centered
	var s := 1.3
	var ls := Logo.lockup_size(s)
	Logo.draw_lockup(ci, Vector2((SZ.x - ls.x) * 0.5, 34.0), s, 0.0)
	# Tagline
	var font := ThemeDB.fallback_font
	var tag := "JETPACK SHOOTER   •   HOTSPOT / WIFI MULTIPLAYER   •   ANDROID"
	var fs := 26
	var w := font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var p := Vector2((SZ.x - w) * 0.5, 350.0)
	ci.draw_string_outline(font, p, tag, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, Color(0.05, 0.04, 0.08, 0.9))
	ci.draw_string(font, p, tag, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.95, 0.95, 1.0))

func _ridge(ci: CanvasItem, base: float, amp: float, f: float, ph: float, col: Color) -> void:
	var pts := PackedVector2Array([Vector2(0, SZ.y)])
	for i in 65:
		var x := SZ.x * i / 64.0
		pts.append(Vector2(x, base - amp * (0.6 + 0.4 * sin(x * f + ph) + 0.2 * sin(x * f * 2.7 + ph * 2.0))))
	pts.append(SZ)
	ci.draw_colored_polygon(pts, col)
