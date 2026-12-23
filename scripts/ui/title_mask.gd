extends Control
## The mask on the title screen. It loses its nerve as the cursor gets closer.

var _nerve := 80.0


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var distance := (get_global_mouse_position() - global_position - size / 2.0).length()
	_nerve = lerpf(_nerve, clampf((distance - 90.0) / 4.2, 5.0, 95.0), minf(1.0, 4.0 * delta))
	queue_redraw()


func _draw() -> void:
	var center := size / 2.0
	var look := (get_global_mouse_position() - global_position - center).limit_length(7.0)
	# One of the crowd has stepped forward.
	var breath := sin(Time.get_ticks_msec() * 0.0016) * 3.0
	var cloth := Color("1d171d")
	Ink.lit_shape(self, PackedVector2Array([center + Vector2(-96, 96 + breath), center + Vector2(96, 96 + breath), center + Vector2(196, 176 + breath), center + Vector2(262, 480),
		center + Vector2(-262, 480), center + Vector2(-196, 176 + breath)]), cloth.darkened(0.25), 6.0, 0.8)
	for x: float in [-110.0, -48.0, 40.0, 118.0]:
		draw_line(center + Vector2(x * 0.7, 160), center + Vector2(x * 1.5, 480), Color(0, 0, 0, 0.35), 7.0, true)
	Ink.portrait(self, center, 1.0, _nerve, look, cloth.lightened(0.1))
	draw_polyline(PackedVector2Array([center + Vector2(-124, 20), center + Vector2(-110, -94), center + Vector2(-62, -142), center + Vector2(-6, -166)]), Color(0.75, 0.42, 0.38, 0.65), 3.0, true)
