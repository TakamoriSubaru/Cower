class_name Arena
extends Node2D
## The hall: floor, walls and gates. Drawn once, then cached by the engine.


## Where the wall torches hang. torches.gd animates the flames.
static func torches() -> Array[Vector2]:
	return [Vector2(165, 108), Vector2(413, 108), Vector2(867, 108), Vector2(1115, 108)]


func _draw() -> void:
	_draw_floor()
	_draw_seal()
	_draw_back_wall()
	for gate in World.GATES:
		_draw_gate(gate)


func _draw_floor() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	draw_rect(Rect2(-60, -60, 1400, 840), Game.INK)
	draw_rect(World.FIELD, Game.FLOOR.darkened(0.4))
	var tile := Vector2(74, 53)
	for y in 10:
		for x in 16:
			var rect := Rect2(World.FIELD.position + Vector2(x, y) * tile, tile).grow(-1.0)
			var shade := rng.randf()
			draw_rect(rect, Game.FLOOR.darkened(0.12).lerp(Game.FLOOR.lightened(0.03), shade))
			if rng.randf() < 0.12:
				var a := rect.position + Vector2(rng.randf_range(20, 50), 4)
				var b := a + Vector2(rng.randf_range(-12, 12), rng.randf_range(14, 26))
				var c := b + Vector2(rng.randf_range(-8, 8), rng.randf_range(8, 16))
				draw_polyline(PackedVector2Array([a, b, c]), Color(Game.INK, 0.6), 1.5, true)


func _draw_seal() -> void:
	var center := World.FIELD.get_center()
	for radius: float in [232.0, 222.0, 150.0, 62.0]:
		draw_arc(center, radius, 0, TAU, 96, Color(Game.GOLD, 0.28), 2.0, true)
	for i in 24:
		var dir := Vector2.from_angle(TAU * i / 24.0)
		draw_line(center + dir * (150.0 if i % 2 else 62.0), center + dir * 222.0, Color(Game.GOLD, 0.14), 1.5, true)
	for i in 8:
		var dir := Vector2.from_angle(TAU * i / 8.0)
		var side := dir.orthogonal() * 13.0
		draw_colored_polygon(PackedVector2Array([center + dir * 62, center + dir * 105 + side,
			center + dir * 148, center + dir * 105 - side]), Color(Game.GOLD, 0.12))


func _draw_back_wall() -> void:
	var top := World.FIELD.position.y
	draw_rect(Rect2(0, 0, 1280, top), Color("191314"))
	for x in range(20, 1280, 124):
		if absf(x + 21 - World.GATES[0].x) < 95:
			continue
		draw_rect(Rect2(x, 0, 42, top), Color("2a2021"))
		draw_rect(Rect2(x, 0, 7, top), Color("35292a"))
		draw_rect(Rect2(x - 5, top - 13, 52, 13), Color("3a2d2c"))
	for torch in torches():
		draw_line(torch + Vector2(0, 4), torch + Vector2(0, 24), Game.INK, 7.0)
		draw_line(torch + Vector2(0, 4), torch + Vector2(0, 24), Game.GOLD.darkened(0.4), 4.0)
	draw_rect(Rect2(World.FIELD.position.x, top, World.FIELD.size.x, 16), Color(0, 0, 0, 0.35))
	draw_rect(World.FIELD, Color("5b4630"), false, 3.0)


func _draw_gate(gate: Vector2) -> void:
	var inward := Vector2.UP
	if gate.x < World.FIELD.position.x:
		inward = Vector2.RIGHT
	elif gate.x > World.FIELD.end.x:
		inward = Vector2.LEFT
	elif gate.y < World.FIELD.position.y:
		inward = Vector2.DOWN
	var along := inward.orthogonal() * World.GATE_HALF_WIDTH
	var edge := gate + inward * World.GATE_DEPTH
	draw_colored_polygon(PackedVector2Array([edge - along, edge + along,
		edge + along - inward * 120, edge - along - inward * 120]), Color("0a0708"))
	# Light spilling in from outside.
	for i in 5:
		var reach := 18.0 + i * 16.0
		var wide := along * (1.0 + i * 0.09)
		draw_colored_polygon(PackedVector2Array([edge - along, edge + along,
			edge + wide + inward * reach, edge - wide + inward * reach]), Color(Game.GOLD, 0.022))
	for side: float in [-1.0, 1.0]:
		draw_line(edge + along * side, edge + along * side - inward * 60, Game.GOLD.darkened(0.35), 6.0, true)
		Ink.dot(self, edge + along * side, 7.0, Game.GOLD.darkened(0.15))
