class_name Tutorial
extends Node2D
## Teaches one thing at a time on the real arena, with the real enemies.
## Text for each step is T_<step> in locale/text.csv.

signal finished

const STEPS: Array[String] = ["MOVE", "SLASH", "GUARD", "DASH", "ARROW", "ROAR", "SPARE", "MIND", "DONE"]
const GOALS := {"MOVE": 3, "SLASH": 3, "GUARD": 1, "DASH": 2, "ARROW": 2, "ROAR": 1, "SPARE": 2, "MIND": 1, "DONE": 1}
const SPOTS: Array[Vector2] = [Vector2(300, 300), Vector2(980, 540), Vector2(640, 300)]

@export var world: World

var step := -1
var progress := 0
var praise := 0.0 ## Time left showing the tick before the next step.

var _base := 0
var _time := 0.0


func is_running() -> bool:
	return world.training and world.running and step >= 0


func step_id() -> String:
	return STEPS[step]


func begin() -> void:
	step = -1
	praise = 0.0
	_next()


func _physics_process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if not is_running():
		return
	if praise > 0.0:
		praise -= delta
		if praise <= 0.0:
			_next()
		return
	progress = clampi(_count() - _base, 0, GOALS[step_id()])
	if progress >= GOALS[step_id()]:
		if step_id() == "DONE":
			step = -1
			finished.emit()
			return
		praise = 0.9
		Sfx.play("spare", -6.0, 0.0)
	else:
		_keep_going()


## The number this step watches. It is compared with its value at the start.
func _count() -> int:
	match step_id():
		"MOVE":
			if world.player.position.distance_to(SPOTS[mini(progress, 2)]) < 42.0:
				Sfx.play("click")
				return progress + 1
			return progress
		"SLASH": return world.hits
		"GUARD": return world.guards_broken
		"DASH": return world.close_calls
		"ARROW": return world.deflects
		"ROAR": return world.roars
		"SPARE": return world.spared
		"MIND": return int(world.mind_open and _time > 1.0)
		_: return int(_time > 3.5)


func _next() -> void:
	step += 1
	progress = 0
	_time = 0.0
	if step_id() not in ["SPARE", "DONE"]:
		world.remove_all_enemies()
	_base = 0 if step_id() in ["MOVE", "MIND", "DONE"] else _count()
	var side := 1.0 if world.player.position.x < 640.0 else -1.0
	var ahead := Vector2(640 + 190 * side, 415)
	match step_id():
		"SLASH":
			world.place("blade", ahead, true).hp = 99
		"GUARD":
			world.place("shield", ahead, true).hp = 99
		"DASH":
			world.place("blade", ahead, false).hp = 99
		"ARROW":
			world.place("bow", ahead + Vector2(130 * side, 0), false).hp = 99
		"ROAR":
			world.player.roar_wait = 0.0
			_crowd()
		"MIND":
			_crowd()


## Keeps the lesson possible: nobody dies early, nobody gets scared too soon.
func _keep_going() -> void:
	match step_id():
		"SLASH", "GUARD", "DASH", "ARROW":
			world.dread = 0.0
			for enemy in world.enemies():
				enemy.hp = 99
				enemy.nerve = 60.0
				enemy.shock = 0.0
				enemy.mood = Enemy.Mood.STEADY
		"ROAR":
			world.dread = 0.3
		"SPARE":
			world.dread = 0.9
			if world.enemies().is_empty():
				_crowd()
			for enemy in world.enemies():
				enemy.hp = 1
				enemy.shock = 1.0
		"MIND":
			world.dread = 0.5 + 0.5 * sin(_time * 1.5)


func _crowd() -> void:
	for i in 4:
		var at := Vector2(640, 415) + Vector2.from_angle(TAU * i / 4.0 + 0.6) * Vector2(210, 130)
		world.place("blade", at, true)


func _draw() -> void:
	if not is_running() or step_id() != "MOVE" or progress > 2 or praise > 0.0:
		return
	var at := SPOTS[progress]
	var pulse := 1.0 + 0.12 * sin(_time * 5.0)
	draw_set_transform(at, 0.0, Vector2(1.0, 0.5))
	draw_arc(Vector2.ZERO, 42.0 * pulse, 0, TAU, 40, Game.GOLD, 4.0, true)
	draw_arc(Vector2.ZERO, 26.0, 0, TAU, 40, Color(Game.GOLD, 0.5), 2.0, true)
	draw_set_transform(Vector2.ZERO)
	Ink.diamond(self, at + Vector2(0, -44 - 8.0 * sin(_time * 4.0)), 13.0, Game.GOLD)
