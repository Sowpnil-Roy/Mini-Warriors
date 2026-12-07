extends Node2D
## A node that draws using a callback. animate = redraw every frame.

var draw_cb: Callable
var animate := false

func _process(_delta: float) -> void:
	if animate:
		queue_redraw()

func _draw() -> void:
	if draw_cb.is_valid():
		draw_cb.call(self)
