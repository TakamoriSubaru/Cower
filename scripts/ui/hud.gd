class_name Hud
extends Control
## Life, Dread, score and the wave banner.
## Listens to signals from the World and never changes it.

const TITLE_FONT := preload("res://assets/fonts/cinzel_bold.woff2")
const BODY_FONT := preload("res://assets/fonts/spectral.woff2")
const ROMAN := ["", "I", "II", "III", "IV", "V", "VI", "VII", "VIII"]
const HINT_TIME := 6.5

@export var world: World

var _score := 0
var _life := 0
var _banner := ""
var _hint := ""
var _banner_time := 0.0
var _shown_dread := 0.0


func _ready() -> void:
	world.wave_started.connect(_on_wave_started)
	world.score_changed.connect(func(score): _score = score)
	world.life_changed.connect(func(hp): _life = hp)


func _on_wave_started(number: int, hint: String) -> void:
	_banner = "Wave %s" % ROMAN[number]
	_hint = hint
	_banner_time = HINT_TIME


func _process(delta: float) -> void:
	_banner_time -= delta
	_shown_dread = lerpf(_shown_dread, world.dread, minf(1.0, 10.0 * delta))
	queue_redraw()


func _draw() -> void:
	if world.player == null:
		return
	_draw_life()
	_draw_dread()
	_text(TITLE_FONT, Vector2(1216, 50), str(_score), 30, Game.BONE, HORIZONTAL_ALIGNMENT_RIGHT)
	_text(BODY_FONT, Vector2(1216, 76), "wave %d of %d" % [maxi(world.wave, 1), Waves.LIST.size()], 17,
		Color(Game.BONE, 0.75), HORIZONTAL_ALIGNMENT_RIGHT)
	_draw_boss()
	_draw_banner()


func _draw_life() -> void:
	for i in Player.MAX_HP:
		_diamond(Vector2(78 + i * 28, 40), 12.0, Game.BLOOD if i < _life else Color("3a2b2b"))
	var ready := 1.0 - world.player.roar_wait / Player.ROAR_COOLDOWN
	var color := Game.GOLD if ready >= 1.0 else Color(Game.BONE, 0.5)
	_text(BODY_FONT, Vector2(66, 79), "roar", 17, color)
	draw_rect(Rect2(106, 70, 126, 6), Game.INK)
	draw_rect(Rect2(106, 70, 126 * ready, 6), color)


func _draw_dread() -> void:
	var bar := Rect2(450, 30, 380, 14)
	draw_rect(bar.grow(3), Game.INK)
	draw_rect(bar, Color("33211f"))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * _shown_dread, bar.size.y)), Game.BLOOD)
	draw_rect(bar.grow(3), Color(Game.GOLD, 0.6), false, 1.5)
	_diamond(Vector2(bar.position.x + bar.size.x * _shown_dread, bar.get_center().y), 11.0, Game.GOLD)
	_text(TITLE_FONT, Vector2(640, 70), "Dread", 18, Game.BONE, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_boss() -> void:
	var boss := world.boss()
	if boss == null:
		return
	var bar := Rect2(400, 698, 480, 9)
	draw_rect(bar.grow(3), Game.INK)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * boss.hp / boss.stats.max_hp, bar.size.y)), Game.BLOOD)
	_text(TITLE_FONT, Vector2(640, 690), "%s, %s" % [boss.stats.title, Enemy.MOOD_NAMES[boss.mood].to_lower()],
		18, Game.nerve_color(boss.nerve), HORIZONTAL_ALIGNMENT_CENTER)


func _draw_banner() -> void:
	if _banner_time <= 0.0 or not world.running:
		return
	var age := HINT_TIME - _banner_time
	var title_alpha := minf(age * 4.0, 1.0) * clampf(2.4 - age, 0.0, 1.0)
	if title_alpha > 0.0:
		_text(TITLE_FONT, Vector2(640, 250), _banner, 64, Color(Game.BONE, title_alpha), HORIZONTAL_ALIGNMENT_CENTER)
	var alpha := minf(age * 3.0, 1.0) * minf(_banner_time * 2.0, 1.0)
	var width := BODY_FONT.get_string_size(_hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x + 48.0
	draw_rect(Rect2(640 - width / 2, 618, width, 38), Color(Game.INK, 0.8 * alpha))
	_text(BODY_FONT, Vector2(640, 644), _hint, 21, Color(Game.BONE, alpha), HORIZONTAL_ALIGNMENT_CENTER)


func _diamond(at: Vector2, radius: float, color: Color) -> void:
	Ink.shape(self, PackedVector2Array([at + Vector2(0, -radius), at + Vector2(radius * 0.75, 0),
		at + Vector2(0, radius), at + Vector2(-radius * 0.75, 0)]), color, 2.5)


func _text(font: Font, at: Vector2, text: String, font_size: int, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	if align == HORIZONTAL_ALIGNMENT_CENTER:
		at.x -= width / 2.0
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		at.x -= width
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 6, Color(Game.INK, color.a))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
