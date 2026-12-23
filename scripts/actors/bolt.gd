class_name Bolt
extends Node2D
## An arrow. The player can slash it back at the archers.
## Pooled by World: launch() takes it out of the pool, retire() puts it back.

const SPEED := 430.0

var world: World
var direction := Vector2.RIGHT
var deflected := false
var shooter := "" ## Translation key of whoever shot it.


func launch(at: Vector2, dir: Vector2, by: String) -> void:
	shooter = by
	position = at
	direction = dir
	deflected = false
	show()
	set_physics_process(true)
	queue_redraw()


func retire() -> void:
	hide()
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	position += direction * SPEED * (1.7 if deflected else 1.0) * delta
	if not World.FIELD.grow(12).has_point(position):
		retire()
		return
	if deflected:
		for enemy in world.enemies():
			if enemy.global_position.distance_to(position) < 26.0 * enemy.stats.size:
				enemy.take_hit(2, direction, 260.0)
				world.frighten_near(position, 120.0, 0.12)
				retire()
				return
	elif world.player.global_position.distance_to(position) < 19.0:
		if world.player.hurt(position - direction * 20.0, 260.0, shooter):
			retire()


func deflect(new_direction: Vector2) -> void:
	deflected = true
	direction = new_direction
	queue_redraw()


func _draw() -> void:
	var color := Game.GOLD if deflected else Game.BONE
	Ink.ellipse(self, Vector2(0, 2), Vector2(9, 4), Color(0, 0, 0, 0.35))
	var up := Vector2(0, -24)
	draw_line(up - direction * 38.0, up - direction * 16.0, Color(color, 0.25), 3.0, true)
	draw_line(up - direction * 16.0, up + direction * 12.0, Game.INK, 6.0, true)
	draw_line(up - direction * 15.0, up + direction * 11.0, color, 3.0, true)
	Ink.dot(self, up + direction * 12.0, 3.5, Game.GOLD if deflected else Game.BLOOD)
