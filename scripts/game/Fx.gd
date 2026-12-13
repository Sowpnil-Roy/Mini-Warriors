extends Node2D
## Short-lived visual effects: bullet tracers, sparks, blood, explosions, muzzle flash.

var kind := ""
var life := 0.0
var max_life := 0.3
var a := Vector2.ZERO
var b := Vector2.ZERO
var col := Color.WHITE
var radius := 0.0
var width := 2.5
var parts := []  # each: [pos, vel, size]

func setup_particles(count: int, speed: float, size: float, gravity_dir: Vector2 = Vector2.ZERO, dir: Vector2 = Vector2.ZERO) -> void:
	for i in count:
		var v := Vector2.from_angle(randf() * TAU) * randf_range(speed * 0.3, speed)
		if dir != Vector2.ZERO:
			v = (dir.normalized().rotated(randf_range(-0.7, 0.7))) * randf_range(speed * 0.3, speed)
		parts.append([Vector2.ZERO, v, randf_range(size * 0.5, size)])
	set_meta("g", gravity_dir)

func _process(delta: float) -> void:
	life += delta
	if life >= max_life:
		queue_free()
		return
	if not parts.is_empty():
		var g: Vector2 = get_meta("g", Vector2.ZERO)
		for p in parts:
			p[1] += g * delta
			p[0] += p[1] * delta
	queue_redraw()

func _draw() -> void:
	var k := 1.0 - life / max_life
	match kind:
		"tracer":
			var c := col
			c.a = k
			if width > 5.0:
				# Railgun beam: wide glow with a white core.
				draw_line(a, b, Color(c.r, c.g, c.b, k * 0.35), width * (1.6 - k * 0.6))
				draw_line(a, b, c, width * 0.55)
				draw_line(a, b, Color(1, 1, 1, k), 1.6)
			else:
				draw_line(a, b, c, width)
				draw_line(b - (b - a).normalized() * minf(40.0, a.distance_to(b)), b, Color(1, 1, 0.8, k), width + 1.0)
		"flame":
			var age := 1.0 - k
			for p in parts:
				var c := Color(1, 0.95, 0.55).lerp(Color(1, 0.42, 0.08), clampf(age * 2.2, 0.0, 1.0))
				if age > 0.6:
					c = c.lerp(Color(0.35, 0.33, 0.33), (age - 0.6) / 0.4)
				c.a = k * 0.9
				draw_circle(p[0], p[2] * (0.6 + age * 1.5), c)
		"flash":
			draw_circle(Vector2.ZERO, radius * (0.6 + k * 0.4), Color(1, 0.9, 0.4, k))
			draw_circle(Vector2.ZERO, radius * 0.5, Color(1, 1, 0.9, k))
		"particles":
			for p in parts:
				var c := col
				c.a = k
				draw_circle(p[0], p[2] * (0.5 + 0.5 * k), c)
		"explosion":
			var r := radius * (0.35 + 0.65 * (1.0 - k * k))
			draw_circle(Vector2.ZERO, r, Color(1, 0.55, 0.1, k * 0.8))
			draw_circle(Vector2.ZERO, r * 0.65, Color(1, 0.85, 0.3, k))
			draw_arc(Vector2.ZERO, r * 1.1, 0, TAU, 40, Color(1, 1, 1, k * 0.6), 4.0)
			for p in parts:
				draw_circle(p[0], p[2] * k, Color(0.3, 0.3, 0.3, k * 0.8))
		"text":
			var f := ThemeDB.fallback_font
			draw_string_outline(f, Vector2(-20, -life * 40.0), str(get_meta("t", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 4, Color(0, 0, 0, k))
			draw_string(f, Vector2(-20, -life * 40.0), str(get_meta("t", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(col.r, col.g, col.b, k))
