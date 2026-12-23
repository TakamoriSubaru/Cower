class_name Enemy
extends CharacterBody2D
## An enemy whose behaviour comes from how brave it feels.
##
##   senses (health, friends, fear) -> FuzzyNerve -> nerve -> mood -> behaviour

enum Mood { FURIOUS, STEADY, SHAKEN, BROKEN }
enum Act { MOVE, WINDUP, STRIKE, RECOVER, STAGGER }

const MOOD_NAMES := ["MOOD_0", "MOOD_1", "MOOD_2", "MOOD_3"] ## Translation keys.
const WARNING := Color("ff3b30") ## Brighter than anything on the floor.
const LEAP_RADIUS := 92.0
const GUARD_ANGLE := deg_to_rad(75)
const THINK_EVERY := 0.12
const FRIEND_RADIUS := 210.0
const NERVE_SPEED := 85.0 ## How fast feelings change, in points per second.
## Each mood is entered at one value and left at another. The gap stops enemies
## from flickering between two moods (hysteresis).
const FURIOUS_ENTER := 72.0
const FURIOUS_EXIT := 66.0
const SHAKEN_ENTER := 47.0
const SHAKEN_EXIT := 53.0
const BROKEN_ENTER := 24.0
const BROKEN_EXIT := 42.0

static var brain := FuzzyNerve.new() ## Shared by every enemy.

@export var stats: EnemyStats

var world: World
var hp := 1
var nerve := 60.0
var mood := Mood.STEADY
var shock := 0.0 ## Personal fear on top of the global Dread. Fades quickly.
var senses := {"vigor": 1.0, "company": 0.0, "dread": 0.0}

var _act := Act.MOVE
var _act_time := 0.0
var _attack_wait := 0.0
var _think_wait := 0.0
var _target_nerve := 60.0
var _face := Vector2.DOWN
var _strike_dir := Vector2.DOWN
var passive := false ## Stands still. Used by the tutorial.

var _attack := EnemyStats.Attack.SWING
var _leap_from := Vector2.ZERO
var _leap_to := Vector2.ZERO
var _air := 0.0 ## Height above the floor during a leap, 0..1.
var _has_second_wind := true
var _entering := true
var _circle_side := 1.0
var _flash := 0.0
var _walk := 0.0
var _guard_broken := 0.0
var _alert := 0.0 ## Time left showing the mood mark over the head.


func _ready() -> void:
	hp = stats.max_hp
	_circle_side = [-1.0, 1.0].pick_random()
	_attack_wait = randf_range(0.4, 1.4)
	_think_wait = randf() * THINK_EVERY
	collision_mask = 1 # Walls only, so it can walk in through a gate.


func _physics_process(delta: float) -> void:
	_flash -= delta
	_guard_broken -= delta
	_alert -= delta
	_attack_wait -= delta
	_act_time -= delta
	_think_wait -= delta
	shock = maxf(0.0, shock - delta * 0.16)
	if _think_wait <= 0.0:
		_think_wait = THINK_EVERY
		_feel()
	nerve = move_toward(nerve, _target_nerve, NERVE_SPEED * delta)
	_update_mood()

	if _entering and World.FIELD.grow(-26).has_point(global_position):
		_entering = false
		collision_mask = 3
	if mood == Mood.BROKEN and not World.FIELD.has_point(global_position):
		world.on_enemy_escaped(self)
		return

	match _act:
		Act.MOVE:
			_move(delta)
		Act.WINDUP:
			_windup(delta)
		Act.STRIKE:
			_strike(delta)
		Act.RECOVER, Act.STAGGER:
			_steer(Vector2.ZERO, 7.0, delta)
			if _act_time <= 0.0:
				_act = Act.MOVE
	move_and_slide()
	_walk += velocity.length() * delta * 0.055
	queue_redraw()


# --- Feelings ---------------------------------------------------------------

