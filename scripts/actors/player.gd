class_name Player
extends CharacterBody2D

signal died

const SPEED := 270.0
const BASE_HP := 6
const SLASH_REACH := 100.0
const SLASH_SPREAD := deg_to_rad(68)
const SLASH_COOLDOWN := 0.33
const COMBO_WINDOW := 0.75 ## Keep slashing within this time to reach the heavy third hit.
const HEAVY_REACH := 124.0
const HEAVY_SPREAD := deg_to_rad(100)
const DASH_SPEED := 860.0
const DASH_TIME := 0.17
const DASH_MERCY := 0.1 ## Still safe for this long after a dash ends.
const DASH_COOLDOWN := 0.75
const ROAR_RADIUS := 260.0
const ROAR_COOLDOWN := 11.0
const HURT_GRACE := 1.0
const SCARF_POINTS := 9
const COAT := Color("2b2430")

var controls = PlayerInput.new()
var world: World
var max_hp := BASE_HP
var hp := BASE_HP
var aim := Vector2.RIGHT
var roar_wait := 0.0

var _slash_wait := 0.0
var _slash_anim := 0.0
var _slash_side := 1.0
var _slash_angle := 0.0
var _combo := 0
var _combo_wait := 0.0
var _heavy := false
var _dodged := false ## This dash already earned a close call.
var dash_wait := 0.0
var _dash_left := -1.0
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

	if controls.dash() and dash_wait <= 0.0:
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
func hurt(from: Vector2, push := 420.0, by := "") -> bool:
	if hp <= 0:
		return false
	if is_dashing():
		if not _dodged:
			_dodged = true
			world.on_close_call(self)
		return false
	if _grace > 0.0:
		return false
	hp -= 1
	world.killer = by
	if world.training:
		hp = max_hp # Mistakes are free in the tutorial.
	_grace = HURT_GRACE
	velocity = (global_position - from).normalized() * push
	world.on_player_hurt(self)
	if hp <= 0:
		died.emit()
	return true


func is_dashing() -> bool:
	return _dash_left > -DASH_MERCY


func heal() -> void:
	hp = mini(hp + 1, max_hp)


func roar_cooldown() -> float:
	return ROAR_COOLDOWN * (0.67 if world.has_boon("BREATH") else 1.0)


func dash_cooldown() -> float:
	return DASH_COOLDOWN * (0.55 if world.has_boon("FEET") else 1.0)


func _start_dash(dir: Vector2) -> void:
	_dash_dir = dir.normalized()
	_dash_left = DASH_TIME
	dash_wait = dash_cooldown()
	_dodged = false
	_combo = 0
	Sfx.play("dash", -6.0)


func _slash() -> void:
	_combo = _combo + 1 if _combo_wait > 0.0 else 1
	_heavy = _combo == 3
	_combo_wait = COMBO_WINDOW
	_slash_wait = SLASH_COOLDOWN * (1.5 if _heavy else 1.0)
	_slash_anim = 0.2
	_slash_side *= -1.0
	_slash_angle = aim.angle()
	if _heavy:
		_combo = 0
		velocity += aim * 260.0
		Sfx.play("slash", -3.0, 0.02)
		world.player_slash(self, _slash_angle, HEAVY_SPREAD, HEAVY_REACH, true)
	else:
		velocity += aim * 110.0
		Sfx.play("slash", -7.0)
		world.player_slash(self, _slash_angle, SLASH_SPREAD, SLASH_REACH, false)


func _roar() -> void:
	roar_wait = roar_cooldown()
	world.player_roar(self, ROAR_RADIUS * (1.45 if world.has_boon("LUNGS") else 1.0))


func _tick(delta: float) -> void:
	_slash_wait -= delta
	_slash_anim -= delta
	dash_wait = maxf(0.0, dash_wait - delta)
	_combo_wait -= delta
	_grace -= delta
	roar_wait = maxf(0.0, roar_wait - delta)
	_walk += velocity.length() * delta * 0.05
	_dash_left -= delta
	if _dash_left > 0.0:
		if world.has_boon("GHOST"):
			world.frighten_near(global_position, 62.0, 0.09)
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
	Ink.shadow(self, 24.0)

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
	_draw_coat_tails()
	Ink.robe(self, -velocity.x * 0.03, _walk * 2.0, COAT, Game.GOLD, Color("6e1f24"))
	_draw_head(seen_from_behind)
	draw_set_transform(Vector2.ZERO)
	if seen_from_behind:
		_draw_scarf()
	else:
		_draw_sword(bob)
	if _slash_anim > 0.0:
		_draw_slash()


## The coat's red lining, thrown out behind while moving.
func _draw_coat_tails() -> void:
	var drag := (-velocity * 0.045).limit_length(13.0)
	var flutter := sin(_walk * 2.0) * 2.0
	for side: float in [-1.0, 1.0]:
		Ink.lit_shape(self, PackedVector2Array([Vector2(side * 8, -22), Vector2(side * 13, -18), Vector2(side * 18, -2) + drag + Vector2(0, flutter * side),
			Vector2(side * 10, 3) + drag * 0.8, Vector2(side * 5, -4)]), Game.BLOOD.darkened(0.25), 2.0)


