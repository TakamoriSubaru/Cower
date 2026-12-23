extends Control
## Results screen: average enemy nerve over the whole fight.

const BODY_FONT := preload("res://assets/fonts/spectral.woff2")

var values := PackedFloat32Array():
	set(new_values):
		values = _smooth(new_values)
		_shown = 0.0

var _shown := 0.0


func _process(delta: float) -> void:
	if is_visible_in_tree() and _shown < 1.0:
		_shown = minf(1.0, _shown + delta * 0.8)
		queue_redraw()


func _draw() -> void:
	var area := Rect2(0, 24, size.x, size.y - 24)
	draw_string(BODY_FONT, Vector2(0, 14), tr("GRAPH"), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(Game.BONE, 0.7))
	draw_rect(area, Color(0.08, 0.06, 0.062, 0.95))
	for level: float in [24.0, 47.0, 72.0]:
		var y := area.end.y - area.size.y * level / 100.0
		draw_dashed_line(Vector2(0, y), Vector2(size.x, y), Color(Game.BONE, 0.16), 1.0, 6.0)
	for i in 4:
		var middle: float = [86.0, 59.5, 35.5, 12.0][i]
		draw_string(BODY_FONT, Vector2(0, area.end.y - area.size.y * middle / 100.0 + 5), tr("MOOD_%d" % i),
			HORIZONTAL_ALIGNMENT_RIGHT, size.x - 8, 13, Color(Game.nerve_color(middle), 0.6))
	var count := int(values.size() * _shown)
	if count < 2:
		return
	var line := PackedVector2Array()
	var colors := PackedColorArray()
	for i in count:
		line.append(Vector2(8 + (size.x - 96) * i / (values.size() - 1.0), area.end.y - area.size.y * values[i] / 100.0))
		colors.append(Game.nerve_color(values[i]))
	draw_polyline_colors(line, colors, 2.5, true)
	Ink.dot(self, line[count - 1], 4.0, colors[count - 1])


func _smooth(raw: PackedFloat32Array) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	for i in raw.size():
		var from := maxi(0, i - 2)
		var to := mini(raw.size() - 1, i + 2)
		var total := 0.0
		for j in range(from, to + 1):
			total += raw[j]
		result.append(total / (to - from + 1))
	return result