func _feel() -> void:
	var friends := 0.0
	for other in world.enemies():
		if other != self and other.mood != Mood.BROKEN \
				and other.global_position.distance_to(global_position) < FRIEND_RADIUS:
			friends += other.stats.presence
	senses.vigor = float(hp) / stats.max_hp
	senses.company = clampf(friends / 4.0, 0.0, 1.0)
	senses.dread = clampf(world.dread + shock, 0.0, 1.0)
	if stats.feeds_on_fear:
		senses.dread = 1.0 - senses.dread
	_target_nerve = clampf(
		brain.evaluate(senses.vigor, senses.company, senses.dread) + stats.courage, 0.0, 100.0)


func _update_mood() -> void:
	var before := mood
	match mood:
		Mood.FURIOUS:
			if nerve < FURIOUS_EXIT:
				mood = Mood.STEADY
		Mood.STEADY:
			if nerve > FURIOUS_ENTER:
				mood = Mood.FURIOUS
			elif nerve < SHAKEN_ENTER:
				mood = Mood.SHAKEN
		Mood.SHAKEN:
			if nerve > SHAKEN_EXIT:
				mood = Mood.STEADY
			elif nerve < BROKEN_ENTER:
				mood = Mood.BROKEN
		Mood.BROKEN:
			if nerve > BROKEN_EXIT:
				mood = Mood.SHAKEN
	if mood == before:
		return
	_alert = 0.9
	if mood == Mood.BROKEN:
		_act = Act.MOVE
		_air = 0.0
		collision_mask = 1 # May leave through a gate.
		world.on_enemy_broke(self)
	elif before == Mood.BROKEN:
		_entering = true # Walk back inside before the gates block it again.
		world.fx.word(global_position, tr("W_RALLIED"), Game.BONE)


# --- Behaviour --------------------------------------------------------------

func _move(delta: float) -> void:
	var to_player := world.player.global_position - global_position
	var distance := to_player.length()
	var toward := to_player / maxf(distance, 0.01)
	_face = toward
	if passive and mood != Mood.BROKEN:
		_steer(Vector2.ZERO, 8.0, delta)
		return
	if _entering and mood != Mood.BROKEN:
		_steer((World.FIELD.get_center() - global_position).normalized() * stats.speed, 8.0, delta)
		return

	var wish := Vector2.ZERO
	var speed := stats.speed
	var attack_range := stats.reach * 0.8
	match mood:
		Mood.FURIOUS:
			speed *= 1.45
			wish = toward if distance > attack_range * 0.8 else Vector2.ZERO
		Mood.STEADY:
			var hold := attack_range * 0.8 if _attack_wait <= 0.0 else attack_range + 60.0
			wish = _keep_distance(toward, distance, hold)
		Mood.SHAKEN:
			speed *= 0.9
			# Hangs back, but fights once its back is against a wall.
			var cornered := not World.FIELD.grow(-34).has_point(global_position) and distance < 240.0
			wish = _keep_distance(toward, distance, attack_range * 0.8 if cornered else maxf(210.0, attack_range))
		Mood.BROKEN:
			speed = 172.0
			wish = _flee_direction()
			_face = wish
	_steer((wish + _separation()).limit_length(1.0) * speed, 7.0, delta)

	var start_range := 420.0 if stats.style == EnemyStats.Style.BOSS else attack_range + 8.0
	if mood != Mood.BROKEN and _attack_wait <= 0.0 and distance < start_range \
			and world.may_attack(self):
		_begin_windup(toward, distance)


func _keep_distance(toward: Vector2, distance: float, hold: float) -> Vector2:
	var gap := clampf((distance - hold) / 45.0, -1.0, 1.0)
	var around := toward.orthogonal() * _circle_side * 0.55
	if not World.FIELD.grow(-40).has_point(global_position + around * 60.0):
		_circle_side *= -1.0
	return toward * gap + around * (1.0 - absf(gap) * 0.6)


