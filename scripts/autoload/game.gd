extends Node
## Shared palette, saved settings and the input map.

const INK := Color("0e0b0b")
const FLOOR := Color("43342e")
const GOLD := Color("c9a24a")
const BLOOD := Color("c22a30")
const BONE := Color("e8dcc4")
const FEAR := Color("7fb8d0")

const SAVE_PATH := "user://cower.cfg"

var best_score := 0
var tutorial_done := false
var music_volume := 0.7
var sound_volume := 0.8
var shake := true
var language := "en"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bind_inputs()
	for bus: String in ["Music", "Sound"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	language = "id" if OS.get_locale_language() == "id" else "en"
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		best_score = cfg.get_value("save", "best_score", 0)
		tutorial_done = cfg.get_value("save", "tutorial_done", false)
		music_volume = cfg.get_value("settings", "music", music_volume)
		sound_volume = cfg.get_value("settings", "sound", sound_volume)
		shake = cfg.get_value("settings", "shake", shake)
		language = cfg.get_value("settings", "language", language)
	set_music(music_volume)
	set_sound(sound_volume)
	TranslationServer.set_locale(language)


func set_music(value: float) -> void:
	music_volume = value
	_set_bus("Music", value)


func set_sound(value: float) -> void:
	sound_volume = value
	_set_bus("Sound", value)


func _set_bus(bus: String, value: float) -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(bus), linear_to_db(maxf(value, 0.0001)))


func toggle_language() -> void:
	language = "en" if language == "id" else "id"
	TranslationServer.set_locale(language)


## Returns true when this is a new best.
func submit_score(score: int) -> bool:
	var is_best := score > best_score
	best_score = maxi(score, best_score)
	save()
	return is_best


func is_fullscreen() -> bool:
	return get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]


## The editor's Game tab holds the window, so it cannot go fullscreen there.
func can_fullscreen() -> bool:
	return not Engine.is_embedded_in_editor()


## Browsers only allow this straight after a click or key press.
func toggle_fullscreen() -> void:
	if can_fullscreen():
		get_window().mode = Window.MODE_WINDOWED if is_fullscreen() else Window.MODE_FULLSCREEN


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("save", "best_score", best_score)
	cfg.set_value("save", "tutorial_done", tutorial_done)
	cfg.set_value("settings", "music", music_volume)
	cfg.set_value("settings", "sound", sound_volume)
	cfg.set_value("settings", "shake", shake)
	cfg.set_value("settings", "language", language)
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
	_bind("fullscreen", [_key(KEY_F11), _key(KEY_F)])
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
