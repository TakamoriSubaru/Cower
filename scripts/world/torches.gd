extends Node2D
## Flames and their glow. Uses additive blending (set on the node), and burns
## low when Dread is high.

@export var world: World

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
	queue_redraw()


func _draw() -> void:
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
