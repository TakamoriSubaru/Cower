extends Node2D
## Flames, their glow, and the light from the tall windows. Uses additive blending (set on the node), and burns
## low when Dread is high.

@export var world: World

const WINDOWS := preload("res://assets/art/windows.png")
## Moonlight, then dusk, then blood. One colour for each boss's third of the game.
const ACTS: Array[Color] = [Color(0.17, 0.27, 0.40), Color(0.42, 0.27, 0.10), Color(0.30, 0.08, 0.13)]

var _light := ACTS[0]
var _glow := GradientTexture2D.new()
var _time := 0.0


func _ready() -> void:
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(1, 0.62, 0.25, 0.42), Color(0.7, 0.3, 0.1, 0.12), Color(0, 0, 0, 0)])
	gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	_glow.gradient = gradient
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(1.0, 0.5)
	_glow.width = 128
	_glow.height = 128


func _process(delta: float) -> void:
	_time += delta
	var act := clampi((world.wave - 1) / 4, 0, 2)
	_light = _light.lerp(ACTS[act], minf(1.0, delta * 1.2))
	queue_redraw()


func _draw() -> void:
	draw_texture_rect(WINDOWS, Rect2(0, 0, 1280, 720), false, _light * (1.0 + 0.06 * sin(_time * 0.7)))
	var strength := 1.0 - 0.5 * world.dread
	for torch in Arena.torches():
		var flicker := 1.0 + 0.07 * sin(_time * 11.0 + torch.x) + 0.05 * sin(_time * 23.0 + torch.x * 2.0)
		var size := Vector2(430, 330) * flicker
		draw_texture_rect(_glow, Rect2(torch - size / 2.0 + Vector2(0, 30), size), false, Color(1, 1, 1, strength))
		for i in 3:
			var height := (24.0 - i * 7.0) * flicker * (0.6 + 0.4 * strength)
			var sway := sin(_time * 9.0 + torch.x + i) * 2.5
			draw_colored_polygon(PackedVector2Array([torch + Vector2(-6 + i * 1.6, 2), torch + Vector2(-4 + i, -height * 0.45),
				torch + Vector2(sway, -height), torch + Vector2(4 - i, -height * 0.45), torch + Vector2(6 - i * 1.6, 2)]),
				[Color(0.8, 0.25, 0.08), Color(0.6, 0.35, 0.08), Color(0.5, 0.45, 0.3)][i])
	for candle in Arena.CANDLES:
		for i in 3:
			var at := candle + Vector2((i - 1) * 8.0, [-8.0, -2.0, -13.0][i])
			var sway := sin(_time * 8.0 + candle.x + i * 2.0)
			draw_colored_polygon(PackedVector2Array([at + Vector2(-2, 0), at + Vector2(sway, -8.0 - sway), at + Vector2(2, 0), at + Vector2(0, 1.5)]), Color(0.9, 0.5, 0.15))
		draw_texture_rect(_glow, Rect2(candle - Vector2(60, 56), Vector2(120, 104)), false, Color(1, 1, 1, 0.7 * strength))
