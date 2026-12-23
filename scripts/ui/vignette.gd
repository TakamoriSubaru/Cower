extends TextureRect
## Darkens the screen edges, and reddens them as Dread rises or life runs out.

@export var world: World

var _tint := Color.BLACK


func _ready() -> void:
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0), Color(1, 1, 1, 0.8)])
	gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	var image := GradientTexture2D.new()
	image.gradient = gradient
	image.fill = GradientTexture2D.FILL_RADIAL
	image.fill_from = Vector2(0.5, 0.5)
	image.fill_to = Vector2(1.0, 1.0)
	image.width = 256
	image.height = 144
	texture = image


func _process(delta: float) -> void:
	var target := Color(0, 0, 0, 0.75).lerp(Color(0.34, 0.02, 0.04, 0.85), world.dread)
	if world.player and world.player.max_hp > 1 and world.player.hp <= 2:
		target = target.lerp(Color(0.6, 0.02, 0.04, 1.0), 0.4 + 0.25 * sin(Time.get_ticks_msec() * 0.006))
	_tint = _tint.lerp(target, minf(1.0, 5.0 * delta))
	self_modulate = _tint
