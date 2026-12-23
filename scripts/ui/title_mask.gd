extends Control
## The mask on the title screen. It loses its nerve as the cursor gets closer.

var _nerve := 80.0


func _process(delta: float) -> void:
	var distance := (get_global_mouse_position() - global_position - size / 2.0).length()
	_nerve = lerpf(_nerve, clampf((distance - 90.0) / 4.2, 5.0, 95.0), minf(1.0, 4.0 * delta))
	queue_redraw()


func _draw() -> void:
	var fear := clampf((55.0 - _nerve) / 40.0, 0.0, 1.0)
	var rage := clampf((_nerve - 62.0) / 20.0, 0.0, 1.0)
	var center := size / 2.0 + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * fear * 3.0
	var tint := Game.nerve_color(_nerve)
	draw_arc(size / 2.0, 196.0, 0, TAU, 96, Color(0, 0, 0, 0.6), 12.0, true)
	draw_arc(size / 2.0, 196.0, -PI / 2, -PI / 2 + TAU * _nerve / 100.0, 96, tint, 8.0, true)

	# Hood, then the mask itself.
	Ink.shape(self, _curve(center, [Vector2(0, -170), Vector2(112, -96), Vector2(128, 30), Vector2(98, 140),
		Vector2(0, 172), Vector2(-98, 140), Vector2(-128, 30), Vector2(-112, -96)]), Color("241d28"), 6.0)
	Ink.shape(self, _curve(center, [Vector2(0, -112), Vector2(66, -94), Vector2(88, -40), Vector2(72, 44),
		Vector2(36, 104), Vector2(0, 128), Vector2(-36, 104), Vector2(-72, 44), Vector2(-88, -40), Vector2(-66, -94)]),
		Game.BONE.lerp(tint, 0.3), 5.0)
	draw_polyline(PackedVector2Array([center + Vector2(30, -108), center + Vector2(14, -78), center + Vector2(34, -56),
		center + Vector2(24, -36)]), Color(Game.INK, 0.8), 3.0, true)

	var look := (get_global_mouse_position() - global_position - center).limit_length(7.0)
	for side: float in [-1.0, 1.0]:
		var eye := center + Vector2(side * 36.0, -8.0)
		Ink.ellipse(self, eye, Vector2(lerpf(20.0, 25.0, fear), lerpf(13.0, 28.0, fear) - 3.0 * rage), Game.INK, 32)
		Ink.dot(self, eye + look, lerpf(5.0, 3.5, fear), tint.lightened(0.3))
		var inner := eye + Vector2(-side * 25.0, -24.0 + 20.0 * rage - 22.0 * fear)
		var outer := eye + Vector2(side * 28.0, -26.0 - 8.0 * rage + 4.0 * fear)
		draw_line(inner, outer, Game.INK, 9.0, true)
	Ink.ellipse(self, center + Vector2(0, 74), Vector2(lerpf(26.0, 13.0, fear), lerpf(2.5, 19.0, fear)), Game.INK, 28)


## Smooth closed outline through the given points.
func _curve(center: Vector2, points: Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	var count := points.size()
	for i in count:
		for step in 6:
			var p: Vector2 = points[i]
			result.append(center + p.cubic_interpolate(points[(i + 1) % count], points[i - 1], points[(i + 2) % count], step / 6.0))
	return result
