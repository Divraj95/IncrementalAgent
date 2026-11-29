extends Node
## Plays the club's original music and event cues. Preferences belong to the
## local machine so starting a new campaign keeps the player's sound setting.

const MUSIC := preload("res://art/audio/club_waltz.ogg")
const CUES := {
	"select": preload("res://art/audio/select.wav"),
	"gate": preload("res://art/audio/gate.wav"),
	"call": preload("res://art/audio/call.wav"),
	"finish": preload("res://art/audio/finish.wav"),
	"win": preload("res://art/audio/win.wav"),
	"upgrade": preload("res://art/audio/upgrade.wav"),
	"prestige": preload("res://art/audio/prestige.wav"),
}
const SETTINGS_PATH := "user://club_audio.cfg"
const MUSIC_GAIN_DB := -12.0
const CUE_GAIN_DB := -6.0

var _music := AudioStreamPlayer.new()
var _cue := AudioStreamPlayer.new()
var _muted := false
var _has_output := false


func _ready() -> void:
	var settings := ConfigFile.new()
	if settings.load(SETTINGS_PATH) == OK:
		_muted = settings.get_value("audio", "muted", false) == true
	add_child(_music)
	add_child(_cue)
	# Dedicated/headless processes have no audience. Starting a stream there
	# can also leave an Ogg playback queued when the dummy driver shuts down.
	_has_output = DisplayServer.get_name() != "headless"
	if not _has_output:
		return
	# Duplicate before enabling loop playback, as imported resources are shared.
	var score := MUSIC.duplicate() as AudioStreamOggVorbis
	score.loop = true
	_music.stream = score
	_music.volume_db = MUSIC_GAIN_DB
	_cue.volume_db = CUE_GAIN_DB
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
	if _muted or not _has_output or not CUES.has(cue_name):
		return
	_cue.stream = CUES[cue_name]
	_cue.play()


## The audio server retires Ogg voices on its mixer thread. A desktop close
## gives it time to release that voice before Godot tears down the audio bus.
func stop_for_shutdown() -> void:
	_has_output = false
	_music.stop()
	_music.stream = null
	_cue.stop()
	_cue.stream = null
