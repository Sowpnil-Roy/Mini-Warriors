extends RefCounted
## The in-game controls and HUD panels: where each one sits and how big it is.
## Each element has a center (a fraction of the screen size) and a scale. Players move
## and resize them in the Controls editor (Settings > Customize controls); the result is
## kept in Settings.layout as name -> [x fraction, y fraction, scale].

## name -> [default center (fraction of screen), size in px at scale 1, label]
const ELEMENTS := {
	"status": [Vector2(0.215, 0.068), Vector2(330, 78), "Health / Jet / Pause"],
	"weapon": [Vector2(0.785, 0.068), Vector2(320, 78), "Weapon (tap = swap)"],
	"zoom": [Vector2(0.042, 0.078), Vector2(78, 78), "Zoom"],
	"reload": [Vector2(0.958, 0.078), Vector2(78, 78), "Reload"],
	"score": [Vector2(0.042, 0.215), Vector2(58, 58), "Scores"],
	"lstick": [Vector2(0.13, 0.765), Vector2(180, 180), "Move / Fly"],
	"rstick": [Vector2(0.87, 0.765), Vector2(180, 180), "Aim / Fire"],
	"grenade": [Vector2(0.285, 0.885), Vector2(84, 84), "Grenade"],
	"melee": [Vector2(0.715, 0.885), Vector2(84, 84), "Knife"],
	"pick": [Vector2(0.775, 0.54), Vector2(92, 92), "Pick up"],
}
## Touch buttons drawn by TouchControls (the panels and sticks are handled separately).
const BUTTONS := ["zoom", "reload", "score", "grenade", "melee", "pick"]
const MIN_SCALE := 0.6
const MAX_SCALE := 1.8
## Width of the pause button at the right end of the status panel (px at scale 1).
const PAUSE_W := 62.0
## Camera zoom-out steps of the zoom button.
const ZOOMS := [1.0, 1.25, 1.5]
const ZOOM_LABELS := ["1x", "1.5x", "2x"]

static func default_entry(name: String) -> Array:
	var c: Vector2 = ELEMENTS[name][0]
	return [c.x, c.y, 1.0]

static func entry(layout: Dictionary, name: String) -> Array:
	var e = layout.get(name)
	if e is Array and e.size() == 3:
		return e
	return default_entry(name)

static func center(layout: Dictionary, name: String, screen: Vector2) -> Vector2:
	var e := entry(layout, name)
	return Vector2(float(e[0]) * screen.x, float(e[1]) * screen.y)

static func scale_of(layout: Dictionary, name: String) -> float:
	return clampf(float(entry(layout, name)[2]), MIN_SCALE, MAX_SCALE)

static func size_of(layout: Dictionary, name: String) -> Vector2:
	return (ELEMENTS[name][1] as Vector2) * scale_of(layout, name)

static func rect(layout: Dictionary, name: String, screen: Vector2) -> Rect2:
	var sz := size_of(layout, name)
	return Rect2(center(layout, name, screen) - sz / 2.0, sz)

## Radius for round elements (buttons, sticks).
static func radius(layout: Dictionary, name: String) -> float:
	return size_of(layout, name).x / 2.0

## The pause button inside the status panel.
static func pause_rect(layout: Dictionary, screen: Vector2) -> Rect2:
	var r := rect(layout, "status", screen)
	var w := PAUSE_W * scale_of(layout, "status")
	return Rect2(r.end.x - w, r.position.y, w, r.size.y)
