class_name Hud
extends Control
## The bar along the top, the wave banner and the boss bar.
## Listens to signals from the World and never changes it.

const TITLE_FONT := preload("res://assets/fonts/cinzel_bold.woff2")
const BODY_FONT := preload("res://assets/fonts/spectral.woff2")
const HEIGHT := 92.0
const HINT_TIME := 7.0

@export var world: World
@export var mind_view: MindView
@export var tutorial: Tutorial

var _score := 0
var _shown_score := 0.0
var _life := 0
var _life_flash := 0.0
var _banner_wave := 0
var _banner_time := 0.0
var _shown_dread := 0.0


func _ready() -> void:
	world.wave_started.connect(_on_wave_started)
	world.score_changed.connect(func(score): _score = score)
	world.life_changed.connect(_on_life_changed)


func _on_wave_started(number: int) -> void:
	_banner_wave = number
	_banner_time = HINT_TIME


func _on_life_changed(hp: int) -> void:
	if hp < _life:
		_life_flash = 1.0
	_life = hp


func _process(delta: float) -> void:
	_banner_time -= delta
	_life_flash = maxf(0.0, _life_flash - delta * 2.0)
	_shown_dread = lerpf(_shown_dread, world.dread, minf(1.0, 10.0 * delta))
	_shown_score = 0.0 if _score == 0 else lerpf(_shown_score, _score, minf(1.0, 9.0 * delta))
	queue_redraw()


func _draw() -> void:
	if world.player == null:
		return
	draw_rect(Rect2(0, 0, 1280, HEIGHT), Color("120d0e"))
	draw_line(Vector2(0, HEIGHT), Vector2(1280, HEIGHT), Color(Game.GOLD, 0.7), 2.0)
	draw_line(Vector2(0, HEIGHT - 5), Vector2(1280, HEIGHT - 5), Color(Game.GOLD, 0.2), 1.0)
	if world.one_mistake:
		_draw_one_life()
	else:
		_draw_life()
	var dash := 1.0 - world.player.dash_wait / world.player.dash_cooldown()
	var roar := 1.0 - world.player.roar_wait / world.player.roar_cooldown()
	_draw_ability(Vector2(330, 36), "DASH", dash, tr("KEY_DASH"))
	_draw_ability(Vector2(402, 36), "ROAR", roar, tr("KEY_ROAR"))
	_draw_dread()
	_draw_boons()
	_text(TITLE_FONT, Vector2(1240, 42), str(roundi(_shown_score)), 30, Game.BONE, HORIZONTAL_ALIGNMENT_RIGHT)
	var place := tr("TUTORIAL") if world.training else tr("WAVE_OF") % [maxi(world.wave, 1), Waves.LIST.size()]
	_text(BODY_FONT, Vector2(1240, 70), place, 17,
		Color(Game.BONE, 0.7), HORIZONTAL_ALIGNMENT_RIGHT)
	_draw_boss()
	if tutorial.is_running():
		_draw_lesson()
	else:
		_draw_banner()


func _draw_life() -> void:
	for i in world.player.max_hp:
		var full := i < _life
		var color := Game.BLOOD if full else Color("35272a")
		if not full:
			color = color.lerp(Color.WHITE, _life_flash)
		Ink.diamond(self, Vector2(50 + i * 28, 32), 13.0 if full else 10.0, color)
	_draw_mercy()


func _draw_one_life() -> void:
	var alive := _life > 0
	Ink.diamond(self, Vector2(58, 34), 21.0, Game.BLOOD if alive else Color("35272a"))
	Ink.diamond(self, Vector2(58, 34), 9.0, Game.GOLD if alive else Color("35272a"), 1.0)
	_text(TITLE_FONT, Vector2(86, 41), tr("ONE_LABEL"), 17, Game.BONE)
	_draw_mercy()