## Heads for a gate that is close to me and far from the player.
func _flee_direction() -> Vector2:
	var best := World.GATES[0]
	var best_cost := INF
	for gate in World.GATES:
		var cost := global_position.distance_to(gate) - 0.7 * world.player.global_position.distance_to(gate)
		if cost < best_cost:
			best_cost = cost
			best = gate
	return (best - global_position).normalized()


func _separation() -> Vector2:
	var push := Vector2.ZERO
	for other in world.enemies():
		if other == self:
			continue
		var away := global_position - other.global_position
		var space := 27.0 * (stats.size + other.stats.size)
		if away.length() < space:
			push += away.normalized() * (1.0 - away.length() / space) * 1.4
	return push


func _steer(target: Vector2, sharpness: float, delta: float) -> void:
	velocity = velocity.lerp(target, 1.0 - exp(-sharpness * delta))


func _windup_length() -> float:
	var length := stats.windup * (0.72 if mood == Mood.FURIOUS else 1.0)
	if _attack == EnemyStats.Attack.RING:
		length *= 1.35
	return length * (1.15 if world.one_mistake else 1.0)


func _pick_attack(distance: float) -> EnemyStats.Attack:
	var options: Array[EnemyStats.Attack] = []
	for attack in stats.attacks:
		match attack:
			EnemyStats.Attack.SWEEP:
				if distance < stats.reach + 25.0: options.append(attack)
			EnemyStats.Attack.CHARGE, EnemyStats.Attack.LEAP:
				if distance > 95.0: options.append(attack)
			EnemyStats.Attack.RING:
				if not _has_second_wind or distance < 130.0: options.append(attack)
			_:
				options.append(attack)
	return options.pick_random() if not options.is_empty() else stats.attacks[0]


func _begin_windup(toward: Vector2, distance: float) -> void:
	_act = Act.WINDUP
	_attack = _pick_attack(distance)
	_act_time = _windup_length()
	_strike_dir = toward
	_leap_to = world.player.global_position
	Sfx.play("windup", -14.0)


func _windup(delta: float) -> void:
	_steer(Vector2.ZERO, 10.0, delta)
	var tracking := 3.5 if stats.style == EnemyStats.Style.RANGED else 1.2
	var wanted := (world.player.global_position - global_position).angle()
	_strike_dir = Vector2.from_angle(lerp_angle(_strike_dir.angle(), wanted, minf(1.0, tracking * delta)))
	_face = _strike_dir
	if _act_time > _windup_length() * 0.4:
		# The landing spot follows the player, then locks.
		_leap_to = world.player.global_position.clamp(World.FIELD.position + Vector2(40, 50), World.FIELD.end - Vector2(40, 30))
	if _act_time > 0.0:
		return
	_act = Act.STRIKE
	_act_time = 0.14
	match _attack:
		EnemyStats.Attack.SHOT:
			# A frightened archer has shaky hands.
			var shake := 0.28 if mood == Mood.SHAKEN else 0.04
			world.spawn_bolt(global_position, _strike_dir.rotated(randf_range(-shake, shake)), stats.title)
		EnemyStats.Attack.FAN:
			for i in 5:
				world.spawn_bolt(global_position, _strike_dir.rotated((i - 2) * 0.24), stats.title)
		EnemyStats.Attack.RING:
			for i in 12:
				world.spawn_bolt(global_position, _strike_dir.rotated(TAU * (i + 0.5) / 12.0), stats.title)
		EnemyStats.Attack.LEAP:
			_act_time = 0.42
			_leap_from = global_position
			Sfx.play("dash", -2.0)
		EnemyStats.Attack.CHARGE:
			_act_time = 0.5
			Sfx.play("dash", -2.0)
		_:
			Sfx.play("slash", -10.0, 0.2)
			velocity = _strike_dir * 260.0
			_hit_player_in_reach()


