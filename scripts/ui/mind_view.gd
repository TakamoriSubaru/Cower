class_name MindView
extends Control
## Shows how the fuzzy system decides one enemy's nerve, live.
## Follows whichever enemy is closest to the mouse. main.gd slows time while open.

const FONT := preload("res://assets/fonts/spectral.woff2")
const TITLE_FONT := preload("res://assets/fonts/cinzel_bold.woff2")
const PANEL := Rect2(0, 0, 316, 494)
const SET_COLORS := [Game.FEAR, Game.BONE, Game.BLOOD]

@export var world: World


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	for enemy in world.enemies():
		_label(enemy)
	var target := _closest_to_mouse()
	if target == null:
		return
	draw_arc(target.global_position + Vector2(0, -27) * target.stats.size, 52.0 * target.stats.size, 0, TAU, 40, Game.GOLD, 2.0, true)
	# Keep the panel on the side of the screen away from the target.
	var on_left := target.global_position.x > 640.0
	draw_set_transform(Vector2(66 if on_left else 1280 - 66 - PANEL.size.x, 160))
	_panel(target)
	draw_set_transform(Vector2.ZERO)


func _closest_to_mouse() -> Enemy:
	var mouse := get_global_mouse_position()
	var best: Enemy = null
	for enemy in world.enemies():
		if best == null or enemy.global_position.distance_to(mouse) < best.global_position.distance_to(mouse):
			best = enemy
	return best


func _label(enemy: Enemy) -> void:
	var at := enemy.global_position + Vector2(-12, -84 * enemy.stats.size)
	var text := str(roundi(enemy.nerve))
	draw_string_outline(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 7, Game.INK)
	draw_string(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Game.nerve_color(enemy.nerve))


func _panel(enemy: Enemy) -> void:
	Ink.plate(self, PANEL, Color(0.055, 0.042, 0.044, 0.96), Color(Game.GOLD, 0.7), 14.0)
	draw_string(TITLE_FONT, Vector2(18, 32), tr(enemy.stats.title), HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Game.BONE)
	draw_string(FONT, Vector2(18, 32), tr(Enemy.MOOD_NAMES[enemy.mood]), HORIZONTAL_ALIGNMENT_RIGHT, 280, 19, Game.nerve_color(enemy.nerve))

	var y := 50.0
	for input: String in FuzzyNerve.INPUTS:
		_membership_graph(Rect2(18, y + 20, 280, 38), input, enemy.senses[input], enemy.stats.feeds_on_fear)
		y += 82.0

	draw_string(FONT, Vector2(18, y + 16), tr("MIND_RULES"), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(Game.BONE, 0.65))
	draw_string(FONT, Vector2(18, y + 16), tr("MIND_NERVE"), HORIZONTAL_ALIGNMENT_RIGHT, 280, 15, Color(Game.BONE, 0.65))
	y += 24.0
	var fired := Enemy.brain.explain(enemy.senses.vigor, enemy.senses.company, enemy.senses.dread)
	for rule in fired.slice(0, 4):
		draw_rect(Rect2(18, y, 280, 21), Color("1f1818"))
		draw_rect(Rect2(18, y, 280 * rule.strength, 21), Color(Game.GOLD, 0.35))
		draw_string(FONT, Vector2(24, y + 16), ", ".join(rule.labels.map(func(key): return tr(key))), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Game.BONE)
		draw_string(FONT, Vector2(18, y + 16), str(roundi(rule.nerve)), HORIZONTAL_ALIGNMENT_RIGHT, 274, 15, Game.nerve_color(rule.nerve))
		y += 24.0

	y = 440.0
	var result := tr("MIND_AVERAGE")
	if enemy.stats.courage != 0.0:
		result += ", " + tr("MIND_COURAGE") % enemy.stats.courage
	draw_string(FONT, Vector2(18, y), result, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(Game.BONE, 0.65))
	for i in 56:
		draw_rect(Rect2(18 + i * 5, y + 12, 5, 12), Game.nerve_color(i / 56.0 * 100.0).darkened(0.25))
	var x := 18.0 + 280.0 * enemy.nerve / 100.0
	draw_line(Vector2(x, y + 7), Vector2(x, y + 29), Game.INK, 7.0)
	draw_line(Vector2(x, y + 8), Vector2(x, y + 28), Color.WHITE, 3.0)


func _membership_graph(area: Rect2, input: String, value: float, fed: bool) -> void:
	var title := "MIND_FED" if fed and input == "dread" else "MIND_" + input.to_upper()
	var labels: Array = FuzzyNerve.LABELS[input]
	draw_string(FONT, area.position + Vector2(0, -5), tr(title), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Game.BONE)
	draw_string(FONT, area.position + Vector2(0, -5), "%.2f" % value, HORIZONTAL_ALIGNMENT_RIGHT, area.size.x, 16, Game.GOLD)
	draw_rect(area, Color("1f1818"))
	var degrees := FuzzyNerve.fuzzify(value)
	for i in 3:
		# For vigor and company "high" is brave, for dread it is the other way round.
		var color: Color = SET_COLORS[2 - i if input == "dread" else i]
		var line := PackedVector2Array()
		for step in 21:
			var x := step / 20.0
			line.append(area.position + Vector2(x * area.size.x, area.size.y * (1.0 - FuzzyNerve.triangle(x, FuzzyNerve.SETS[i]))))
		draw_polyline(line, Color(color, 0.35 + 0.65 * degrees[i]), 2.0, true)
		var align: HorizontalAlignment = [HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_CENTER, HORIZONTAL_ALIGNMENT_RIGHT][i]
		draw_string(FONT, area.position + Vector2(0, area.size.y + 14), tr(labels[i]), align, area.size.x, 13, Color(color, 0.45 + 0.55 * degrees[i]))
	var marker := area.position.x + value * area.size.x
	draw_line(Vector2(marker, area.position.y), Vector2(marker, area.end.y), Game.GOLD, 2.0)
	for i in 3:
		if degrees[i] > 0.0:
			Ink.dot(self, Vector2(marker, area.position.y + area.size.y * (1.0 - degrees[i])), 4.0, Game.GOLD)
