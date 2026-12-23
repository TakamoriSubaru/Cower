class_name Player
extends CharacterBody2D

signal died

const SPEED := 270.0
const MAX_HP := 6
const SLASH_REACH := 100.0
const SLASH_SPREAD := deg_to_rad(68)
const SLASH_COOLDOWN := 0.33
const DASH_SPEED := 860.0
const DASH_TIME := 0.17
const DASH_COOLDOWN := 0.75
const ROAR_RADIUS := 260.0
const ROAR_COOLDOWN := 11.0
const HURT_GRACE := 1.0
const SCARF_POINTS := 9
const COAT := Color("2b2430")

var controls = PlayerInput.new()
var world: World
var hp := MAX_HP
var aim := Vector2.RIGHT
var roar_wait := 0.0

var _slash_wait := 0.0
var _slash_anim := 0.0
var _slash_side := 1.0
var _slash_angle := 0.0
var _dash_wait := 0.0
var _dash_left := 0.0
var _dash_dir := Vector2.RIGHT
var _grace := 0.0
var _walk := 0.0
var _ghosts: Array[Dictionary] = []
var _scarf := PackedVector2Array()


func _ready() -> void:
	for i in SCARF_POINTS:
		_scarf.append(global_position)


func _physics_process(delta: float) -> void:
	_tick(delta)
	if hp <= 0:
		return
	var wish: Vector2 = controls.move()
	var new_aim: Vector2 = controls.aim(self)
	if new_aim != Vector2.ZERO:
		aim = new_aim

	if controls.dash() and _dash_wait <= 0.0:
		_start_dash(wish if wish != Vector2.ZERO else aim)
	if controls.slash() and _slash_wait <= 0.0 and _dash_left <= 0.0:
		_slash()
	if controls.roar() and roar_wait <= 0.0:
		_roar()

	if _dash_left > 0.0:
		velocity = _dash_dir * DASH_SPEED
	else:
		var top_speed := SPEED * (0.72 if _slash_anim > 0.0 else 1.0)
		velocity = velocity.lerp(wish * top_speed, 1.0 - exp(-16.0 * delta))
	move_and_slide()


## Returns false if the hit was dodged.
func hurt(from: Vector2, push := 420.0) -> bool:
	if hp <= 0 or _grace > 0.0 or _dash_left > 0.0:
		return false
	hp -= 1
	_grace = HURT_GRACE
	velocity = (global_position - from).normalized() * push
	world.on_player_hurt(self)
	if hp <= 0:
		died.emit()
	return true


func heal() -> void:
	hp = mini(hp + 1, MAX_HP)


func _start_dash(dir: Vector2) -> void:
	_dash_dir = dir.normalized()
	_dash_left = DASH_TIME
	_dash_wait = DASH_COOLDOWN
	Sfx.play("dash", -6.0)


func _slash() -> void:
	_slash_wait = SLASH_COOLDOWN
	_slash_anim = 0.2
	_slash_side *= -1.0
	_slash_angle = aim.angle()
	velocity += aim * 110.0
	Sfx.play("slash", -7.0)
	world.player_slash(self, _slash_angle, SLASH_SPREAD, SLASH_REACH)


func _roar() -> void:
	roar_wait = ROAR_COOLDOWN
	world.player_roar(self, ROAR_RADIUS)


func _tick(delta: float) -> void:
	_slash_wait -= delta
	_slash_anim -= delta
	_dash_wait -= delta
	_grace -= delta
	roar_wait = maxf(0.0, roar_wait - delta)
	_walk += velocity.length() * delta * 0.05
	if _dash_left > 0.0:
		_dash_left -= delta
		_ghosts.append({"pos": global_position, "life": 0.25})
	for ghost in _ghosts:
		ghost.life -= delta
	_ghosts = _ghosts.filter(func(g): return g.life > 0.0)
	_update_scarf(delta)
	queue_redraw()


