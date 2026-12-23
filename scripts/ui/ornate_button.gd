class_name OrnateButton
extends Button
## Menu button with cut corners. The fill slides in on hover or focus.

var _heat := 0.0


func _ready() -> void:
	mouse_entered.connect(grab_focus)
	pressed.connect(Sfx.play.bind("click", -6.0))


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_heat = move_toward(_heat, 1.0 if has_focus() else 0.0, delta / maxf(Engine.time_scale, 0.05) * 7.0)
	queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	Ink.plate(self, rect, Color(0.1, 0.075, 0.075, 0.92), Color(Game.GOLD, 0.25 + 0.75 * _heat), 10.0)
	if _heat > 0.01:
		Ink.plate(self, Rect2(4, 4, maxf((size.x - 8) * ease(_heat, 0.4), 24.0), size.y - 8), Color(0.5, 0.11, 0.13, 0.95 * _heat), Color(0, 0, 0, 0), 7.0)
		Ink.diamond(self, Vector2(24, size.y / 2.0), 8.0 * _heat, Game.GOLD, 1.5)
	var font := get_theme_font("font")
	var font_size := get_theme_font_size("font_size")
	var baseline := size.y / 2.0 + font.get_ascent(font_size) / 2.0 - font.get_descent(font_size) / 2.0
	draw_string(font, Vector2(24 + 18 * ease(_heat, 0.4), baseline), tr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size,
		Game.BONE.lerp(Color.WHITE, _heat))
