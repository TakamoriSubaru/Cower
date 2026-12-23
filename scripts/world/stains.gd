class_name Stains
extends Node2D
## Blood that stays on the floor. Only redrawn when a new stain is added.

const MAX_STAINS := 160

var _stains: Array[Dictionary] = []


func add(at: Vector2, dir: Vector2) -> void:
	for i in 5:
		var offset := dir * randf_range(0, 44) + Vector2(randf_range(-14, 14), randf_range(-9, 9))
		var spot := (at + offset).clamp(World.FIELD.position + Vector2(8, 24), World.FIELD.end - Vector2(8, 8))
		_stains.append({"pos": spot, "size": randf_range(3, 13) * (1.0 - i * 0.12)})
	while _stains.size() > MAX_STAINS:
		_stains.pop_front()
	queue_redraw()


func clear() -> void:
	_stains.clear()
	queue_redraw()


func _draw() -> void:
	for stain in _stains:
		Ink.ellipse(self, stain.pos, Vector2(stain.size, stain.size * 0.55), Color(0.42, 0.07, 0.08, 0.6), 12)
