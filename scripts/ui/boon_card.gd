class_name BoonCard
extends Button
## One of the three rumours offered between waves.

const TITLE_FONT := preload("res://assets/fonts/cinzel_bold.woff2")
const BODY_FONT := preload("res://assets/fonts/spectral.woff2")

var id := "LUNGS":
	set(value):
		id = value
		queue_redraw()
var number := 1

var _heat := 0.0


func _ready() -> void:
	mouse_entered.connect(grab_focus)


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_heat = move_toward(_heat, 1.0 if has_focus() else 0.0, delta * 6.0)
		queue_redraw()


func _draw() -> void:
	var lift := Vector2(0, -12.0 * ease(_heat, 0.4))
	var rect := Rect2(lift, size)
	Ink.plate(self, rect, Color("171011").lerp(Color("321316"), _heat), Color(Game.GOLD, 0.35 + 0.65 * _heat), 20.0, 1.5 + _heat)
	Ink.plate(self, rect.grow(-8), Color(0, 0, 0, 0), Color(Game.GOLD, 0.12 + 0.2 * _heat), 15.0, 1.0)
	var middle := size.x / 2.0
	var icon := Vector2(middle, 96) + lift
	draw_circle(icon, 50.0, Game.INK, true, -1.0, true)
	draw_arc(icon, 50.0, 0, TAU, 48, Color(Game.GOLD, 0.5 + 0.5 * _heat), 2.0, true)
	Glyph.paint(self, id, icon, 32.0, Game.GOLD.lerp(Color.WHITE, 0.35 * _heat))
	draw_multiline_string(TITLE_FONT, Vector2(22, 192) + lift, tr(id), HORIZONTAL_ALIGNMENT_CENTER, size.x - 44, 21, 2, Game.BONE)
	Ink.divider(self, Vector2(middle, 236) + lift, 90.0, Color(Game.GOLD, 0.7))
	draw_multiline_string(BODY_FONT, Vector2(26, 272) + lift, tr(id + "_TEXT"), HORIZONTAL_ALIGNMENT_CENTER, size.x - 52, 19, 3, Color(Game.BONE, 0.85))
	draw_string(BODY_FONT, Vector2(0, size.y - 18) + lift, str(number), HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, Color(Game.GOLD, 0.6))
