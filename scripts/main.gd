extends Node
## Switches between the title, the fight, the pause menu and the results.

enum State { TITLE, FIGHT, PAUSED, ENDED }

const MIND_VIEW_SPEED := 0.2

var _state := State.TITLE

@onready var _world: World = $World
@onready var _hud: Hud = %Hud
@onready var _mind_view: MindView = %MindView
@onready var _shade: ColorRect = %Shade
@onready var _title: Control = %Title
@onready var _pause: Control = %Pause
@onready var _results: Control = %Results


func _ready() -> void:
	_world.finished.connect(_on_fight_finished)
	%PlayButton.pressed.connect(_start_fight)
	%ResumeButton.pressed.connect(_set_state.bind(State.FIGHT))
	%RestartButton.pressed.connect(_start_fight)
	%PauseTitleButton.pressed.connect(_to_title)
	%AgainButton.pressed.connect(_start_fight)
	%ResultsTitleButton.pressed.connect(_to_title)
	%QuitButton.pressed.connect(get_tree().quit)
	%QuitButton.visible = not OS.has_feature("web")
	for button: Button in find_children("*", "Button"):
		button.pressed.connect(Sfx.play.bind("click", -6.0))
	for slider: HSlider in [%TitleVolume, %PauseVolume]:
		slider.value_changed.connect(Game.set_volume)
		slider.drag_ended.connect(func(_changed): Game.save())
	_to_title()


func _process(_delta: float) -> void:
	var speed := 1.0
	if _state == State.FIGHT:
		if _world.is_frozen():
			speed = 0.05
		elif _mind_view.visible:
			speed = MIND_VIEW_SPEED
	Engine.time_scale = speed
	Sfx.set_intensity(0.35 + 0.65 * _world.dread if _state == State.FIGHT else 0.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if _state == State.FIGHT:
			_set_state(State.PAUSED)
		elif _state == State.PAUSED:
			_set_state(State.FIGHT)
	elif event.is_action_pressed("mind_view") and _state == State.FIGHT:
		_mind_view.visible = not _mind_view.visible


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _state == State.FIGHT:
		_set_state(State.PAUSED)


func _start_fight() -> void:
	_world.start()
	_mind_view.hide()
	_set_state(State.FIGHT)


func _to_title() -> void:
	_world.clear()
	_mind_view.hide()
	%Best.text = "Best score  %d" % Game.best_score if Game.best_score > 0 else ""
	_set_state(State.TITLE)


func _on_fight_finished(won: bool) -> void:
	_mind_view.hide()
	Sfx.play("win" if won else "lose", -2.0, 0.0)
	await get_tree().create_timer(1.4).timeout
	if _state != State.FIGHT or _world.running:
		return # The player restarted or quit while we were waiting.
	var is_best := Game.submit_score(_world.score)
	%ResultTitle.text = _result_title(won)
	%ResultStory.text = _result_story(won)
	%ResultScore.text = "%d" % _world.score + ("   new best" if is_best else "")
	%ResultStats.text = "%d killed     %d of them while running     %d spared" % [_world.kills, _world.executed, _world.spared]
	_set_state(State.ENDED)


func _result_title(won: bool) -> String:
	if not won:
		return "You Fell"
	if _world.spared > _world.kills:
		return "The Merciful"
	if _world.executed * 3 > _world.kills:
		return "The Butcher"
	return "The Unnerving"


func _result_story(won: bool) -> String:
	if not won:
		return "Wave %d. They were braver than you hoped." % _world.wave
	if _world.warlord_ran:
		return "The Warlord dropped his sword and ran."
	return "The Warlord never took a step back."


func _set_state(state: State) -> void:
	_state = state
	get_tree().paused = state != State.FIGHT
	_title.visible = state == State.TITLE
	_pause.visible = state == State.PAUSED
	_results.visible = state == State.ENDED
	_hud.visible = state != State.TITLE
	_shade.visible = state != State.FIGHT
	_shade.color.a = 0.8 if state == State.TITLE else 0.72
	%TitleVolume.set_value_no_signal(Game.volume)
	%PauseVolume.set_value_no_signal(Game.volume)
	match state:
		State.TITLE: %PlayButton.grab_focus()
		State.PAUSED: %ResumeButton.grab_focus()
		State.ENDED: %AgainButton.grab_focus()
