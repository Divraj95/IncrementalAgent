extends Node
## The scene's Music and Cue players set the stream, output bus and relative
## levels in the Inspector. The event-to-sound map allows each cue to be
## auditioned or replaced independently of the race and menu controllers.

## Each key is a gameplay event such as "gate", "call" or "win".
@export var cues: Dictionary[String, AudioStream] = {}

const SETTINGS_PATH := "user://club_audio.cfg"

@onready var _music: AudioStreamPlayer = %Music
@onready var _cue: AudioStreamPlayer = %Cue

var _muted := false
var _has_output := false


func _ready() -> void:
	var settings := ConfigFile.new()
	if settings.load(SETTINGS_PATH) == OK:
		_muted = settings.get_value("audio", "muted", false) == true
	# Dedicated/headless processes have no audience. Starting a stream there
	# can also leave an Ogg playback queued when the dummy driver shuts down.
	_has_output = DisplayServer.get_name() != "headless"
	if _has_output and _music.stream != null:
		_music.play()
		_music.stream_paused = _muted


func is_muted() -> bool:
	return _muted


func set_muted(value: bool) -> void:
	if value == _muted:
		return
	_muted = value
	_music.stream_paused = value
	if value:
		_cue.stop()
	var settings := ConfigFile.new()
	settings.set_value("audio", "muted", value)
	if settings.save(SETTINGS_PATH) != OK:
		push_warning("Could not save the club audio preference.")


## Use a single cue channel so rapid UI input cannot stack up loud sounds.
func play_cue(cue_name: String) -> void:
	if _muted or not _has_output:
		return
	var stream: AudioStream = cues.get(cue_name)
	if stream != null:
		_cue.stream = stream
		_cue.play()


## The desktop close handler allows the mixer to retire active voices before
## Godot shuts down the audio server.
func stop_for_shutdown() -> void:
	_has_output = false
	_music.stop()
	_music.stream = null
	_cue.stop()
	_cue.stream = null
