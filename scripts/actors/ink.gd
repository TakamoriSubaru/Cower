class_name Ink
extends RefCounted
## Drawing helpers. All art in the game is drawn in code with these.

const FIGURE_SCALE := 1.42 ## How large the characters are drawn.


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


## Filled shape lit from the upper left, with a dark outline.
static func lit_shape(c: CanvasItem, points: PackedVector2Array, color: Color, outline := 2.5, depth := 0.45) -> void:
	if Geometry2D.triangulate_polygon(points).is_empty():
		# Fast movement can fold a shape over itself. Use its outer edge instead.
		points = Geometry2D.convex_hull(points)
		points.remove_at(points.size() - 1)
		if points.size() < 3:
			return
	var low := points[0]
	var high := points[0]
	for p in points:
		low = low.min(p)
		high = high.max(p)
	var size := (high - low).max(Vector2.ONE)
	var colors := PackedColorArray()
	for p in points:
		var t := ((p.x - low.x) / size.x * 0.4 + (p.y - low.y) / size.y * 0.6)
		colors.append(color.lightened(0.24 * (1.0 - t)).darkened(depth * t))
	c.draw_polygon(points, colors)
	var closed := points.duplicate()
	closed.append(points[0])
	c.draw_polyline(closed, Game.INK, outline, true)


static func shadow(c: CanvasItem, width: float) -> void:
	for i in 3:
		ellipse(c, Vector2(3, 2), Vector2(width * (1.25 - i * 0.2), width * (0.55 - i * 0.09)), Color(0, 0, 0, 0.2))


## Boots, robe, belt and shoulder cape. `sway` moves the hem, `phase` is the walk cycle.
static func robe(c: CanvasItem, sway: float, phase: float, color: Color, trim: Color, tunic: Color) -> void:
	sway = clampf(sway, -7.0, 7.0)
	var step := sin(phase * 0.5) * 3.0
	for side: float in [-1.0, 1.0]:
		ellipse(c, Vector2(side * 6.0 + 1.0, 1.0 + side * step * 0.5), Vector2(5.5, 3.2), Game.INK, 12)
	# Robe with a ragged hem.
	var points := PackedVector2Array([Vector2(-7, -32), Vector2(7, -32), Vector2(12, -15)])
	var hem := PackedVector2Array()
	for i in 9:
		var x := lerpf(16.0, -16.0, i / 8.0)
		hem.append(Vector2(x + sway, sin(phase + i * 1.7) * 1.8 + (2.5 if i % 2 == 0 else -2.0)))
	points.append_array(hem)
	points.append(Vector2(-12, -15))
	lit_shape(c, points, color)
	# Open front showing the tunic.
	c.draw_colored_polygon(PackedVector2Array([Vector2(-2.5, -28), Vector2(3.5, -28), Vector2(6.5 + sway * 0.7, -1), Vector2(-4.5 + sway * 0.7, -1)]), tunic.darkened(0.25))
	c.draw_line(Vector2(3.5, -28), Vector2(6.5 + sway * 0.7, -1), Color(trim, 0.85), 1.6, true)
	c.draw_line(Vector2(-2.5, -28), Vector2(-4.5 + sway * 0.7, -1), Color(trim, 0.85), 1.6, true)
	# Folds.
	for fold: Vector2 in [Vector2(-7, -11), Vector2(9, 11)]:
		c.draw_colored_polygon(PackedVector2Array([Vector2(fold.x * 0.75, -22), Vector2(fold.y + 1.6 + sway, 0), Vector2(fold.y - 1.6 + sway, 0)]), Color(0, 0, 0, 0.28))
	var border := PackedVector2Array()
	for p in hem:
		border.append(p + Vector2(0, -3))
	c.draw_polyline(border, Color(trim, 0.7), 1.4, true)
	# Belt.
	c.draw_line(Vector2(-10.5, -15), Vector2(11, -15), Game.INK, 4.2, true)
	c.draw_line(Vector2(-10, -15), Vector2(10.5, -15), Color("5a3d28"), 2.4, true)
	dot(c, Vector2(1, -15), 2.2, trim)
	# Shoulder cape, and light catching its edge.
	lit_shape(c, PackedVector2Array([Vector2(-7, -34), Vector2(7, -34), Vector2(14, -23), Vector2(9, -18.5), Vector2(4, -21),
		Vector2(0, -18), Vector2(-4, -21), Vector2(-9, -18.5), Vector2(-14, -23)]), color.lightened(0.1), 2.0, 0.3)
	c.draw_polyline(PackedVector2Array([Vector2(-7, -33), Vector2(-13, -23.5), Vector2(-14.5 + sway * 0.8, -4)]), Color(1.0, 0.86, 0.66, 0.5), 1.3, true)


