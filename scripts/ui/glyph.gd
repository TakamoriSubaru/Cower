class_name Glyph
extends RefCounted
## Small line icons for abilities and boons, drawn inside a circle of radius `r`.


static func paint(c: CanvasItem, id: String, at: Vector2, r: float, color: Color) -> void:
	var w := maxf(r * 0.13, 1.6)
	match id:
		"DASH", "FEET":
			for i in 3:
				var x := (i - 1) * r * 0.45
				_line(c, at, [Vector2(x - r * 0.2, -r * 0.42), Vector2(x + r * 0.2, 0), Vector2(x - r * 0.2, r * 0.42)], w, Color(color, 0.4 + 0.3 * i))
		"ROAR", "LUNGS", "BREATH":
			Ink.dot(c, at + Vector2(-r * 0.45, 0), r * 0.17, color)
			for i in 3:
				c.draw_arc(at + Vector2(-r * 0.45, 0), r * (0.4 + 0.3 * i), -0.75, 0.75, 14, Color(color, 1.0 - 0.22 * i), w, true)
			if id == "BREATH":
				_line(c, at, [Vector2(-r * 0.7, r * 0.6), Vector2(r * 0.6, r * 0.6)], w, color)
		"MEMORY":
			_eye(c, at, r, w, color)
		"MERCIFUL":
			for i in 5:
				var a := -PI / 2 + (i - 2) * 0.36
				_line(c, at + Vector2(0, r * 0.3), [Vector2.ZERO, Vector2.from_angle(a) * r * (0.95 if i != 0 else 0.65)], w * 1.3, color)
			Ink.dot(c, at + Vector2(0, r * 0.38), r * 0.3, color)
		"HEAVY":
			for i in 3:
				var x := (i - 1) * r * 0.42
				_line(c, at, [Vector2(x + r * 0.22, -r * 0.62), Vector2(x - r * 0.22, r * 0.62)], w * (0.8 + i * 0.5), color)
		"COAT", "SIX":
			_line(c, at, [Vector2(-r * 0.55, -r * 0.55), Vector2(r * 0.55, -r * 0.55), Vector2(r * 0.5, r * 0.15),
				Vector2(0, r * 0.7), Vector2(-r * 0.5, r * 0.15), Vector2(-r * 0.55, -r * 0.55)], w, color)
			_line(c, at, [Vector2(0, -r * 0.28), Vector2(0, r * 0.28)], w, color)
			_line(c, at, [Vector2(-r * 0.26, 0), Vector2(r * 0.26, 0)], w, color)
		"GHOST":
			for i in 3:
				c.draw_arc(at + Vector2((i - 1) * r * 0.36, -r * 0.12), r * 0.32, PI, TAU, 12, Color(color, 0.35 + 0.32 * i), w, true)
				for side: float in [-1.0, 1.0]:
					_line(c, at + Vector2((i - 1) * r * 0.36, -r * 0.12), [Vector2(side * r * 0.32, 0), Vector2(side * r * 0.32, r * 0.65)], w, Color(color, 0.35 + 0.32 * i))
		"EXAMPLE":
			_line(c, at, [Vector2(0, -r * 0.7), Vector2(0, r * 0.55)], w * 1.4, color)
			_line(c, at, [Vector2(-r * 0.3, r * 0.22), Vector2(r * 0.3, r * 0.22)], w * 1.4, color)
			for side: float in [-1.0, 1.0]:
				c.draw_arc(at, r * 0.72, -0.6 if side > 0 else PI - 0.6, 0.6 if side > 0 else PI + 0.6, 10, Color(color, 0.7), w, true)
		"CORNER", "ONE":
			_line(c, at, [Vector2(0, -r * 0.7), Vector2(r * 0.48, r * 0.12), Vector2(r * 0.34, r * 0.52), Vector2(0, r * 0.68),
				Vector2(-r * 0.34, r * 0.52), Vector2(-r * 0.48, r * 0.12), Vector2(0, -r * 0.7)], w, color)
			_line(c, at, [Vector2(-r * 0.12, r * 0.0), Vector2(r * 0.1, r * 0.18), Vector2(-r * 0.06, r * 0.4)], w, color)


static func _line(c: CanvasItem, at: Vector2, points: Array, width: float, color: Color) -> void:
	var line := PackedVector2Array()
	for p: Vector2 in points:
		line.append(at + p)
	c.draw_polyline(line, color, width, true)


static func _eye(c: CanvasItem, at: Vector2, r: float, w: float, color: Color) -> void:
	var line := PackedVector2Array()
	for i in 25:
		var a := TAU * i / 24.0
		line.append(at + Vector2(cos(a) * r * 0.75, sin(a) * r * 0.42 * absf(sin(a)) ** 0.4))
	c.draw_polyline(line, color, w, true)
	Ink.dot(c, at, r * 0.2, color)
