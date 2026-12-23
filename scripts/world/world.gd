class_name World
extends Node2D
## Runs a fight: spawns waves, tracks Dread and score, resolves hits.

signal wave_started(number: int)
signal boon_offered(ids: Array[String])
signal finished(won: bool)
signal score_changed(score: int)
signal life_changed(hp: int)

const FIELD := Rect2(48, 150, 1184, 530)
const GATE_HALF_WIDTH := 58.0
const GATE_DEPTH := 34.0
const GATES: Array[Vector2] = [
	Vector2(640, 116), Vector2(1266, 415), Vector2(640, 714), Vector2(14, 415)]
const DREAD_DECAY := 0.034
const SAMPLE_EVERY := 0.5 ## Seconds between points on the results graph.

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
var close_calls := 0
var falls := 0 ## Times the player died and retried.
var hits := 0
var deflects := 0
var roars := 0
var guards_broken := 0
var one_mistake := false ## Any hit is fatal. Score counts double.
var training := false
var mind_open := false ## Set by main.gd while the Mind View is up.
var killer := "" ## Translation key of whoever landed the last hit.
var warlord_ran := false
var boons: Array[String] = []
var nerve_history := PackedFloat32Array() ## Average nerve over the fight.
var running := false

var _enemies: Array[Enemy] = []
var _queue: Array[String] = []
var _bolts: Array[Bolt] = [] ## Object pool: arrows are reused, not recreated.
var _spawn_wait := 0.0
var _wave_wait := 0.0
var _shake := 0.0
var _freeze_left := 0.0
var _slow_left := 0.0
var _boon_due := false
var _choosing := false
var _sample_wait := 0.0
var _mercy := 0
var _checkpoint := {} ## State at the start of the current wave, for retrying it.

@onready var fx: Fx = $Fx
@onready var stains: Stains = $Stains
@onready var actors: Node2D = $Actors
@onready var camera: Camera2D = $Camera


func start(one_mistake_mode := false, as_training := false) -> void:
	clear()
	falls = 0
	one_mistake = one_mistake_mode
	training = as_training
	running = true
	_wave_wait = 0.8
	player = player_scene.instantiate()
	player.world = self
	player.position = FIELD.get_center()
	if one_mistake:
		player.max_hp = 1
		player.hp = 1
	player.died.connect(_finish.bind(false))
	actors.add_child(player)
	score_changed.emit(score)
	life_changed.emit(player.hp)


## Starts again from the beginning of the wave the player died in.
func retry() -> void:
	var saved := _checkpoint
	var fallen := falls + 1
	start(one_mistake)
	falls = fallen
	for key: String in saved.stats:
		set(key, saved.stats[key])
	boons.assign(saved.boons)
	nerve_history = saved.history
	player.max_hp = saved.max_hp
	player.hp = mini(maxi(saved.hp, 3), saved.max_hp)
	score_changed.emit(score)
	life_changed.emit(player.hp)


func _save_checkpoint() -> void:
	var stats := {}
	for key: String in ["wave", "score", "dread", "kills", "executed", "spared", "close_calls"]:
		stats[key] = get(key)
	_checkpoint = {"stats": stats, "boons": boons.duplicate(), "history": nerve_history.duplicate(),
		"hp": player.hp, "max_hp": player.max_hp}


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
	close_calls = 0
	hits = 0
	deflects = 0
	roars = 0
	guards_broken = 0
	killer = ""
	training = false
	warlord_ran = false
	boons.clear()
	nerve_history.clear()
	_boon_due = false
	_choosing = false
	_mercy = 0


func has_boon(id: String) -> bool:
	return id in boons


func take_boon(id: String) -> void:
	boons.append(id)
	_choosing = false
	_wave_wait = 0.6
	Sfx.play("boon", -4.0, 0.0)
	if id == "COAT":
		player.max_hp += 2
		player.hp += 2
		life_changed.emit(player.hp)


func spared_per_heal() -> int:
	return 2 if has_boon("MERCIFUL") else 3


## Enemies spared since the last recovered life.
func mercy() -> int:
	return _mercy


func enemies() -> Array[Enemy]:
	return _enemies


func boss() -> Enemy:
	for enemy in _enemies:
		if enemy.stats.style == EnemyStats.Style.BOSS:
			return enemy
	return null


## Only a few enemies may attack at once, so a crowd stays readable.
func may_attack(who: Enemy) -> bool:
	if player.hp <= 0 or who.passive:
		return false
	if who.stats.style == EnemyStats.Style.BOSS:
		return true
	var busy := 0
	for enemy in _enemies:
		if enemy.is_attacking():
			busy += 1
	return busy < (2 if wave < 5 or one_mistake else 3)


func spawn_bolt(at: Vector2, dir: Vector2, by: String) -> void:
	_free_bolt().launch(at, dir, by)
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

