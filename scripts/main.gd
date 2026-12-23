extends Node
## Switches between the title, the fight and the menus.

enum State { TITLE, FIGHT, PAUSED, ENDED, BOON, HOW, SETTINGS, MODE }

const MIND_VIEW_SPEED := 0.2

var _state := State.TITLE
var _before_settings := State.TITLE

@onready var _world: World = $World
@onready var _tutorial: Tutorial = $World/Tutorial
@onready var _mind_view: MindView = %MindView
@onready var _screens := {
	State.TITLE: %Title, State.PAUSED: %Pause, State.ENDED: %Results,
	State.BOON: %Boon, State.HOW: %How, State.SETTINGS: %Settings,
	State.MODE: %Mode,
}
@onready var _cards: Array[BoonCard] = [%Card1, %Card2, %Card3]


func _ready() -> void:
	_world.finished.connect(_on_fight_finished)
	_world.boon_offered.connect(_on_boon_offered)
	%PlayButton.pressed.connect(_set_state.bind(State.MODE))
	%TutorialButton.pressed.connect(_start_tutorial)
	_tutorial.finished.connect(_on_tutorial_finished)
	%OneCard.id = "ONE"
	%SixCard.id = "SIX"
	%SixCard.number = 2
	%OneCard.pressed.connect(_start_fight.bind(true))
	%SixCard.pressed.connect(_start_fight.bind(false))
	%ModeBackButton.pressed.connect(_set_state.bind(State.TITLE))
	%RetryButton.pressed.connect(_retry)
	%BossesButton.pressed.connect(_flip_how_page)
	%HowButton.pressed.connect(_set_state.bind(State.HOW))
	%HowBackButton.pressed.connect(_set_state.bind(State.TITLE))
	%QuitButton.pressed.connect(get_tree().quit)
	%QuitButton.visible = not OS.has_feature("web")
	%ResumeButton.pressed.connect(_set_state.bind(State.FIGHT))
	for button: Button in [%RestartButton, %AgainButton]:
		button.pressed.connect(_restart)
	for button: Button in [%PauseTitleButton, %ResultsTitleButton]:
		button.pressed.connect(_to_title)
	for button: Button in [%SettingsButton, %PauseSettingsButton]:
		button.pressed.connect(_open_settings)
	for i in _cards.size():
		_cards[i].number = i + 1
		_cards[i].pressed.connect(_pick_boon.bind(i))
	_connect_settings()
	_to_title()


