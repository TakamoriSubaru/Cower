extends Node
## Small pooled sound player, plus two synced music stems.
## The drum stem gets louder as Dread rises.

const NAMES := ["slash", "hit", "kill", "hurt", "dash", "roar", "break", "spare",
	"gong", "click", "bolt", "deflect", "windup", "win", "lose", "block", "boon"]
const VOICES := 14

var _streams := {}
var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _drone: AudioStreamPlayer
var _drums: AudioStreamPlayer
var _intensity := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for sound_name: String in NAMES:
		_streams[sound_name] = load("res://assets/audio/%s.wav" % sound_name)
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		voice.bus = "Sound"
		add_child(voice)
		_voices.append(voice)
	_drone = _music("music_drone")
	_drums = _music("music_drums")
	_drone.volume_db = -11.0
	_drums.volume_db = -60.0


func play(sound_name: String, volume_db := 0.0, pitch_spread := 0.08) -> void:
	var voice := _voices[_next]
	_next = (_next + 1) % VOICES
	voice.stream = _streams[sound_name]
	voice.volume_db = volume_db
	voice.pitch_scale = randf_range(1.0 - pitch_spread, 1.0 + pitch_spread)
	voice.play()


## 0 = drone only, 1 = full drums.
func set_intensity(value: float) -> void:
	_intensity = value


func _process(delta: float) -> void:
	var target := linear_to_db(maxf(_intensity * 0.6, 0.001))
	_drums.volume_db = lerpf(_drums.volume_db, target, minf(1.0, 2.5 * delta))


func _music(file: String) -> AudioStreamPlayer:
	var stream: AudioStreamWAV = load("res://assets/audio/%s.wav" % file)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = int(stream.get_length() * stream.mix_rate)
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = "Music"
	add_child(player)
	player.play()
	return player
