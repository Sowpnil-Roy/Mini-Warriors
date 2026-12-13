extends SceneTree
## Builds the game's icons and logo emblem from art/logo_source.png.
## Run: Godot --headless --path <project> --script art/make_icons.gd
## (art/ has a .gdignore, so the big source image is not exported with the game.)
##
## Output:
##   res://icon.png                          512 px app icon (black corners made transparent)
##   res://assets/icon/icon_192.png          Android launcher icon
##   res://assets/icon/adaptive_fg_432.png   Android adaptive icon: the round emblem
##   res://assets/icon/adaptive_bg_432.png   Android adaptive icon: background
##   res://assets/logo/emblem.png            512 px round emblem for the main menu

func _init() -> void:
	var src_path := ProjectSettings.globalize_path("res://art/logo_source.png")
	var src := Image.load_from_file(src_path)
	if src == null:
		push_error("Can't load " + src_path)
		quit(1)
		return
	src.convert(Image.FORMAT_RGBA8)
	var w := src.get_width()
	var h := src.get_height()
	print("source %dx%d" % [w, h])

	# 1) Clear the black area around the white frame: flood fill from the corners
	# through dark pixels, turning them transparent (partly, on the soft edge).
	var icon: Image = src.duplicate()
	var seen := PackedByteArray()
	seen.resize(w * h)
	var stack := PackedInt32Array([0, w - 1, (h - 1) * w, (h - 1) * w + w - 1])
	while stack.size() > 0:
		var i: int = stack[stack.size() - 1]
		stack.resize(stack.size() - 1)
		if seen[i] == 1:
			continue
		seen[i] = 1
		var x := i % w
		var y := i / w
		var c := icon.get_pixel(x, y)
		var lum := c.get_luminance()
		if lum >= 0.8:
			continue
		# Soft edge: the frame is near-white, so a dark-to-white blend means coverage.
		# Only near-black pixels let the fill go on, so it never leaks past the frame.
		var a := clampf(lum / 0.8, 0.0, 1.0)
		if a < 0.04:
			icon.set_pixel(x, y, Color(1, 1, 1, 0))
		else:
			icon.set_pixel(x, y, Color(minf(c.r / a, 1.0), minf(c.g / a, 1.0), minf(c.b / a, 1.0), a))
		if lum > 0.16:
			continue
		if x > 0: stack.append(i - 1)
		if x < w - 1: stack.append(i + 1)
		if y > 0: stack.append(i - w)
		if y < h - 1: stack.append(i + w)
	_save(icon, 512, "res://icon.png")
	_save(icon, 192, "res://assets/icon/icon_192.png")

	# 2) Find the round emblem: walk in from the image edge along a row and a column
	# (away from the muzzle flashes) past the white frame to the ring's dark outline.
	var line := int(w * 0.64)
	var xl := _scan(src, Vector2i(0, line), Vector2i(1, 0))
	var xr := _scan(src, Vector2i(w - 1, line), Vector2i(-1, 0))
	var yt := _scan(src, Vector2i(line, 0), Vector2i(0, 1))
	var yb := _scan(src, Vector2i(line, h - 1), Vector2i(0, -1))
	var cx := (xl + xr) * 0.5
	var cy := (yt + yb) * 0.5
	var r := Vector2(xl, line).distance_to(Vector2(cx, cy))
	print("ring hits L%.0f R%.0f T%.0f B%.0f -> center (%.1f, %.1f) r %.1f" % [xl, xr, yt, yb, cx, cy, r])

	# 3) Cut the disc out with an antialiased edge.
	var side := int(ceil(r * 2.0)) + 4
	var disc := Image.create(side, side, false, Image.FORMAT_RGBA8)
	var ox := cx - side * 0.5
	var oy := cy - side * 0.5
	for y in side:
		for x in side:
			var sx := int(ox + x)
			var sy := int(oy + y)
			if sx < 0 or sy < 0 or sx >= w or sy >= h:
				continue
			var d := Vector2(ox + x + 0.5, oy + y + 0.5).distance_to(Vector2(cx, cy))
			var a := clampf(r - d + 0.5, 0.0, 1.0)
			if a > 0.0:
				var c := src.get_pixel(sx, sy)
				c.a = a
				disc.set_pixel(x, y, c)
	_save(disc, 512, "res://assets/logo/emblem.png")

	# 4) Android adaptive icon: the launcher masks a 432 px layer to its own shape and
	# only the middle 66% is always visible, so the disc sits inside that.
	var fg := Image.create(432, 432, false, Image.FORMAT_RGBA8)
	var small: Image = disc.duplicate()
	small.resize(300, 300, Image.INTERPOLATE_LANCZOS)
	fg.blend_rect(small, Rect2i(0, 0, 300, 300), Vector2i(66, 66))
	fg.save_png(ProjectSettings.globalize_path("res://assets/icon/adaptive_fg_432.png"))
	var bg := Image.create(432, 432, false, Image.FORMAT_RGBA8)
	for y in 432:
		var k := y / 431.0
		var c := Color(0.99, 0.62, 0.16).lerp(Color(0.86, 0.28, 0.08), k)
		for x in 432:
			bg.set_pixel(x, y, c)
	bg.save_png(ProjectSettings.globalize_path("res://assets/icon/adaptive_bg_432.png"))
	print("done")
	quit()

## Walks from p in direction dir: past the black corner and the white frame, and returns
## the coordinate of the first dark pixel after the frame (the ring's outer outline).
func _scan(img: Image, p: Vector2i, dir: Vector2i) -> float:
	var q := p
	var on_frame := false
	while q.x >= 0 and q.y >= 0 and q.x < img.get_width() and q.y < img.get_height():
		var lum := img.get_pixel(q.x, q.y).get_luminance()
		if lum > 0.8:
			on_frame = true
		elif on_frame and lum < 0.35:
			break
		q += dir
	return float(q.x if dir.x != 0 else q.y)

func _save(img: Image, size: int, path: String) -> void:
	var out: Image = img.duplicate()
	out.resize(size, size, Image.INTERPOLATE_LANCZOS)
	out.save_png(ProjectSettings.globalize_path(path))
	print("saved ", path)
