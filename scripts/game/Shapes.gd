extends RefCounted
## Small drawing helpers shared by guns, items and effects: rounded boxes and polygons
## with a thin dark outline, in the same cartoon style as the characters.

const OL := Color(0.08, 0.07, 0.09)
const OW := 1.2

static func rrect(r: Rect2, rad: float) -> PackedVector2Array:
	rad = minf(rad, minf(r.size.x, r.size.y) * 0.5)
	if rad <= 0.01:
		return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	var cs := [Vector2(r.end.x - rad, r.position.y + rad), Vector2(r.end.x - rad, r.end.y - rad),
		Vector2(r.position.x + rad, r.end.y - rad), Vector2(r.position.x + rad, r.position.y + rad)]
	var pts := PackedVector2Array()
	for k in 4:
		for i in 4:
			var a: float = -PI / 2.0 + k * PI / 2.0 + (PI / 2.0) * i / 3.0
			pts.append(cs[k] + Vector2(cos(a), sin(a)) * rad)
	return pts

static func poly(ci: CanvasItem, pts: PackedVector2Array, fill: Color, w: float = OW) -> void:
	ci.draw_colored_polygon(pts, fill)
	if w > 0.0:
		var closed := pts.duplicate()
		closed.append(pts[0])
		ci.draw_polyline(closed, OL, w, true)

## Outlined rounded box.
static func box(ci: CanvasItem, x: float, y: float, w: float, h: float, fill: Color, rad: float = 1.2, ow: float = OW) -> void:
	poly(ci, rrect(Rect2(x, y, w, h), rad), fill, ow)

## Outlined polygon from a flat [x, y, x, y...] list.
static func shape(ci: CanvasItem, arr: Array, fill: Color, ow: float = OW) -> void:
	var p := PackedVector2Array()
	for i in range(0, arr.size(), 2):
		p.append(Vector2(arr[i], arr[i + 1]))
	poly(ci, p, fill, ow)

static func circle(ci: CanvasItem, c: Vector2, r: float, fill: Color, ow: float = OW) -> void:
	if ow > 0.0:
		ci.draw_circle(c, r + ow * 0.6, OL)
	ci.draw_circle(c, r, fill)

## A soft highlight line along the top of a part.
static func shine(ci: CanvasItem, x: float, y: float, w: float) -> void:
	ci.draw_line(Vector2(x, y), Vector2(x + w, y), Color(1, 1, 1, 0.25), 1.0)