func player_slash(who: Player, angle: float, spread: float, reach: float, heavy: bool) -> void:
	var damage := 1
	if heavy and has_boon("HEAVY"):
		damage = 2
	if has_boon("CORNER") and who.hp <= 2:
		damage += 1
	var facing := Vector2.from_angle(angle)
	for enemy: Enemy in _enemies.duplicate():
		var to := enemy.global_position - who.global_position
		var in_reach := to.length() < reach + 16.0 * enemy.stats.size
		if in_reach and (to.length() < 30.0 or absf(facing.angle_to(to)) < spread):
			enemy.take_hit(damage, to.normalized(), 480.0 if heavy else 330.0, heavy)
	for bolt in _bolts:
		if bolt.visible and not bolt.deflected:
			var to := bolt.global_position - who.global_position
			if to.length() < reach + 24.0 and absf(facing.angle_to(to)) < spread + 0.3:
				bolt.deflect(facing)
				deflects += 1
				fx.burst(bolt.global_position, facing, 6, Game.GOLD)
				Sfx.play("deflect", -4.0)


func player_roar(who: Player, radius: float) -> void:
	roars += 1
	Sfx.play("roar", 0.0, 0.03)
	fx.ring(who.global_position, radius, Game.BLOOD, 0.6)
	fx.ring(who.global_position, radius * 0.7, Game.GOLD, 0.5)
	shake(9.0)
	for enemy in _enemies:
		var away := enemy.global_position - who.global_position
		if away.length() < radius:
			enemy.frighten(0.55 / sqrt(enemy.stats.size))
			enemy.velocity = away.normalized() * 340.0 / enemy.stats.size


func frighten_near(at: Vector2, radius: float, amount: float) -> void:
	for enemy in _enemies:
		if enemy.global_position.distance_to(at) < radius:
			enemy.frighten(amount)


# --- Events -----------------------------------------------------------------

func on_player_hurt(who: Player) -> void:
	life_changed.emit(who.hp)
	dread = maxf(0.0, dread - 0.25)
	fx.burst(who.global_position, Vector2.ZERO, 16, Game.BLOOD)
	Sfx.play("hurt")
	shake(12.0)
	freeze(90)


## The player dashed through an attack that would have landed.
func on_close_call(who: Player) -> void:
	close_calls += 1
	dread = minf(1.0, dread + 0.07)
	fx.word(who.global_position, tr("W_CLOSE"), Game.GOLD, 20)
	fx.ring(who.global_position + Vector2(0, -24), 60.0, Game.GOLD, 0.35)
	Sfx.play("deflect", -9.0, 0.02)
	slow(260)


func on_blocked(enemy: Enemy, dir: Vector2) -> void:
	fx.burst(enemy.global_position - dir * 16.0, -dir, 6, Game.GOLD)
	fx.word(enemy.global_position, tr("W_BLOCKED"), Color(Game.BONE, 0.8), 16)
	Sfx.play("block", -6.0)
	shake(2.0)


## A boss at half health calls for help and shakes off its fear.
func on_second_wind(enemy: Enemy) -> void:
	enemy.shock = 0.0
	dread *= 0.4
	_queue.append_array(enemy.stats.second_wind)
	_spawn_wait = 0.4
	fx.ring(enemy.global_position, 220.0, Game.GOLD, 0.6)
	Sfx.play("roar", -2.0)
	shake(12.0)
	slow(500)


func on_enemy_hit(enemy: Enemy, dir: Vector2) -> void:
	hits += 1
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
		_award(enemy.global_position, roundi(enemy.stats.score * 0.5), tr("W_DREAD"), Game.BLOOD)
	else:
		_award(enemy.global_position, enemy.stats.score, "", Game.BONE)
	fx.burst(enemy.global_position, dir, 18, Game.BLOOD, 340.0)
	stains.add(enemy.global_position, dir)
	stains.drop_mask(enemy.global_position + dir * 30.0)
	Sfx.play("kill", -2.0)
	shake(7.0)
	freeze(60)
	_remove(enemy)
	# Seeing a friend die is frightening. Seeing a leader die is worse.
	var seen_from := 170.0 * sqrt(enemy.stats.presence)
	if has_boon("EXAMPLE"):
		seen_from = INF
	for other in _enemies:
		if other.global_position.distance_to(enemy.global_position) < seen_from:
			other.frighten(0.1 + 0.13 * enemy.stats.presence)


func on_enemy_broke(enemy: Enemy) -> void:
	fx.word(enemy.global_position, tr("W_BROKEN"), Game.FEAR, 22)
	stains.drop_sword(enemy.global_position)
	Sfx.play("break", -5.0)


