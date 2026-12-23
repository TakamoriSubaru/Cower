class_name Fx
extends Node2D
## Short-lived particles, rings and floating words.

const MAX_PARTICLES := 350
const FONT := preload("res://assets/fonts/spectral.woff2")

var _bits: Array[Dictionary] = []
var _words: Array[Dictionary] = []
var _rings: Array[Dictionary] = []


## Pass Vector2.ZERO as `dir` to burst in every direction.
func burst(at: Vector2, dir: Vector2, count: int, color: Color, speed := 260.0) -> void:
	for i in count:
		if _bits.size() >= MAX_PARTICLES:
			return
		var angle := dir.angle() + randf_range(-0.9, 0.9) if dir != Vector2.ZERO else randf() * TAU
		_bits.append({"pos": at + Vector2(0, -26), "vel": Vector2.from_angle(angle) * speed * randf_range(0.3, 1.2),
			"life": randf_range(0.25, 0.6), "size": randf_range(2.0, 5.0), "color": color})


func ring(at: Vector2, radius: float, color: Color, time := 0.45) -> void:
	_rings.append({"pos": at, "radius": radius, "color": color, "life": time, "time": time})


func word(at: Vector2, text: String, color: Color, size := 20) -> void:
	_words.append({"pos": at + Vector2(randf_range(-8, 8), -84), "text": text, "color": color, "life": 1.0, "size": size})


func clear() -> void:
	_bits.clear()
	_words.clear()
	_rings.clear()


func _process(delta: float) -> void:
	for bit in _bits:
		bit.pos += bit.vel * delta
		bit.vel *= exp(-5.0 * delta)
		bit.life -= delta
	for w in _words:
		w.pos.y -= 34.0 * delta
		w.life -= delta
	for r in _rings:
		r.life -= delta
	_bits = _bits.filter(_alive)
	_words = _words.filter(_alive)
	_rings = _rings.filter(_alive)
	queue_redraw()


func _alive(item: Dictionary) -> bool:
	return item.life > 0.0


func _draw() -> void:
	for r in _rings:
		var t: float = 1.0 - r.life / r.time
		draw_arc(r.pos, r.radius * ease(t, 0.35), 0, TAU, 64, Color(r.color, 1.0 - t), 10.0 * (1.0 - t) + 1.0, true)
	for bit in _bits:
		draw_circle(bit.pos, bit.size * minf(1.0, bit.life * 4.0), bit.color)
	for w in _words:
		var width := FONT.get_string_size(w.text, HORIZONTAL_ALIGNMENT_LEFT, -1, w.size).x
		var at: Vector2 = w.pos - Vector2(width / 2.0, 0)
		var alpha := minf(1.0, w.life * 2.5)
		draw_string_outline(FONT, at, w.text, HORIZONTAL_ALIGNMENT_LEFT, -1, w.size, 7, Color(Game.INK, alpha))
		draw_string(FONT, at, w.text, HORIZONTAL_ALIGNMENT_LEFT, -1, w.size, Color(w.color, alpha))