## Spare this many more to earn something back.
func _draw_mercy() -> void:
	_text(BODY_FONT, Vector2(40, 74), tr("MERCY"), 16, Color(Game.BONE, 0.65))
	for i in world.spared_per_heal():
		var at := Vector2(108 + i * 18, 69)
		draw_circle(at, 6.0, Game.INK, true, -1.0, true)
		draw_circle(at, 4.5, Game.FEAR if i < world.mercy() else Color("2b3338"), true, -1.0, true)


func _draw_ability(at: Vector2, id: String, ready: float, key: String) -> void:
	var is_ready := ready >= 0.999
	draw_circle(at, 25.0, Game.INK, true, -1.0, true)
	draw_circle(at, 22.0, Color("3a1a1c") if is_ready else Color("1f1718"), true, -1.0, true)
	Glyph.paint(self, id, at, 14.0, Game.BONE if is_ready else Color(Game.BONE, 0.35))
	draw_arc(at, 23.5, 0, TAU, 40, Color(Game.BONE, 0.15), 3.0, true)
	draw_arc(at, 23.5, -PI / 2, -PI / 2 + TAU * maxf(ready, 0.01), 40, Game.GOLD if is_ready else Color(Game.BONE, 0.6), 3.0, true)
	_text(BODY_FONT, at + Vector2(0, 42), key, 13, Color(Game.BONE, 0.65), HORIZONTAL_ALIGNMENT_CENTER)


func _draw_dread() -> void:
	var bar := Rect2(478, 26, 324, 16)
	Ink.plate(self, bar.grow(5), Game.INK, Color(Game.GOLD, 0.7), 8.0)
	draw_rect(bar, Color("2c1c1c"))
	var fill := Rect2(bar.position, Vector2(bar.size.x * _shown_dread, bar.size.y))
	draw_rect(fill, Game.BLOOD)
	draw_rect(Rect2(fill.position, Vector2(fill.size.x, 5)), Color(1, 0.5, 0.45, 0.35))
	for i in range(1, 4):
		var x := bar.position.x + bar.size.x * i / 4.0
		draw_line(Vector2(x, bar.position.y), Vector2(x, bar.end.y), Color(Game.INK, 0.6), 2.0)
	Ink.diamond(self, Vector2(fill.end.x, bar.get_center().y), 13.0, Game.GOLD)
	_text(TITLE_FONT, Vector2(640, 72), tr("DREAD"), 18, Game.BONE, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_boons() -> void:
	for i in world.boons.size():
		var at := Vector2(858 + i * 45, 44)
		Ink.diamond(self, at, 25.0, Color("2a1c1a"), 2.0)
		Glyph.paint(self, world.boons[i], at, 11.0, Game.GOLD)


func _draw_boss() -> void:
	var boss := world.boss()
	if boss == null:
		return
	var bar := Rect2(400, 699, 480, 9)
	Ink.plate(self, bar.grow(4), Game.INK, Color(Game.GOLD, 0.6), 5.0)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * boss.hp / boss.stats.max_hp, bar.size.y)), Game.BLOOD)
	_text(TITLE_FONT, Vector2(640, 688), "%s, %s" % [tr(boss.stats.title), tr(Enemy.MOOD_NAMES[boss.mood]).to_lower()],
		18, Game.nerve_color(boss.nerve), HORIZONTAL_ALIGNMENT_CENTER)


