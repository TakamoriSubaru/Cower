class_name PlayerInput
extends RefCounted
## Reads the keyboard and mouse. Kept apart from Player so that something else
## (a test bot, a replay, a gamepad) can drive the character instead.


func move() -> Vector2:
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")


func aim(player: Node2D) -> Vector2:
	return (player.get_global_mouse_position() - player.global_position - Vector2(0, -24)).normalized()


func slash() -> bool:
	return Input.is_action_pressed("slash")


func dash() -> bool:
	return Input.is_action_just_pressed("dash")


func roar() -> bool:
	return Input.is_action_just_pressed("roar")
