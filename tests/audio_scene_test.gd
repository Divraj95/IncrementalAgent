extends SceneTree
## Catch scene wiring and audio settings regressions. tools/check.sh supplies
## an isolated user:// so the test never overwrites a player's preference.

const ClubAudio = preload("res://scenes/audio/club_audio.tscn")
const CUE_NAMES = ["select", "gate", "call", "finish", "win", "upgrade", "prestige"]


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var audio = ClubAudio.instantiate()
	var music: AudioStreamPlayer = audio.get_node("Music")
	var cue: AudioStreamPlayer = audio.get_node("Cue")
	var score := music.stream as AudioStreamOggVorbis
	if score == null or not score.loop:
		_fail("The authored music player needs its looping score.")
		return
	for key in CUE_NAMES:
		if not audio.cues.get(key) is AudioStream:
			_fail("The authored cue map is missing " + key)
			return
	# A designer's scene-level mix should survive entering the tree.
	music.volume_db = -17.0
	cue.volume_db = -9.0
	root.add_child(audio)
	if music.volume_db != -17.0 or cue.volume_db != -9.0:
		_fail("Audio initialization overwrote the scene's mix.")
		return
	var initial_mute: bool = audio.is_muted()
	audio.set_muted(not initial_mute)
	audio.free()
	audio = ClubAudio.instantiate()
	root.add_child(audio)
	if audio.is_muted() == initial_mute:
		_fail("Mute preference did not survive scene recreation.")
		return
	audio.set_muted(initial_mute)
	audio.stop_for_shutdown()
	audio.free()
	print("Audio scene: authored mixer, seven cues, score loop and saved mute passed.")
	quit()


func _fail(message: String) -> void:
	printerr(message)
	quit(1)