func _strike(delta: float) -> void:
	if _attack == EnemyStats.Attack.CHARGE:
		velocity = _strike_dir * 640.0
		if global_position.distance_to(world.player.global_position) < 48.0:
			world.player.hurt(global_position, 420.0, stats.title)
	elif _attack == EnemyStats.Attack.LEAP:
		velocity = Vector2.ZERO
		var t := clampf(1.0 - _act_time / 0.42, 0.0, 1.0)
		global_position = _leap_from.lerp(_leap_to, t)
		_air = sin(t * PI)
	else:
		_steer(Vector2.ZERO, 9.0, delta)
	if _act_time <= 0.0:
		if _attack == EnemyStats.Attack.LEAP:
			_land()
		_act = Act.RECOVER
		_act_time = stats.recover * 0.5
		_attack_wait = stats.recover * randf_range(0.8, 1.6) * (0.5 if mood == Mood.FURIOUS else 1.0)


func _land() -> void:
	_air = 0.0
	world.fx.ring(global_position, LEAP_RADIUS, Game.BLOOD, 0.4)
	world.fx.burst(global_position + Vector2(0, 26), Vector2.ZERO, 18, Color("7a6558"), 320.0)
	world.shake(11.0)
	Sfx.play("kill", 0.0)
	if global_position.distance_to(world.player.global_position) < LEAP_RADIUS:
		world.player.hurt(global_position, 520.0, stats.title)


func _hit_player_in_reach() -> void:
	var to_player := world.player.global_position - global_position
	# Dashing past still counts as passing through the swing.
	var all_round := stats.style == EnemyStats.Style.BOSS or world.player.is_dashing()
	var spread := PI if all_round else deg_to_rad(55)
	if to_player.length() < stats.reach + 8.0 and absf(_strike_dir.angle_to(to_player)) <= spread:
		world.player.hurt(global_position, 420.0, stats.title)


func is_attacking() -> bool:
	return _act == Act.WINDUP or _act == Act.STRIKE


# --- Taking damage ----------------------------------------------------------

## A brave shield bearer stops anything from the front. A scared one lowers it.
func is_guarding() -> bool:
	return stats.gear == EnemyStats.Gear.SHIELD and mood <= Mood.STEADY \
		and _guard_broken <= 0.0 and _act == Act.MOVE


func take_hit(damage: int, dir: Vector2, push := 300.0, heavy := false) -> void:
	if hp <= 0 or _air > 0.0:
		return
	if is_guarding() and absf(_face.angle_to(-dir)) < GUARD_ANGLE:
		velocity = dir * push * 0.6
		frighten(0.06)
		if not heavy:
			world.on_blocked(self, dir)
			return
		_guard_broken = 2.0
		world.guards_broken += 1
		world.fx.word(global_position, tr("W_GUARD"), Game.GOLD)
	var is_boss := stats.style == EnemyStats.Style.BOSS
	hp = 0 if mood == Mood.BROKEN and not is_boss else maxi(hp - damage, 0)
	_flash = 0.12
	if is_boss and _has_second_wind and hp > 0 and hp <= stats.max_hp / 2:
		_has_second_wind = false
		world.on_second_wind(self)
	frighten(0.14 / stats.size)
	if not is_boss:
		velocity = dir * push / (stats.size * stats.size)
		if mood != Mood.BROKEN:
			_act = Act.STAGGER
			_act_time = 0.24
	if hp <= 0:
		world.on_enemy_killed(self, dir)
	else:
		world.on_enemy_hit(self, dir)


func frighten(amount: float) -> void:
	shock = minf(shock + amount, 1.0)
	_think_wait = 0.0


# --- Drawing ----------------------------------------------------------------

