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
