class_name Arena
extends Node2D
## The painted hall, plus the few things on its walls that move.
## The paintings are made by tools/paint_hall.py.

const HALL := preload("res://assets/art/hall.png")
const CANDLES: Array[Vector2] = [Vector2(66, 172), Vector2(1216, 172), Vector2(70, 664), Vector2(1212, 664), Vector2(560, 672), Vector2(720, 672)]
const BANNERS: Array[float] = [228.0, 350.0, 474.0, 806.0, 930.0, 1052.0]

var _time := 0.0


## Where the wall torches hang. torches.gd animates the flames.
static func torches() -> Array[Vector2]:
	return [Vector2(166, 112), Vector2(414, 112), Vector2(868, 112), Vector2(1116, 112)]


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-60, -60, 1400, 840), Game.INK)
	draw_texture_rect(HALL, Rect2(0, 0, 1280, 720), false)
	for x in BANNERS:
		_draw_banner(x)
	for torch in torches():
		Ink.lit_shape(self, PackedVector2Array([torch + Vector2(-7, 2), torch + Vector2(7, 2), torch + Vector2(4, 10), torch + Vector2(1.5, 24),
			torch + Vector2(-1.5, 24), torch + Vector2(-4, 10)]), Game.GOLD.darkened(0.35), 2.0)
	for candle in CANDLES:
		for i in 3:
			var at := candle + Vector2((i - 1) * 8.0, [2.0, 5.0, 0.0][i])
			var height: float = [9.0, 6.0, 12.0][i]
			draw_line(at, at - Vector2(0, height), Game.INK, 7.0)
			draw_line(at, at - Vector2(0, height), Color("cdbb98"), 4.5)
			draw_line(at + Vector2(1.4, 0), at + Vector2(1.4, -height), Color("8d7c62"), 1.6)


func _draw_banner(x: float) -> void:
	var top := 84.0
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in 6:
		var t := i / 5.0
		var wave := sin(_time * 1.6 + x + t * 2.4) * 2.2 * t
		left.append(Vector2(x - 15 + wave, top + 48 * t))
		right.append(Vector2(x + 15 + wave, top + 48 * t))
	var points := left.duplicate()
	points.append(Vector2((left[5].x + right[5].x) / 2.0, top + 60))
	right.reverse()
	points.append_array(right)
	Ink.lit_shape(self, points, Color("5d1a20"), 2.0, 0.5)
	var center := Vector2(x + sin(_time * 1.6 + x + 1.2), top + 26)
	Ink.ellipse(self, center, Vector2(6.0, 8.5), Game.GOLD.darkened(0.3), 16)
	for side: float in [-1.0, 1.0]:
		Ink.dot(self, center + Vector2(side * 2.5, -1), 1.4, Color("3a0f13"))
