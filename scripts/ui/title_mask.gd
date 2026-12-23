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
	draw_arc(center, 214.0, 0, TAU, 96, Color(Game.GOLD, 0.25), 1.5, true)
	for i in 48:
		var dir := Vector2.from_angle(TAU * i / 48.0)
		draw_line(center + dir * 220.0, center + dir * (232.0 if i % 4 == 0 else 226.0), Color(Game.GOLD, 0.4), 1.5, true)
	draw_arc(center, 200.0, 0, TAU, 96, Color(0, 0, 0, 0.6), 12.0, true)
	draw_arc(center, 200.0, -PI / 2, -PI / 2 + TAU * _nerve / 100.0, 96, Game.nerve_color(_nerve), 8.0, true)
	Ink.portrait(self, center, 1.0, _nerve, (get_global_mouse_position() - global_position - center).limit_length(7.0))
