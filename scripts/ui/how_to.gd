extends Control
## "Read their faces": the four moods, drawn with the same mask as the title.

const TITLE_FONT := preload("res://assets/fonts/cinzel_bold.woff2")
const BODY_FONT := preload("res://assets/fonts/spectral.woff2")
const NERVES := [92.0, 60.0, 36.0, 8.0]
const KEYS := ["KEYS_MOVE", "KEYS_SLASH", "KEYS_DASH", "KEYS_ROAR", "KEYS_MIND", "KEYS_PAUSE"]


const BOSSES := ["executioner", "preacher", "warlord"]

@export var world: World

var show_bosses := false


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	if show_bosses:
		_draw_bosses()
		return
	draw_string(TITLE_FONT, Vector2(0, 82), tr("HOW_TITLE"), HORIZONTAL_ALIGNMENT_CENTER, 1280, 46, Game.BONE)
	Ink.divider(self, Vector2(640, 108), 220.0, Game.GOLD)
	for i in 4:
		var rect := Rect2(92 + i * 278, 136, 262, 262)
		var color := Game.nerve_color(NERVES[i])
		Ink.plate(self, rect, Color(0.09, 0.065, 0.068, 0.95), Color(color, 0.6), 16.0)
		Ink.portrait(self, rect.position + Vector2(131, 82), 0.4, NERVES[i], (get_global_mouse_position() - rect.get_center()).limit_length(7.0))
		draw_string(TITLE_FONT, rect.position + Vector2(0, 182), tr("MOOD_%d" % i), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 22, color)
		draw_multiline_string(BODY_FONT, rect.position + Vector2(16, 207), tr("MOOD_%d_TEXT" % i), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 32, 17, 3, Color(Game.BONE, 0.85))
	draw_string(BODY_FONT, Vector2(0, 440), tr("CHOICE_SPARE"), HORIZONTAL_ALIGNMENT_CENTER, 1280, 21, Game.FEAR)
	draw_string(BODY_FONT, Vector2(0, 470), tr("CHOICE_KILL"), HORIZONTAL_ALIGNMENT_CENTER, 1280, 21, Color("e0676b"))
	for i in KEYS.size():
		draw_string(BODY_FONT, Vector2([150, 480, 890][i % 3], 524 + 34 * (i / 3)), tr(KEYS[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(Game.BONE, 0.8))


func _draw_bosses() -> void:
	draw_string(TITLE_FONT, Vector2(0, 82), tr("BOSSES"), HORIZONTAL_ALIGNMENT_CENTER, 1280, 46, Game.BONE)
	Ink.divider(self, Vector2(640, 108), 220.0, Game.GOLD)
	for i in 3:
		var stats: EnemyStats = world.enemy_types[BOSSES[i]]
		var rect := Rect2(92 + i * 372, 136, 352, 390)
		Ink.plate(self, rect, Color(0.09, 0.065, 0.068, 0.95), Color(Game.BLOOD, 0.8), 18.0)
		var face := rect.position + Vector2(176, 148)
		Ink.portrait(self, face, 0.42, 88.0, (get_global_mouse_position() - face).limit_length(7.0), stats.cloak)
		Ink.headgear(self, face, 0.42, stats.gear)
		draw_string(TITLE_FONT, rect.position + Vector2(0, 258), tr(stats.title), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 23, Game.GOLD)
		draw_multiline_string(BODY_FONT, rect.position + Vector2(24, 288), tr(stats.title + "_HOW"), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 48, 18, 4, Color(Game.BONE, 0.88))
	draw_string(BODY_FONT, Vector2(0, 568), tr("BOSS_NOTE"), HORIZONTAL_ALIGNMENT_CENTER, 1280, 20, Color(Game.BONE, 0.8))
