class_name Stains
extends Node2D
## Blood, masks and swords that stay on the floor. Only redrawn when a new stain is added.

const MAX_STAINS := 160

var _stains: Array[Dictionary] = []
var _litter: Array[Dictionary] = []


func add(at: Vector2, dir: Vector2) -> void:
	for i in 5:
		var offset := dir * randf_range(0, 44) + Vector2(randf_range(-14, 14), randf_range(-9, 9))
		var spot := (at + offset).clamp(World.FIELD.position + Vector2(8, 24), World.FIELD.end - Vector2(8, 8))
		_stains.append({"pos": spot, "size": randf_range(3, 13) * (1.0 - i * 0.12)})
	while _stains.size() > MAX_STAINS:
		_stains.pop_front()
	queue_redraw()


func drop_mask(at: Vector2) -> void:
	_drop("mask", at)


func drop_sword(at: Vector2) -> void:
	_drop("sword", at)


func _drop(kind: String, at: Vector2) -> void:
	at = at.clamp(World.FIELD.position + Vector2(20, 30), World.FIELD.end - Vector2(20, 14))
	_litter.append({"kind": kind, "pos": at, "angle": randf() * TAU})
	if _litter.size() > 60:
		_litter.pop_front()
	queue_redraw()


func clear() -> void:
	_stains.clear()
	_litter.clear()
	queue_redraw()


func _draw() -> void:
	for stain in _stains:
		Ink.ellipse(self, stain.pos, Vector2(stain.size, stain.size * 0.55), Color(0.42, 0.07, 0.08, 0.6), 12)
	for item in _litter:
		draw_set_transform(item.pos, item.angle, Vector2(1.0, 0.75))
		if item.kind == "sword":
			Ink.sword(self, Vector2(-18, 0), 0.0, 40.0, Color("77737c"))
		else:
			# Half a mask, cracked down the middle.
			Ink.shape(self, PackedVector2Array([Vector2(-10, -8), Vector2(1, -11), Vector2(-2, -4), Vector2(3, 0),
				Vector2(-1, 5), Vector2(1, 11), Vector2(-8, 5)]), Color("9c927f"), 2.0)
			Ink.dot(self, Vector2(-5, -1), 2.4, Game.INK)
	draw_set_transform(Vector2.ZERO)