func _process(_delta: float) -> void:
	var speed := 1.0
	if _state == State.FIGHT:
		speed = _world.time_speed()
		if _mind_view.visible:
			speed = minf(speed, MIND_VIEW_SPEED)
	if _tutorial.is_running() and _tutorial.step_id() == "DONE":
		_mind_view.hide()
	_world.mind_open = _mind_view.visible
	Engine.time_scale = speed
	Sfx.set_intensity(0.35 + 0.65 * _world.dread if _state == State.FIGHT else 0.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("fullscreen"):
		Game.toggle_fullscreen()
	elif event.is_action_pressed("pause"):
		match _state:
			State.FIGHT: _set_state(State.PAUSED)
			State.PAUSED: _set_state(State.FIGHT)
			State.HOW, State.MODE: _set_state(State.TITLE)
			State.SETTINGS: _close_settings()
	elif event.is_action_pressed("mind_view") and _state == State.FIGHT:
		_mind_view.visible = not _mind_view.visible
	elif _state == State.MODE and event is InputEventKey and event.pressed and event.physical_keycode in [KEY_1, KEY_2]:
		_start_fight(event.physical_keycode == KEY_1)
	elif _state == State.BOON and event is InputEventKey and event.pressed:
		var index: int = event.physical_keycode - KEY_1
		if index >= 0 and index < _cards.size():
			_pick_boon(index)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _state == State.FIGHT:
		_set_state(State.PAUSED)


# --- Flow -------------------------------------------------------------------

func _start_fight(one_mistake: bool) -> void:
	_world.start(one_mistake)
	_enter_arena()


func _start_tutorial() -> void:
	_world.start(false, true)
	_tutorial.begin()
	_enter_arena()


func _restart() -> void:
	if _world.training:
		_start_tutorial()
	else:
		_start_fight(_world.one_mistake)


func _retry() -> void:
	_world.retry()
	_enter_arena()


func _enter_arena() -> void:
	_mind_view.hide()
	_set_state(State.FIGHT)
	_raise_curtain()


func _on_tutorial_finished() -> void:
	Game.tutorial_done = true
	Game.save()
	_world.clear()
	_mind_view.hide()
	_set_state(State.MODE)


func _flip_how_page() -> void:
	%Page.show_bosses = not %Page.show_bosses
	%BossesButton.text = "MOODS" if %Page.show_bosses else "BOSSES"


func _to_title() -> void:
	_world.clear()
	_mind_view.hide()
	_set_state(State.TITLE)
	_raise_curtain()


func _on_boon_offered(ids: Array[String]) -> void:
	await get_tree().create_timer(0.8).timeout
	if not _world.running or _state == State.TITLE:
		return
	for i in _cards.size():
		_cards[i].id = ids[i]
	_mind_view.hide()
	_set_state(State.BOON)


func _pick_boon(index: int) -> void:
	if _state != State.BOON:
		return
	_set_state(State.FIGHT)
	_world.take_boon(_cards[index].id)


func _on_fight_finished(won: bool) -> void:
	_mind_view.hide()
	Sfx.play("win" if won else "lose", -2.0, 0.0)
	await get_tree().create_timer(1.4).timeout
	if _state != State.FIGHT or _world.running:
		return # The player restarted or quit while we were waiting.
	var is_best := Game.submit_score(_world.score)
	%ResultTitle.text = _result_title(won)
	%ResultStory.text = _result_story(won)
	%ResultScore.text = str(_world.score) + ("   " + tr("NEW_BEST") if is_best else "")
	%KilledValue.text = str(_world.kills)
	%ExecutedValue.text = str(_world.executed)
	%SparedValue.text = str(_world.spared)
	%CloseValue.text = str(_world.close_calls)
	%FallsValue.text = str(_world.falls)
	%RetryButton.visible = not won
	%Graph.values = _world.nerve_history
	_set_state(State.ENDED)


func _result_title(won: bool) -> String:
	if not won:
		return tr("END_LOST")
	if _world.spared > _world.kills:
		return tr("END_MERCIFUL")
	if _world.executed * 3 > _world.kills:
		return tr("END_BUTCHER")
	return tr("END_UNNERVING")


func _result_story(won: bool) -> String:
	if not won:
		return tr("KILLED_BY") % [tr(_world.killer), _world.wave]
	return tr("END_RAN") if _world.warlord_ran else tr("END_STOOD")


# --- Settings ---------------------------------------------------------------

func _connect_settings() -> void:
	%MusicSlider.set_value_no_signal(Game.music_volume)
	%SoundSlider.set_value_no_signal(Game.sound_volume)
	%MusicSlider.value_changed.connect(Game.set_music)
	%SoundSlider.value_changed.connect(Game.set_sound)
	%SoundSlider.drag_ended.connect(func(_changed): Sfx.play("hit"))
	%ShakeButton.pressed.connect(func(): Game.shake = not Game.shake; _refresh_settings())
	%FullButton.pressed.connect(Game.toggle_fullscreen)
	get_window().size_changed.connect(_refresh_settings)
	%LanguageButton.pressed.connect(func(): Game.toggle_language(); _refresh_settings())
	%SettingsBackButton.pressed.connect(_close_settings)


func _open_settings() -> void:
	_before_settings = _state
	_refresh_settings()
	_set_state(State.SETTINGS)


func _close_settings() -> void:
	Game.save()
	_set_state(_before_settings)


func _refresh_settings() -> void:
	%ShakeButton.text = "SHAKE_ON" if Game.shake else "SHAKE_OFF"
	%FullButton.disabled = not Game.can_fullscreen()
	if %FullButton.disabled:
		%FullButton.text = "FULL_EDITOR"
	else:
		%FullButton.text = "FULL_ON" if Game.is_fullscreen() else "FULL_OFF"


# --- Screens ----------------------------------------------------------------

func _set_state(state: State) -> void:
	_state = state
	get_tree().paused = state != State.FIGHT
	for key: State in _screens:
		_screens[key].visible = key == state
	var in_menu := state in [State.TITLE, State.HOW, State.MODE] or (state == State.SETTINGS and _before_settings == State.TITLE)
	%Hud.visible = not in_menu and state not in [State.BOON, State.ENDED]
	%TitleScene.visible = in_menu
	%TitleScene.dim = 0.0 if state == State.TITLE else 1.0
	%Shade.visible = state != State.FIGHT and not in_menu
	%Best.text = tr("BEST") % Game.best_score if Game.best_score > 0 else ""
	if state == State.FIGHT:
		get_viewport().gui_release_focus()
		return
	var first: Control = {
		State.TITLE: %PlayButton if Game.tutorial_done else %TutorialButton, State.PAUSED: %ResumeButton, State.ENDED: %RetryButton if %RetryButton.visible else %AgainButton,
		State.BOON: %Card2, State.HOW: %HowBackButton, State.SETTINGS: %SettingsBackButton,
		State.MODE: %OneCard,
	}[state]
	first.grab_focus()
	var screen: Control = _screens[state]
	screen.modulate.a = 0.0
	create_tween().set_ignore_time_scale().tween_property(screen, "modulate:a", 1.0, 0.22)


func _raise_curtain() -> void:
	%Curtain.color.a = 1.0
	create_tween().set_ignore_time_scale().tween_property(%Curtain, "color:a", 0.0, 0.45)