func _draw() -> void:
	var color := Game.nerve_color(nerve)
	var figure := stats.size * Ink.FIGURE_SCALE
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * figure)
	Ink.shadow(self, 17.0 * (1.0 - _air * 0.4))
	_draw_nerve_ring(color)
	draw_set_transform(Vector2.ZERO)
	if _act == Act.WINDUP:
		_draw_warning()

	# Scared enemies tremble and crouch.
	var fear := clampf((50.0 - nerve) / 40.0, 0.0, 1.0)
	var tremble := Vector2(randf_range(-1, 1), randf_range(-0.5, 0.5)) * fear * 1.8
	var bob := Vector2(0, absf(sin(_walk)) * -3.0)
	bob.y -= _air * 130.0
	draw_set_transform(tremble + bob, 0.0, Vector2(1.0, lerpf(1.0, 0.88, fear)) * figure)
	var weapon_behind := _face.y < -0.2
	if weapon_behind:
		_draw_weapon()
	if stats.gear == EnemyStats.Gear.BANNER:
		_draw_banner()
	var cloth := stats.cloak if _flash <= 0.0 else Color(1.6, 1.5, 1.4)
	if stats.gear == EnemyStats.Gear.FLAIL:
		_draw_halo()
	elif stats.style == EnemyStats.Style.RANGED:
		_draw_quiver()
	Ink.robe(self, -velocity.x * 0.03, _walk * 2.0, cloth, _trim(), Color("3a2c2a"))
	_draw_armour()
	_draw_mask(color)
	if not weapon_behind:
		_draw_weapon()
	draw_set_transform(Vector2.ZERO)
	if _alert > 0.0:
		_draw_alert(color)

	if _act == Act.STRIKE and _attack in [EnemyStats.Attack.SWING, EnemyStats.Attack.SWEEP]:
		var fade := clampf(_act_time / 0.14, 0.0, 1.0)
		var spread := PI * 0.95 if stats.style == EnemyStats.Style.BOSS else deg_to_rad(55)
		Ink.crescent(self, _strike_dir.angle(), spread, stats.reach * 0.6, stats.reach, Color(Game.BLOOD, fade), Vector2(0, -12))


## Ring on the floor: its length and its colour both show nerve.
func _draw_nerve_ring(color: Color) -> void:
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.45) * stats.size * Ink.FIGURE_SCALE)
	draw_arc(Vector2.ZERO, 27.0, 0.0, TAU, 32, Color(0, 0, 0, 0.5), 5.0, true)
	draw_arc(Vector2.ZERO, 27.0, -PI / 2, -PI / 2 + TAU * maxf(nerve, 1.0) / 100.0, 32, color, 4.0, true)


func _draw_warning() -> void:
	var t := clampf(1.0 - _act_time / _windup_length(), 0.05, 1.0)
	var tint := Color(WARNING, 0.2 + 0.3 * t)
	if _attack == EnemyStats.Attack.LEAP:
		var spot := _leap_to - global_position
		draw_circle(spot, LEAP_RADIUS * t, tint)
		draw_arc(spot, LEAP_RADIUS, 0, TAU, 48, Color(WARNING, 0.9), 3.0, true)
	elif _attack == EnemyStats.Attack.FAN or _attack == EnemyStats.Attack.RING:
		var count := 5 if _attack == EnemyStats.Attack.FAN else 12
		for i in count:
			var turn := (i - 2) * 0.24 if count == 5 else TAU * (i + 0.5) / 12.0
			var dir := _strike_dir.rotated(turn)
			draw_line(Vector2(0, -24) + dir * 40.0, Vector2(0, -24) + dir * (60.0 + 260.0 * t), tint, 2.0 + 2.0 * t, true)
	elif stats.style == EnemyStats.Style.RANGED:
		draw_line(Vector2(0, -24), Vector2(0, -24) + _strike_dir * 420.0 * t, tint, 2.0 + 3.0 * t, true)
	elif _attack == EnemyStats.Attack.CHARGE:
		var side := _strike_dir.orthogonal() * 34.0
		var end := _strike_dir * 330.0 * t
		draw_colored_polygon(PackedVector2Array([side, side + end, end - side, -side]), tint)
	elif stats.style == EnemyStats.Style.BOSS:
		draw_circle(Vector2.ZERO, stats.reach * t, tint)
		draw_arc(Vector2.ZERO, stats.reach, 0, TAU, 48, Color(WARNING, 0.8), 2.5, true)
	else:
		Ink.wedge(self, _strike_dir.angle(), deg_to_rad(55), stats.reach * t, tint)
		draw_arc(Vector2.ZERO, stats.reach, _strike_dir.angle() - deg_to_rad(55), _strike_dir.angle() + deg_to_rad(55), 20, Color(WARNING, 0.8), 2.0, true)