func _draw_banner() -> void:
	if _banner_time <= 0.0 or not world.running:
		return
	var age := HINT_TIME - _banner_time
	var fade := minf(age * 4.0, 1.0) * clampf(2.6 - age, 0.0, 1.0)
	if fade > 0.0:
		if _banner_wave in Waves.BOSSES:
			_draw_boss_card(fade, age)
			return
		_text(BODY_FONT, Vector2(640, 232), tr("WAVE_OF") % [_banner_wave, Waves.LIST.size()], 22, Color(Game.GOLD, fade), HORIZONTAL_ALIGNMENT_CENTER)
		_text(TITLE_FONT, Vector2(640, 292), tr("WAVE_%d" % _banner_wave), 56, Color(Game.BONE, fade), HORIZONTAL_ALIGNMENT_CENTER)
		Ink.divider(self, Vector2(640, 318), 260.0 * minf(age * 2.5, 1.0) + 15.0, Color(Game.GOLD, fade))
	if mind_view.visible:
		return # The panel would cover the hint.
	var alpha := minf(age * 3.0, 1.0) * minf(_banner_time * 2.0, 1.0)
	var hint := tr("HINT_%d" % _banner_wave)
	var width := BODY_FONT.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x + 60.0
	Ink.plate(self, Rect2(640 - width / 2, 616, width, 42), Color(0.07, 0.05, 0.052, 0.9 * alpha), Color(Game.GOLD, 0.45 * alpha), 10.0)
	_text(BODY_FONT, Vector2(640, 644), hint, 21, Color(Game.BONE, alpha), HORIZONTAL_ALIGNMENT_CENTER)


func _draw_boss_card(fade: float, age: float) -> void:
	var stats: EnemyStats = world.enemy_types[Waves.BOSSES[_banner_wave]]
	var slide := 1.0 - ease(minf(age * 2.5, 1.0), 0.3)
	draw_rect(Rect2(0, 250, 1280, 210), Color(0.05, 0.02, 0.025, 0.92 * fade))
	for y: float in [250.0, 460.0]:
		draw_line(Vector2(0, y), Vector2(1280, y), Color(Game.BLOOD, fade), 3.0)
	var face := Vector2(330 - 200 * slide, 372)
	if fade > 0.9:
		Ink.portrait(self, face, 0.46, 92.0, Vector2(5, 0), stats.cloak)
		Ink.headgear(self, face, 0.46, stats.gear)
	_text(BODY_FONT, Vector2(480 + 200 * slide, 322), tr("WAVE_OF") % [_banner_wave, Waves.LIST.size()], 22, Color(Game.GOLD, fade))
	_text(TITLE_FONT, Vector2(480 + 200 * slide, 388), tr(stats.title), 62, Color(Game.BONE, fade))


## One tutorial step: the key, what to do, and how far along you are.
func _draw_lesson() -> void:
	var id := tutorial.step_id()
	var key := tr("T_%s_KEY" % id)
	var text := tr("T_%s" % id)
	var key_width := TITLE_FONT.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 32.0
	var goal: int = Tutorial.GOALS[id]
	var width := BODY_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x + key_width + 80.0 + goal * 22.0
	var rect := Rect2(640 - width / 2.0, 606, width, 56)
	var done := tutorial.praise > 0.0
	Ink.plate(self, rect, Color(0.07, 0.05, 0.052, 0.95), Game.GOLD if done else Color(Game.GOLD, 0.6), 12.0, 2.5 if done else 1.5)
	Ink.plate(self, Rect2(rect.position + Vector2(14, 11), Vector2(key_width, 34)), Color("3a1a1c"), Game.GOLD, 7.0)
	draw_string(TITLE_FONT, rect.position + Vector2(14, 35), key, HORIZONTAL_ALIGNMENT_CENTER, key_width, 20, Game.BONE)
	draw_string(BODY_FONT, rect.position + Vector2(key_width + 32, 35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Game.BONE)
	for i in goal:
		var filled := done or i < tutorial.progress
		Ink.diamond(self, Vector2(rect.end.x - 26 - (goal - 1 - i) * 22, rect.get_center().y), 9.0, Game.GOLD if filled else Color("35272a"), 1.5)
	for i in Tutorial.STEPS.size():
		var at := Vector2(640 + (i - (Tutorial.STEPS.size() - 1) / 2.0) * 20, 590)
		draw_circle(at, 4.0, Game.GOLD if i <= tutorial.step else Color(Game.BONE, 0.25), true, -1.0, true)


func _text(font: Font, at: Vector2, text: String, font_size: int, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	if align == HORIZONTAL_ALIGNMENT_CENTER:
		at.x -= width / 2.0
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		at.x -= width
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 6, Color(Game.INK, color.a))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
