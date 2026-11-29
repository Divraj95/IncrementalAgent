@tool
extends Node2D
## A runner is anchored at its feet. Choose a species in the inspector to preview
## its parade pose. All randomized performance comes from the campaign model.

const StripFrames = preload("res://scenes/race/strip_frames.gd")
const RacerArt = preload("res://game/racer_art.gd")
const FRAME_SIZE := Vector2i(48, 32)
const RUN_FPS := 8.0
const PARADE_FPS := 2.0

@export_enum("fox", "hare", "badger", "squirrel", "boar", "stag", "hedgehog", "wolf")
var species := "fox":
	set(value):
		species = value
		if is_node_ready():
			_load_species()

@onready var animal: AnimatedSprite2D = $Animal
@onready var selection: Polygon2D = $Selection


func _ready() -> void:
	_load_species()


func _load_species() -> void:
	animal.sprite_frames = StripFrames.build(RacerArt.run_strip(species), FRAME_SIZE, RUN_FPS, true)
	animal.frame = 0


func set_motion(racing: bool, parading: bool, lane: int) -> void:
	if not racing and not parading:
		animal.stop()
		return
	# Small cadence differences keep the field from galloping in lockstep.
	var fps := RUN_FPS + lane * 0.38 if racing else PARADE_FPS
	animal.speed_scale = fps / RUN_FPS
	if not animal.is_playing():
		animal.play()
		animal.frame = lane % animal.sprite_frames.get_frame_count(&"default")


func contains_point(local_point: Vector2) -> bool:
	var bounds := Rect2(-FRAME_SIZE.x / 2.0, -FRAME_SIZE.y, FRAME_SIZE.x, FRAME_SIZE.y)
	return bounds.grow(3).has_point(local_point)