## Pointed hood with a shaded opening that follows `look`.
static func hood(c: CanvasItem, color: Color, look: Vector2, show_face: bool) -> void:
	var tip := Vector2(-look.x * 1.6, 0)
	lit_shape(c, PackedVector2Array([Vector2(-11, -26), Vector2(-14.5, -34), Vector2(-14, -43), Vector2(-9.5, -51), Vector2(-3, -55) + tip,
		Vector2(1, -57) + tip * 1.5, Vector2(5, -54) + tip, Vector2(10.5, -50), Vector2(14.5, -42), Vector2(14.5, -34), Vector2(11, -26), Vector2(0, -23.5)]), color, 2.5, 0.35)
	c.draw_polyline(PackedVector2Array([Vector2(-13, -35), Vector2(-12.7, -43), Vector2(-8.5, -50), Vector2(-2.5, -53.5) + tip]), Color(1.0, 0.86, 0.66, 0.5), 1.3, true)
	if show_face:
		ellipse(c, Vector2(0, -37.5) + look * 0.75, Vector2(10.5, 12.0), Game.INK, 20)
	else:
		c.draw_line(Vector2(0, -54), Vector2(look.x * 0.5, -28), Color(0, 0, 0, 0.3), 1.8, true)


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
	c.draw_colored_polygon(PackedVector2Array([hand + dir * 2.0, hand + dir * length * 0.96, hand + dir * length * 0.85 - side * width * 0.4,
		hand - side * width * 0.42 + dir * 2.0]), color.darkened(0.38))
	c.draw_line(hand - dir * 9.0, hand, Game.INK, 5.0, true)
	c.draw_line(hand - dir * 8.0, hand, Color("5a3d28"), 2.6, true)
	c.draw_line(hand + side * width * 1.5, hand - side * width * 1.5, Game.INK, 5.0, true)
	c.draw_line(hand + side * width * 1.4, hand - side * width * 1.4, Game.GOLD, 2.6, true)
	dot(c, hand - dir * 9.0, 2.2, Game.GOLD)
	dot(c, hand - dir * 3.5, 3.6, Color("241c22"))


## Panel with cut corners, used by every menu.
static func plate(c: CanvasItem, rect: Rect2, fill: Color, edge: Color, cut := 12.0, width := 1.5) -> void:
	var a := rect.position
	var b := rect.end
	var points := PackedVector2Array([Vector2(a.x + cut, a.y), Vector2(b.x - cut, a.y), Vector2(b.x, a.y + cut),
		Vector2(b.x, b.y - cut), Vector2(b.x - cut, b.y), Vector2(a.x + cut, b.y), Vector2(a.x, b.y - cut), Vector2(a.x, a.y + cut)])
	c.draw_colored_polygon(points, fill)
	points.append(points[0])
	c.draw_polyline(points, edge, width, true)


static func diamond(c: CanvasItem, at: Vector2, radius: float, color: Color, outline := 2.5) -> void:
	shape(c, PackedVector2Array([at + Vector2(0, -radius), at + Vector2(radius * 0.75, 0),
		at + Vector2(0, radius), at + Vector2(-radius * 0.75, 0)]), color, outline)


## Two fading lines with a diamond between them.
static func divider(c: CanvasItem, at: Vector2, half_width: float, color: Color) -> void:
	for side: float in [-1.0, 1.0]:
		c.draw_polyline_colors(PackedVector2Array([at + Vector2(side * 14, 0), at + Vector2(side * half_width, 0)]),
			PackedColorArray([color, Color(color, 0.0)]), 1.5, true)
	diamond(c, at, 6.0, color, 1.0)


