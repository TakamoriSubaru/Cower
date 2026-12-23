extends Node
## Shared palette, saved settings and the input map.

const INK := Color("0e0b0b")
const FLOOR := Color("43342e")
const GOLD := Color("c9a24a")
const BLOOD := Color("c22a30")
const BONE := Color("e8dcc4")
const FEAR := Color("7fb8d0")

const SAVE_PATH := "user://unnerve.cfg"

var best_score := 0
var volume := 0.8


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bind_inputs()
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		best_score = cfg.get_value("save", "best_score", 0)
		volume = cfg.get_value("settings", "volume", 0.8)
	set_volume(volume)


func set_volume(value: float) -> void:
	volume = clampf(value, 0.0, 1.0)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))


## Returns true when this is a new best.
func submit_score(score: int) -> bool:
	var is_best := score > best_score
	best_score = maxi(score, best_score)
	save()
	return is_best


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("save", "best_score", best_score)
	cfg.set_value("settings", "volume", volume)
	cfg.save(SAVE_PATH)


## Colour that matches how brave an enemy feels (0 = terrified, 100 = furious).
func nerve_color(nerve: float) -> Color:
	if nerve < 50.0:
		return FEAR.lerp(BONE, clampf((nerve - 20.0) / 30.0, 0.0, 1.0))
	return BONE.lerp(BLOOD, clampf((nerve - 60.0) / 22.0, 0.0, 1.0))


func _bind_inputs() -> void:
	_bind("move_left", [_key(KEY_A), _key(KEY_LEFT)])
	_bind("move_right", [_key(KEY_D), _key(KEY_RIGHT)])
	_bind("move_up", [_key(KEY_W), _key(KEY_UP)])
	_bind("move_down", [_key(KEY_S), _key(KEY_DOWN)])
	_bind("slash", [_mouse(MOUSE_BUTTON_LEFT), _key(KEY_J)])
	_bind("roar", [_mouse(MOUSE_BUTTON_RIGHT), _key(KEY_E), _key(KEY_K)])
	_bind("dash", [_key(KEY_SPACE), _key(KEY_SHIFT)])
	_bind("mind_view", [_key(KEY_TAB), _key(KEY_Q)])
	_bind("pause", [_key(KEY_ESCAPE), _key(KEY_P)])


func _bind(action: String, events: Array) -> void:
	InputMap.add_action(action)
	for event: InputEvent in events:
		InputMap.action_add_event(action, event)


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	return event


func _mouse(button: MouseButton) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = button
	return event