func _draw_mask(color: Color) -> void:
	Ink.hood(self, stats.cloak.darkened(0.1) if _flash <= 0.0 else Color(1.6, 1.5, 1.4), _face * Vector2(4.0, 2.5), _face.y >= -0.55)
	Ink.headgear(self, Vector2(0, -38), 0.098, stats.gear)
	if _face.y < -0.55:
		return # Seen from behind.
	var c := Vector2(0, -37) + _face * Vector2(4.0, 2.5)
	Ink.shape(self, PackedVector2Array([c + Vector2(-8.5, -7), c + Vector2(0, -9.5), c + Vector2(8.5, -7),
		c + Vector2(7, 4), c + Vector2(0, 10), c + Vector2(-7, 4)]), Game.BONE.lerp(color, 0.35), 2.0)
	# Shaded half, cheekbones and nose.
	draw_colored_polygon(PackedVector2Array([c + Vector2(1.5, -8.6), c + Vector2(7.6, -6.4), c + Vector2(6.3, 3.6), c + Vector2(0.5, 9)]), Color(0.12, 0.07, 0.1, 0.26))
	draw_line(c + Vector2(0.4, -2.5), c + Vector2(1.4, 2.2), Color(0.12, 0.07, 0.1, 0.5), 1.1, true)
	for side: float in [-1.0, 1.0]:
		draw_line(c + Vector2(side * 6.4, 1.8), c + Vector2(side * 3.4, 4.2), Color(0.12, 0.07, 0.1, 0.35), 1.0, true)
	draw_line(c + Vector2(-7.2, -5.6), c + Vector2(-1.0, -8.0), Color(1, 1, 1, 0.45), 1.1, true)
	if stats.feeds_on_fear:
		# Zealots paint a red stripe across the mask.
		draw_line(c + Vector2(0, -8), c + Vector2(0, 8), Game.BLOOD, 3.5, true)
	# The face tells you the mood before you read any number.
	var fear := clampf((52.0 - nerve) / 35.0, 0.0, 1.0)
	var rage := clampf((nerve - 62.0) / 18.0, 0.0, 1.0)
	for side: float in [-1.0, 1.0]:
		var eye := c + Vector2(side * 3.6, -1.0)
		Ink.dot(self, eye, lerpf(2.0, 3.3, fear), Game.INK)
		if fear > 0.3:
			Ink.dot(self, eye, 1.0, Game.BONE)
		var tilt := 2.6 * rage - 2.0 * fear
		draw_line(eye + Vector2(-side * 2.8, -2.8 + tilt), eye + Vector2(side * 3.0, -3.6 - tilt * 0.5), Game.INK, 2.0, true)
	if fear > 0.5:
		Ink.ellipse(self, c + Vector2(0, 5.0), Vector2(1.8, 2.6), Game.INK, 10)
	else:
		draw_line(c + Vector2(-2.2, 5), c + Vector2(2.2, 5), Game.INK, 1.6, true)