func on_enemy_escaped(enemy: Enemy) -> void:
	spared += 1
	_mercy += 1
	var inside := enemy.global_position.clamp(FIELD.position + Vector2(50, 90), FIELD.end - Vector2(50, 30))
	_award(inside, roundi(enemy.stats.score * 1.5), tr("W_SPARED"), Game.FEAR)
	Sfx.play("spare", -7.0)
	if one_mistake:
		# No lives to give back, so mercy returns the roar instead.
		if _mercy >= spared_per_heal():
			_mercy = 0
			player.roar_wait = 0.0
			fx.word(player.global_position, tr("W_ROAR"), Game.GOLD, 22)
	elif _mercy >= spared_per_heal() and player.hp > 0 and player.hp < player.max_hp:
		_mercy = 0
		player.heal()
		life_changed.emit(player.hp)
		fx.word(player.global_position, tr("W_LIFE"), Game.GOLD, 22)
	if enemy.stats == enemy_types["warlord"]:
		warlord_ran = true
	_remove(enemy)


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


## Stops time for a moment so that hits feel heavy (applied in main.gd).
func freeze(msec: int) -> void:
	_freeze_left = maxf(_freeze_left, msec / 1000.0)


func slow(msec: int) -> void:
	_slow_left = maxf(_slow_left, msec / 1000.0)


func time_speed() -> float:
	if _freeze_left > 0.0:
		return 0.05
	return 0.3 if _slow_left > 0.0 else 1.0


# --- Internals --------------------------------------------------------------

func _process(delta: float) -> void:
	var real_delta := delta / Engine.time_scale
	_freeze_left -= real_delta
	_slow_left -= real_delta
	_shake = lerpf(_shake, 0.0, minf(1.0, 9.0 * delta))
	camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake if Game.shake else Vector2.ZERO
	# The hall darkens as Dread grows.
	$Dark.color = Color.WHITE.lerp(Color(0.82, 0.72, 0.76), dread)


func _physics_process(delta: float) -> void:
	if not running:
		return
	dread = maxf(0.0, dread - DREAD_DECAY * (0.5 if has_boon("MEMORY") else 1.0) * delta)
	_sample_nerve(delta)
	if training:
		return # tutorial.gd decides what appears.
	if not _queue.is_empty():
		_spawn_wait -= delta
		if _spawn_wait <= 0.0:
			_spawn_wait = 0.28
			_spawn(_queue.pop_front())
	elif _enemies.is_empty() and _boon_due:
		_boon_due = false
		_choosing = true
		boon_offered.emit(Boons.offer(boons, one_mistake))
	elif _enemies.is_empty() and not _choosing:
		_wave_wait -= delta
		if _wave_wait <= 0.0:
			if wave >= Waves.LIST.size():
				_finish(true)
			else:
				_next_wave()


func _sample_nerve(delta: float) -> void:
	_sample_wait -= delta
	if _sample_wait > 0.0 or _enemies.is_empty():
		return
	_sample_wait = SAMPLE_EVERY
	var total := 0.0
	for enemy in _enemies:
		total += enemy.nerve
	nerve_history.append(total / _enemies.size())


func _next_wave() -> void:
	_save_checkpoint()
	var data := Waves.LIST[wave]
	wave += 1
	_boon_due = wave in Boons.OFFER_AFTER
	_wave_wait = 1.6
	_spawn_wait = 1.0
	for type: String in data:
		for i in data[type]:
			_queue.append(type)
	Sfx.play("gong", -3.0, 0.0)
	wave_started.emit(wave)


func _spawn(type: String) -> Enemy:
	var enemy: Enemy = enemy_scene.instantiate()
	enemy.stats = enemy_types[type]
	enemy.world = self
	# Never use the gate the player is standing next to.
	var gates := GATES.duplicate()
	gates.sort_custom(func(a, b): return a.distance_to(player.position) > b.distance_to(player.position))
	var gate: Vector2 = gates[0] if enemy.stats.style == EnemyStats.Style.BOSS else gates[randi() % 3]
	enemy.position = gate + (gate - FIELD.get_center()).normalized() * 26.0
	_enemies.append(enemy)
	actors.add_child(enemy)
	return enemy


## Tutorial only: puts an enemy straight on the floor.
func place(type: String, at: Vector2, is_passive: bool) -> Enemy:
	var enemy := _spawn(type)
	enemy.position = at
	enemy.passive = is_passive
	fx.ring(at, 50.0, Game.GOLD, 0.4)
	return enemy


func remove_all_enemies() -> void:
	for enemy in _enemies:
		enemy.queue_free()
	_enemies.clear()
	for bolt in _bolts:
		bolt.retire()


func _remove(enemy: Enemy) -> void:
	_enemies.erase(enemy)
	enemy.queue_free()
	if _enemies.is_empty() and _queue.is_empty():
		slow(450) # Let the last blow of a wave land.
	if enemy.stats.style == EnemyStats.Style.BOSS:
		# Without their leader nobody wants to fight.
		dread = 1.0
		for other in _enemies:
			other.frighten(1.0)


func _award(at: Vector2, points: int, note: String, color: Color) -> void:
	if one_mistake:
		points *= 2
	score += points
	score_changed.emit(score)
	fx.word(at, ("%s  +%d" % [note, points]).strip_edges(), color, 18)


func _finish(won: bool) -> void:
	if not running:
		return
	running = false
	finished.emit(won)