## Wide-brimmed hat, so the player never looks like one of the hooded crowd.
func _draw_head(seen_from_behind: bool) -> void:
	var look := aim * Vector2(4.0, 2.5)
	Ink.ellipse(self, Vector2(0, -37), Vector2(9.5, 10.0), Game.INK)
	if not seen_from_behind:
		Ink.ellipse(self, Vector2(0, -35) + look * 0.7, Vector2(7.0, 7.0), Color("171117"))
		for side: float in [-1.0, 1.0]:
			var eye := Vector2(side * 3.4, -35.0) + look * 1.1
			Ink.dot(self, eye, 3.4, Color(Game.GOLD, 0.22))
			draw_line(eye + Vector2(-2.0, -side * 0.9), eye + Vector2(2.0, side * 0.9), Game.GOLD.lightened(0.25), 2.4, true)
	draw_line(Vector2(-9, -28), Vector2(9, -28), Game.INK, 9.5, true)
	draw_line(Vector2(-8.5, -28.5), Vector2(8.5, -28.5), Game.BLOOD, 6.5, true)
	draw_line(Vector2(-8, -30), Vector2(4, -30), Game.BLOOD.lightened(0.25), 1.6, true)
	var tilt := aim.x * 0.10
	var brim := Vector2(look.x * 0.4, -42.0 + look.y * 0.5)
	var points := PackedVector2Array()
	for i in 22:
		var a := TAU * i / 22.0
		points.append(brim + Vector2(cos(a) * 22.5, sin(a) * 6.8 - absf(cos(a)) * 1.5).rotated(tilt))
	Ink.lit_shape(self, points, COAT.lightened(0.12), 2.5)
	Ink.lit_shape(self, PackedVector2Array([Vector2(-11, 0), Vector2(-9.5, -11), Vector2(-5, -15), Vector2(0, -12.5), Vector2(5, -15.5),
		Vector2(9.5, -11), Vector2(11, 0), Vector2(0, 2.5)].map(func(p): return brim + Vector2(0, -1) + p.rotated(tilt))), COAT.lightened(0.16), 2.2)
	draw_line(brim + Vector2(-10.5, -3).rotated(tilt), brim + Vector2(10.5, -3).rotated(tilt), Game.BLOOD, 3.6, true)
	draw_polyline(PackedVector2Array([brim + Vector2(-21, -2).rotated(tilt), brim + Vector2(-12, -5.5).rotated(tilt)]), Color(1.0, 0.86, 0.66, 0.6), 1.3, true)


func _draw_slash() -> void:
	var t := _slash_anim / 0.2
	var spread := HEAVY_SPREAD if _heavy else SLASH_SPREAD
	var reach := HEAVY_REACH if _heavy else SLASH_REACH
	var sweep := _slash_angle - _slash_side * spread * (t - 0.35) * 0.7
	var origin := Vector2(0, -22)
	Ink.crescent(self, sweep, spread, reach * (0.4 + 0.3 * (1.0 - t)), reach, Color(Game.GOLD if _heavy else Game.BLOOD, t * 0.75), origin)
	Ink.crescent(self, sweep, spread * 0.9, reach * 0.74, reach - 4.0, Color(Game.BONE, t), origin)
	# Speed lines trailing the blade.
	for i in 4:
		var radius := reach * (0.62 + 0.11 * i)
		var from := sweep - _slash_side * spread * (0.9 - 0.12 * i)
		draw_arc(origin, radius, from, from + _slash_side * spread * (0.5 + 0.2 * i), 14, Color(1, 1, 1, t * 0.35), 1.4, true)


func _draw_scarf() -> void:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in SCARF_POINTS:
		var next := _scarf[mini(i + 1, SCARF_POINTS - 1)] - _scarf[maxi(i - 1, 0)]
		var side := next.normalized().orthogonal() * lerpf(5.5, 2.6, float(i) / SCARF_POINTS)
		left.append(_scarf[i] - global_position + side)
		right.append(_scarf[i] - global_position - side)
	for i in SCARF_POINTS - 1:
		draw_line((left[i] + right[i]) / 2.0, (left[i + 1] + right[i + 1]) / 2.0, Game.INK, left[i].distance_to(right[i]) + 3.5, true)
	for i in SCARF_POINTS - 1:
		var shade := Game.BLOOD.darkened(0.16 if i % 2 else 0.0)
		draw_line((left[i] + right[i]) / 2.0, (left[i + 1] + right[i + 1]) / 2.0, shade, left[i].distance_to(right[i]), true)
		draw_line(left[i], left[i + 1], Game.BLOOD.lightened(0.25), 1.2, true)


func _draw_sword(bob: float) -> void:
	var angle := aim.angle() + _slash_side * 0.9
	if _slash_anim > 0.0:
		var t := 1.0 - _slash_anim / 0.2
		angle = _slash_angle + _slash_side * lerpf(-1.2, 1.2, ease(t, 0.4))
	var hand := Vector2(aim.x * 16.0, -24.0 + aim.y * 8.0 + bob)
	Ink.sword(self, hand, angle, 60.0, Game.BONE, 6.5)
