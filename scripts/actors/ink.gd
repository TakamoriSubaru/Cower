class_name Ink
extends RefCounted
## Drawing helpers. All art in the game is drawn in code with these.

const FIGURE_SCALE := 1.35 ## How large the characters are drawn.


static func ellipse(c: CanvasItem, center: Vector2, radius: Vector2, color: Color, steps := 24) -> void:
	var points := PackedVector2Array()
	for i in steps:
		var a := TAU * i / steps
		points.append(center + Vector2(cos(a) * radius.x, sin(a) * radius.y))
	c.draw_colored_polygon(points, color)


static func dot(c: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	c.draw_circle(center, radius, color, true, -1.0, true)


## Filled shape with a dark outline.
static func shape(c: CanvasItem, points: PackedVector2Array, color: Color, outline := 3.0) -> void:
	c.draw_colored_polygon(points, color)
	var closed := points.duplicate()
	closed.append(points[0])
	c.draw_polyline(closed, Game.INK, outline, true)


## A cloak seen from slightly above; `sway` moves the hem.
static func cloak(c: CanvasItem, width: float, height: float, sway: float, phase: float, color: Color) -> void:
	sway = clampf(sway, -7.0, 7.0)
	var points := PackedVector2Array()
	points.append(Vector2(-width * 0.42, -height))
	points.append(Vector2(width * 0.42, -height))
	points.append(Vector2(width * 0.78, -height * 0.45))
	for i in 7:
		var x := lerpf(width, -width, i / 6.0)
		var hem := sin(phase + i * 1.9) * 2.5 + (3.0 if i % 2 == 0 else -2.0)
		points.append(Vector2(x + sway, hem))
	points.append(Vector2(-width * 0.78, -height * 0.45))
	shape(c, points, color)
	# Fold lines give the cloth some depth.
	var dark := color.darkened(0.35)
	c.draw_line(Vector2(-width * 0.2, -height * 0.7), Vector2(-width * 0.42 + sway, -3), dark, 2.5, true)
	c.draw_line(Vector2(width * 0.25, -height * 0.7), Vector2(width * 0.5 + sway, -3), dark, 2.5, true)


## Crescent used by sword swings.
static func crescent(c: CanvasItem, angle: float, spread: float, inner: float, outer: float, color: Color, origin := Vector2.ZERO) -> void:
	var points := PackedVector2Array()
	var steps := 18
	for i in steps + 1:
		points.append(origin + Vector2.from_angle(angle - spread + 2.0 * spread * i / steps) * outer)
	for i in range(steps - 1, 0, -1):
		var t := float(i) / steps
		var r := lerpf(outer, inner, sin(t * PI))
		points.append(origin + Vector2.from_angle(angle - spread + 2.0 * spread * t) * r)
	c.draw_colored_polygon(points, color)


## Pie slice used by attack warnings.
static func wedge(c: CanvasItem, angle: float, spread: float, radius: float, color: Color) -> void:
	var points := PackedVector2Array([Vector2.ZERO])
	for i in 19:
		points.append(Vector2.from_angle(angle - spread + 2.0 * spread * i / 18.0) * radius)
	c.draw_colored_polygon(points, color)


static func sword(c: CanvasItem, hand: Vector2, angle: float, length: float, color: Color, width := 5.0) -> void:
	var dir := Vector2.from_angle(angle)
	var side := dir.orthogonal()
	shape(c, PackedVector2Array([
		hand + side * width * 0.5, hand + dir * length * 0.85 + side * width * 0.45,
		hand + dir * length, hand + dir * length * 0.85 - side * width * 0.45,
		hand - side * width * 0.5]), color, 2.0)
	c.draw_line(hand + side * width * 1.5, hand - side * width * 1.5, Game.GOLD, 3.0, true)
	c.draw_line(hand, hand - dir * 9.0, Game.INK, 4.0, true)