## Each scarf point follows the one before it, like a rope.
func _update_scarf(delta: float) -> void:
	_scarf[0] = global_position + Vector2(-aim.x * 7.0, -41.0)
	for i in range(1, SCARF_POINTS):
		var drift := Vector2(-aim.x * 40.0, 26.0 + sin(_walk + Time.get_ticks_msec() * 0.006 + i) * 22.0)
		var point := _scarf[i] + drift * delta
		var link := point - _scarf[i - 1]
		_scarf[i] = _scarf[i - 1] + link.limit_length(8.5)


func _draw() -> void:
	for ghost in _ghosts:
		var tint := Color(Game.BLOOD, ghost.life * 1.6)
		Ink.ellipse(self, ghost.pos - global_position + Vector2(0, -27), Vector2(17, 32), tint)
	Ink.ellipse(self, Vector2(0, 2), Vector2(27, 11), Color(0, 0, 0, 0.45))

	if hp <= 0:
		Ink.ellipse(self, Vector2(0, -4), Vector2(28, 11), COAT)
		draw_line(Vector2(-20, -5), Vector2(26, 0), Game.BLOOD, 6.0, true)
		return
	if _grace > 0.0 and fmod(_grace, 0.16) > 0.09:
		return # Blink while invulnerable.

	var bob := absf(sin(_walk)) * -3.0
	var seen_from_behind := aim.y < -0.2
	if seen_from_behind:
		_draw_sword(bob)
	else:
		_draw_scarf()
	draw_set_transform(Vector2(0, bob), 0.0, Vector2.ONE * Ink.FIGURE_SCALE)
	Ink.cloak(self, 15.0, 34.0, -velocity.x * 0.03, _walk * 2.0, COAT)
	_draw_head(seen_from_behind)
	draw_set_transform(Vector2.ZERO)
	if seen_from_behind:
		_draw_scarf()
	else:
		_draw_sword(bob)
	if _slash_anim > 0.0:
		_draw_slash()


func _draw_head(seen_from_behind: bool) -> void:
	var look := aim * Vector2(4.0, 2.5)
	Ink.dot(self, Vector2(0, -39), 14.5, Game.INK)
	Ink.dot(self, Vector2(0, -39), 12.5, COAT.lightened(0.08))
	if not seen_from_behind:
		Ink.ellipse(self, Vector2(0, -37) + look, Vector2(8.5, 8.0), Game.INK)
		for side: float in [-1.0, 1.0]:
			var eye := Vector2(side * 3.6, -37.5) + look * 1.25
			draw_line(eye + Vector2(-1.8, -side * 0.9), eye + Vector2(1.8, side * 0.9), Game.GOLD, 2.6, true)
	draw_line(Vector2(-9, -28), Vector2(9, -28), Game.BLOOD, 7.0, true)


func _draw_slash() -> void:
	var t := _slash_anim / 0.2
	var sweep := _slash_angle - _slash_side * SLASH_SPREAD * (t - 0.35) * 0.7
	var origin := Vector2(0, -22)
	Ink.crescent(self, sweep, SLASH_SPREAD, 40.0 + 30.0 * (1.0 - t), SLASH_REACH, Color(Game.BLOOD, t * 0.75), origin)
	Ink.crescent(self, sweep, SLASH_SPREAD * 0.9, 74.0, SLASH_REACH - 4.0, Color(Game.BONE, t), origin)


func _draw_scarf() -> void:
	for i in SCARF_POINTS - 1:
		var width := lerpf(11.0, 4.0, float(i) / SCARF_POINTS)
		draw_line(_scarf[i] - global_position, _scarf[i + 1] - global_position,
			Game.BLOOD.darkened(0.03 * i), width, true)


func _draw_sword(bob: float) -> void:
	var angle := aim.angle() + _slash_side * 0.9
	if _slash_anim > 0.0:
		var t := 1.0 - _slash_anim / 0.2
		angle = _slash_angle + _slash_side * lerpf(-1.2, 1.2, ease(t, 0.4))
	var hand := Vector2(aim.x * 16.0, -24.0 + aim.y * 8.0 + bob)
	Ink.sword(self, hand, angle, 60.0, Game.BONE, 6.5)