func _draw_weapon() -> void:
	if mood == Mood.BROKEN:
		return # Dropped it.
	var hand := Vector2(_face.x * 13.0, -17.0 + _face.y * 6.0)
	var angle := _face.angle()
	if stats.style == EnemyStats.Style.RANGED:
		draw_arc(hand, 15.0, angle - 1.2, angle + 1.2, 14, Game.INK, 6.0, true)
		draw_arc(hand, 15.0, angle - 1.2, angle + 1.2, 14, Color("a57c4c"), 3.0, true)
		var pull := 9.0 if _act == Act.WINDUP else 0.0
		draw_polyline(PackedVector2Array([hand + Vector2.from_angle(angle - 1.2) * 15.0,
			hand + _face * (5.0 - pull), hand + Vector2.from_angle(angle + 1.2) * 15.0]), Game.BONE, 1.4, true)
		return
	var swing := 0.8
	if _act == Act.WINDUP:
		swing = -1.9
	elif _act == Act.STRIKE:
		swing = 1.1
	elif mood == Mood.SHAKEN:
		swing = 0.25 # Holds the sword out as a guard.
	if stats.gear == EnemyStats.Gear.AXE:
		_draw_axe(hand, angle + swing)
		return
	if stats.gear == EnemyStats.Gear.STAFF:
		_draw_staff(hand)
		return
	Ink.sword(self, hand, angle + swing, 36.0, Color("a9a6ad"))
	if stats.gear == EnemyStats.Gear.SHIELD:
		_draw_shield()
	elif stats.gear == EnemyStats.Gear.FLAIL:
		Ink.sword(self, hand - _face.orthogonal() * 14.0, angle - swing, 32.0, Color("d9b0a0"))


## Mark over the head when the mood changes.
func _draw_alert(color: Color) -> void:
	var at := Vector2(0, -92.0 * stats.size - 6.0 * ease(_alert / 0.9, 3.0))
	var fade := Color(color, minf(1.0, _alert * 4.0))
	if mood == Mood.FURIOUS:
		Ink.shape(self, PackedVector2Array([at + Vector2(-4, -13), at + Vector2(4, -13), at + Vector2(2, 2), at + Vector2(-2, 2)]), fade, 2.0)
		Ink.dot(self, at + Vector2(0, 8), 3.0, fade)
	elif mood >= Mood.SHAKEN:
		Ink.shape(self, PackedVector2Array([at + Vector2(0, -12), at + Vector2(6, 0), at + Vector2(4, 6), at + Vector2(-4, 6), at + Vector2(-6, 0)]), fade, 2.0)


func _trim() -> Color:
	if stats.style == EnemyStats.Style.BOSS or stats.gear == EnemyStats.Gear.BANNER:
		return Game.GOLD
	return Color("8a7a66") if stats.gear != EnemyStats.Gear.FLAIL else Color("d8b48a")


func _draw_armour() -> void:
	var steel := Color("7d8590")
	match stats.gear:
		EnemyStats.Gear.SHIELD:
			for side: float in [-1.0, 1.0]:
				_draw_pauldron(side, steel, 6.0)
		EnemyStats.Gear.BANNER, EnemyStats.Gear.HORNS, EnemyStats.Gear.AXE:
			# Fur collar and heavy shoulders.
			for side: float in [-1.0, 1.0]:
				_draw_pauldron(side, Game.GOLD.darkened(0.1) if stats.gear != EnemyStats.Gear.AXE else steel.darkened(0.3), 7.0)
			for i in 7:
				Ink.dot(self, Vector2(-9.0 + i * 3.0, -27.0 + absf(i - 3.0) * -0.7), 2.7, Color("6d5a4b").lightened(0.12 * (i % 2)))
		EnemyStats.Gear.STAFF:
			draw_line(Vector2(-6, -30), Vector2(-7, -3), Game.BLOOD, 4.0, true)
			draw_line(Vector2(7, -30), Vector2(9, -3), Game.BLOOD.darkened(0.3), 4.0, true)
		EnemyStats.Gear.NONE:
			if stats.style == EnemyStats.Style.MELEE:
				_draw_pauldron(-1.0, Color("5b4433"), 5.0)


func _draw_pauldron(side: float, color: Color, radius: float) -> void:
	var at := Vector2(side * 11.0, -26.0)
	Ink.dot(self, at, radius + 1.4, Game.INK)
	Ink.dot(self, at, radius, color.darkened(0.25))
	Ink.dot(self, at + Vector2(-1.2, -1.4), radius * 0.62, color.lightened(0.15))


