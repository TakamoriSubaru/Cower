class_name World
extends Node2D
## Runs a fight: spawns waves, tracks Dread and score, resolves hits.

signal wave_started(number: int, hint: String)
signal finished(won: bool)
signal score_changed(score: int)
signal life_changed(hp: int)

const FIELD := Rect2(48, 112, 1184, 568)
const GATE_HALF_WIDTH := 58.0
const GATE_DEPTH := 34.0
const GATES: Array[Vector2] = [
	Vector2(640, 78), Vector2(1266, 396), Vector2(640, 714), Vector2(14, 396)]
const DREAD_DECAY := 0.034
const SPARED_PER_HEAL := 3

@export var player_scene: PackedScene
@export var enemy_scene: PackedScene
@export var bolt_scene: PackedScene
@export var enemy_types: Dictionary[String, EnemyStats]

var player: Player
var dread := 0.0 ## 0..1, how frightening the player has become.
var score := 0
var wave := 0
var kills := 0
var executed := 0
var spared := 0
var warlord_ran := false
var running := false

var _enemies: Array[Enemy] = []
var _queue: Array[String] = []
var _bolts: Array[Bolt] = [] ## Object pool: arrows are reused, not recreated.
var _spawn_wait := 0.0
var _wave_wait := 0.0
var _shake := 0.0
var _freeze_until := 0

@onready var fx: Fx = $Fx
@onready var stains: Stains = $Stains
@onready var actors: Node2D = $Actors
@onready var camera: Camera2D = $Camera


func start() -> void:
	clear()
	running = true
	_wave_wait = 0.8
	player = player_scene.instantiate()
	player.world = self
	player.position = FIELD.get_center()
	player.died.connect(_finish.bind(false))
	actors.add_child(player)
	score_changed.emit(score)
	life_changed.emit(player.hp)


func clear() -> void:
	for bolt in _bolts:
		bolt.retire()
	for enemy in _enemies:
		enemy.queue_free()
	if player:
		player.queue_free()
	_enemies.clear()
	_queue.clear()
	fx.clear()
	stains.clear()
	player = null
	running = false
	dread = 0.0
	score = 0
	wave = 0
	kills = 0
	executed = 0
	spared = 0
	warlord_ran = false


func enemies() -> Array[Enemy]:
	return _enemies


func boss() -> Enemy:
	for enemy in _enemies:
		if enemy.stats.style == EnemyStats.Style.BOSS:
			return enemy
	return null


## Only a few enemies may attack at once, so a crowd stays readable.
func may_attack(who: Enemy) -> bool:
	if player.hp <= 0:
		return false
	if who.stats.style == EnemyStats.Style.BOSS:
		return true
	var busy := 0
	for enemy in _enemies:
		if enemy.is_attacking():
			busy += 1
	return busy < (3 if wave >= 5 else 2)


func spawn_bolt(at: Vector2, dir: Vector2) -> void:
	_free_bolt().launch(at, dir)
	Sfx.play("bolt", -8.0)


func _free_bolt() -> Bolt:
	for bolt in _bolts:
		if not bolt.visible:
			return bolt
	var fresh: Bolt = bolt_scene.instantiate()
	fresh.world = self
	actors.add_child(fresh)
	_bolts.append(fresh)
	return fresh


# --- Player actions ---------------------------------------------------------

func player_slash(who: Player, angle: float, spread: float, reach: float) -> void:
	var facing := Vector2.from_angle(angle)
	for enemy: Enemy in _enemies.duplicate():
		var to := enemy.global_position - who.global_position
		var in_reach := to.length() < reach + 16.0 * enemy.stats.size
		if in_reach and (to.length() < 30.0 or absf(facing.angle_to(to)) < spread):
			enemy.take_hit(1, to.normalized(), 330.0)
	for bolt in _bolts:
		if bolt.visible and not bolt.deflected:
			var to := bolt.global_position - who.global_position
			if to.length() < reach + 24.0 and absf(facing.angle_to(to)) < spread + 0.3:
				bolt.deflect(facing)
				fx.burst(bolt.global_position, facing, 6, Game.GOLD)
				Sfx.play("deflect", -4.0)


func player_roar(who: Player, radius: float) -> void:
	Sfx.play("roar", 0.0, 0.03)
	fx.ring(who.global_position, radius, Game.BLOOD, 0.6)
	fx.ring(who.global_position, radius * 0.7, Game.GOLD, 0.5)
	shake(9.0)
	for enemy in _enemies:
		var away := enemy.global_position - who.global_position
		if away.length() < radius:
			enemy.frighten(0.55 / sqrt(enemy.stats.size))
			enemy.velocity = away.normalized() * 340.0 / enemy.stats.size


# --- Events -----------------------------------------------------------------