## Large hooded face. `k` scales it; nerve (0..100) sets the expression.
static func portrait(c: CanvasItem, center: Vector2, k: float, nerve: float, look := Vector2.ZERO, hood := Color("241d28")) -> void:
	var fear := clampf((55.0 - nerve) / 40.0, 0.0, 1.0)
	var rage := clampf((nerve - 62.0) / 20.0, 0.0, 1.0)
	var tint := Game.nerve_color(nerve)
	center += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * fear * 3.0 * k
	shape(c, _curve(center, k, [Vector2(0, -170), Vector2(112, -96), Vector2(128, 30), Vector2(98, 140),
		Vector2(0, 172), Vector2(-98, 140), Vector2(-128, 30), Vector2(-112, -96)]), hood, 6.0 * k)
	shape(c, _curve(center, k, [Vector2(0, -112), Vector2(66, -94), Vector2(88, -40), Vector2(72, 44),
		Vector2(36, 104), Vector2(0, 128), Vector2(-36, 104), Vector2(-72, 44), Vector2(-88, -40), Vector2(-66, -94)]),
		Game.BONE.lerp(tint, 0.3), 5.0 * k)
	c.draw_colored_polygon(PackedVector2Array([center + Vector2(12, -108) * k, center + Vector2(62, -92) * k, center + Vector2(84, -38) * k,
		center + Vector2(68, 44) * k, center + Vector2(34, 100) * k, center + Vector2(4, 122) * k, center + Vector2(16, 30) * k]), Color(0.12, 0.05, 0.09, 0.24))
	for side: float in [-1.0, 1.0]:
		c.draw_polyline(PackedVector2Array([center + Vector2(side * 70, 22) * k, center + Vector2(side * 44, 42) * k, center + Vector2(side * 36, 62) * k]), Color(0.12, 0.05, 0.09, 0.3), 4.0 * k, true)
	c.draw_polyline(PackedVector2Array([center + Vector2(4, -14) * k, center + Vector2(13, 36) * k, center + Vector2(-2, 42) * k]), Color(0.12, 0.05, 0.09, 0.4), 4.0 * k, true)
	c.draw_polyline(PackedVector2Array([center + Vector2(-80, -36) * k, center + Vector2(-60, -88) * k, center + Vector2(-8, -105) * k]), Color(1, 1, 1, 0.4), 4.0 * k, true)
	c.draw_polyline(PackedVector2Array([center + Vector2(30, -108) * k, center + Vector2(14, -78) * k,
		center + Vector2(34, -56) * k, center + Vector2(24, -36) * k]), Color(Game.INK, 0.8), 3.0 * k, true)
	for side: float in [-1.0, 1.0]:
		var eye := center + Vector2(side * 36.0, -8.0) * k
		ellipse(c, eye, Vector2(lerpf(20.0, 25.0, fear), lerpf(13.0, 28.0, fear) - 3.0 * rage) * k, Game.INK, 28)
		dot(c, eye + look * k, lerpf(5.0, 3.5, fear) * k, tint.lightened(0.3))
		var inner := eye + Vector2(-side * 25.0, -24.0 + 20.0 * rage - 22.0 * fear) * k
		var outer := eye + Vector2(side * 28.0, -26.0 - 8.0 * rage + 4.0 * fear) * k
		c.draw_line(inner, outer, Game.INK, 9.0 * k, true)
	ellipse(c, center + Vector2(0, 74) * k, Vector2(lerpf(26.0, 13.0, fear), lerpf(3.0, 19.0, fear)) * k, Game.INK, 24)


## What a boss wears. Same units as portrait().
static func headgear(c: CanvasItem, center: Vector2, k: float, gear: EnemyStats.Gear) -> void:
	match gear:
		EnemyStats.Gear.HORNS:
			for side: float in [-1.0, 1.0]:
				shape(c, PackedVector2Array([center + Vector2(side * 70, -110) * k, center + Vector2(side * 205, -245) * k,
					center + Vector2(side * 128, -42) * k]), Game.GOLD, maxf(5.0 * k, 2.0))
		EnemyStats.Gear.STAFF:
			shape(c, PackedVector2Array([center + Vector2(-92, -118) * k, center + Vector2(-104, -215) * k, center + Vector2(0, -320) * k,
				center + Vector2(104, -215) * k, center + Vector2(92, -118) * k]), Game.BONE, maxf(5.0 * k, 2.0))
			# A single staring eye.
			ellipse(c, center + Vector2(0, -200) * k, Vector2(62, 34) * k, Game.BLOOD, 20)
			dot(c, center + Vector2(0, -200) * k, 17.0 * k, Game.INK)
		EnemyStats.Gear.AXE:
			shape(c, PackedVector2Array([center + Vector2(-122, -70) * k, center + Vector2(-60, -165) * k, center + Vector2(0, -225) * k,
				center + Vector2(60, -165) * k, center + Vector2(122, -70) * k, center + Vector2(0, -98) * k]), Color("151217"), maxf(5.0 * k, 2.0))


## Smooth closed outline through the given points.
static func _curve(center: Vector2, k: float, points: Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	var count := points.size()
	for i in count:
		var p: Vector2 = points[i]
		for step in 6:
			result.append(center + p.cubic_interpolate(points[(i + 1) % count], points[i - 1], points[(i + 2) % count], step / 6.0) * k)
	return result
