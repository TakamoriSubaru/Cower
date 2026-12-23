extends Control
## The crowd behind the menus. Three painted rows drift against each other,
## and follow the cursor a little.

const BACK := preload("res://assets/art/title_back.png")
const ROWS := [preload("res://assets/art/title_far.png"), preload("res://assets/art/title_mid.png"), preload("res://assets/art/title_near.png")]
const DEPTH := [6.0, 14.0, 30.0]

## 0 on the title screen, 1 behind the other menus.
var dim := 0.0

var _time := 0.0
var _drift := 0.0
var _shown_dim := 0.0


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	_shown_dim = move_toward(_shown_dim, dim, delta * 4.0)
	_drift = lerpf(_drift, (get_global_mouse_position().x - 640.0) / 640.0, minf(1.0, 2.0 * delta))
	queue_redraw()


func _draw() -> void:
	draw_texture_rect(BACK, Rect2(-12 - _drift * 3.0, -8, 1304, 736), false)
	for i in 3:
		var sway: float = sin(_time * 0.45 + i * 1.7) * DEPTH[i] * 0.25
		var bob := sin(_time * 0.9 + i * 2.1) * (1.0 + i)
		draw_texture_rect(ROWS[i], Rect2(-66.0 - clampf(_drift, -1.0, 1.0) * DEPTH[i] + sway, bob + [0.0, 0.0, 46.0][i], 1413.0, 724.0), false)
	# Keep the menu side dark enough to read.
	var shade := Color(0.03, 0.022, 0.026)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(760, 0), Vector2(760, 720), Vector2(0, 720)]),
		PackedColorArray([Color(shade, 0.93), Color(shade, 0.0), Color(shade, 0.0), Color(shade, 0.93)]))
	draw_rect(Rect2(0, 0, 1280, 720), Color(shade, 0.82 * _shown_dim))