func _draw_quiver() -> void:
	var lean := -signf(_face.x + 0.01)
	var base := Vector2(lean * 9.0, -20.0)
	var up := Vector2(lean * 0.45, -1.0).normalized()
	for i in 3:
		var from := base + Vector2((i - 1) * 2.4, 0)
		draw_line(from, from + up * 26.0, Color("cbb894"), 1.4, true)
		Ink.dot(self, from + up * 26.0, 2.0, Game.BLOOD)
	draw_line(base - up * 6.0, base + up * 13.0, Game.INK, 9.5, true)
	draw_line(base - up * 5.0, base + up * 12.0, Color("6b4a30"), 6.5, true)


## Rays behind a zealot's head. They burn brighter the braver it is.
func _draw_halo() -> void:
	var center := Vector2(0, -40)
	var glow := Game.GOLD.lerp(Game.BLOOD.lightened(0.2), nerve / 100.0)
	for i in 9:
		var dir := Vector2.from_angle(PI + PI * i / 8.0)
		var length := 25.0 if i % 2 == 0 else 20.0
		Ink.shape(self, PackedVector2Array([center + dir * 11.0 + dir.orthogonal() * 2.4, center + dir * length, center + dir * 11.0 - dir.orthogonal() * 2.4]), glow, 1.6)


func _draw_axe(hand: Vector2, angle: float) -> void:
	var dir := Vector2.from_angle(angle)
	var side := dir.orthogonal()
	var tip := hand + dir * 40.0
	draw_line(hand - dir * 12.0, tip, Game.INK, 6.0, true)
	draw_line(hand - dir * 12.0, tip, Color("6b4a30"), 3.0, true)
	for s: float in [-1.0, 1.0]:
		Ink.shape(self, PackedVector2Array([tip - dir * 12.0, tip - dir * 18.0 + side * s * 17.0, tip + side * s * 20.0,
			tip + dir * 5.0 + side * s * 15.0, tip - dir * 2.0]), Color("a9a6ad"), 2.0)


func _draw_staff(hand: Vector2) -> void:
	var x := hand.x + signf(_face.x + 0.01) * 5.0
	draw_line(Vector2(x, 0), Vector2(x, -66), Game.INK, 5.5, true)
	draw_line(Vector2(x, 0), Vector2(x, -66), Game.GOLD, 3.0, true)
	draw_arc(Vector2(x, -74), 8.0, 0, TAU, 20, Game.INK, 6.0, true)
	draw_arc(Vector2(x, -74), 8.0, 0, TAU, 20, Game.GOLD, 3.0, true)
	if _act == Act.WINDUP:
		Ink.dot(self, Vector2(x, -74), 5.0, Game.BLOOD)


func _draw_shield() -> void:
	var up := is_guarding()
	var at := Vector2(_face.x * 15.0, -18.0 + _face.y * 7.0) if up else Vector2(-13.0, -9.0)
	var wide := (0.55 + 0.45 * absf(_face.y)) if up else 0.8
	var rim := PackedVector2Array()
	for p: Vector2 in [Vector2(-13, -15), Vector2(0, -19), Vector2(13, -15), Vector2(12, 4), Vector2(0, 18), Vector2(-12, 4)]:
		rim.append(at + p * Vector2(wide, 1.0))
	Ink.shape(self, rim, Color("54697a"), 2.5)
	draw_line(at + Vector2(0, -16), at + Vector2(0, 14), Game.GOLD, 2.0, true)
	draw_line(at + Vector2(-11 * wide, -4), at + Vector2(11 * wide, -4), Game.GOLD, 2.0, true)


func _draw_banner() -> void:
	draw_line(Vector2(-13, -8), Vector2(-13, -84), Game.INK, 5.0, true)
	draw_line(Vector2(-13, -8), Vector2(-13, -84), Game.GOLD, 2.4, true)
	var wave := sin(Time.get_ticks_msec() * 0.005) * 3.0
	Ink.shape(self, PackedVector2Array([Vector2(-13, -83), Vector2(-40, -80 + wave), Vector2(-33, -70 + wave),
		Vector2(-41, -60 + wave), Vector2(-13, -58)]), Game.BLOOD, 2.0)