func on_player_hurt(who: Player) -> void:
	life_changed.emit(who.hp)
	dread = maxf(0.0, dread - 0.25)
	fx.burst(who.global_position, Vector2.ZERO, 16, Game.BLOOD)
	Sfx.play("hurt")
	shake(12.0)
	freeze(90)


func on_enemy_hit(enemy: Enemy, dir: Vector2) -> void:
	fx.burst(enemy.global_position, dir, 7, Game.BLOOD)
	Sfx.play("hit", -4.0)
	shake(3.0)
	freeze(35)


func on_enemy_killed(enemy: Enemy, dir: Vector2) -> void:
	var was_broken := enemy.mood == Enemy.Mood.BROKEN
	kills += 1
	dread = minf(1.0, dread + (0.2 if was_broken else 0.11))
	if was_broken:
		executed += 1
		_award(enemy.global_position, roundi(enemy.stats.score * 0.5), "dread", Game.BLOOD)
	else:
		_award(enemy.global_position, enemy.stats.score, "", Game.BONE)
	fx.burst(enemy.global_position, dir, 18, Game.BLOOD, 340.0)
	stains.add(enemy.global_position, dir)
	Sfx.play("kill", -2.0)
	shake(7.0)
	freeze(60)
	_remove(enemy)
	# Seeing a friend die is frightening. Seeing a leader die is worse.
	for other in _enemies:
		if other.global_position.distance_to(enemy.global_position) < 170.0 * sqrt(enemy.stats.presence):
			other.frighten(0.1 + 0.13 * enemy.stats.presence)


func on_enemy_broke(enemy: Enemy) -> void:
	fx.word(enemy.global_position, "broken", Game.FEAR, 22)
	Sfx.play("break", -5.0)


func on_enemy_escaped(enemy: Enemy) -> void:
	spared += 1
	var inside := enemy.global_position.clamp(FIELD.position + Vector2(50, 90), FIELD.end - Vector2(50, 30))
	_award(inside, roundi(enemy.stats.score * 1.5), "spared", Game.FEAR)
	Sfx.play("spare", -7.0)
	if spared % SPARED_PER_HEAL == 0 and player.hp > 0 and player.hp < Player.MAX_HP:
		player.heal()
		life_changed.emit(player.hp)
		fx.word(player.global_position, "+1 life", Game.GOLD, 22)
	if enemy.stats.style == EnemyStats.Style.BOSS:
		warlord_ran = true
	_remove(enemy)


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


## Stops time for a moment so that hits feel heavy (applied in main.gd).
func freeze(msec: int) -> void:
	_freeze_until = maxi(_freeze_until, Time.get_ticks_msec() + msec)


func is_frozen() -> bool:
	return Time.get_ticks_msec() < _freeze_until


# --- Internals --------------------------------------------------------------

func _process(delta: float) -> void:
	_shake = lerpf(_shake, 0.0, minf(1.0, 9.0 * delta))
	camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake


func _physics_process(delta: float) -> void:
	if not running:
		return
	dread = maxf(0.0, dread - DREAD_DECAY * delta)
	if not _queue.is_empty():
		_spawn_wait -= delta
		if _spawn_wait <= 0.0:
			_spawn_wait = 0.28
			_spawn(_queue.pop_front())
	elif _enemies.is_empty():
		_wave_wait -= delta
		if _wave_wait <= 0.0:
			if wave >= Waves.LIST.size():
				_finish(true)
			else:
				_next_wave()


func _next_wave() -> void:
	var data := Waves.LIST[wave]
	wave += 1
	_wave_wait = 1.6
	_spawn_wait = 1.0
	for type: String in data.spawn:
		for i in data.spawn[type]:
			_queue.append(type)
	Sfx.play("gong", -3.0, 0.0)
	wave_started.emit(wave, data.hint)


func _spawn(type: String) -> void:
	var enemy: Enemy = enemy_scene.instantiate()
	enemy.stats = enemy_types[type]
	enemy.world = self
	# Never use the gate the player is standing next to.
	var gates := GATES.duplicate()
	gates.sort_custom(func(a, b): return a.distance_to(player.position) > b.distance_to(player.position))
	var gate: Vector2 = gates[0] if type == "warlord" else gates[randi() % 3]
	enemy.position = gate + (gate - FIELD.get_center()).normalized() * 26.0
	_enemies.append(enemy)
	actors.add_child(enemy)


func _remove(enemy: Enemy) -> void:
	_enemies.erase(enemy)
	enemy.queue_free()
	if enemy.stats.style == EnemyStats.Style.BOSS:
		# Without the Warlord nobody wants to fight.
		dread = 1.0
		for other in _enemies:
			other.frighten(1.0)


func _award(at: Vector2, points: int, note: String, color: Color) -> void:
	score += points
	score_changed.emit(score)
	fx.word(at, ("%s  +%d" % [note, points]).strip_edges(), color, 18)


func _finish(won: bool) -> void:
	if not running:
		return
	running = false
	finished.emit(won)
