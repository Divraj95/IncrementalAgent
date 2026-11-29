extends Control
## The artwork uses a 512 × 204 coordinate grid. Each lane has editable markers
## for the parade, start and finish plus a runner anchored at its feet.

signal runner_clicked(lane: int)

const StripFrames = preload("res://scenes/race/strip_frames.gd")
const SOURCE_SIZE := Vector2(512, 204)
const MAGIC_STRIP := "res://art/minifantasy/effects/call_sparkle.png"
const GOLD_STRIP := preload("res://art/track/gold_spark.png")

@export var venues: Array[Texture2D] = [
	preload("res://art/track/clover.png"), preload("res://art/track/bramble.png"),
	preload("res://art/track/saltwind.png"), preload("res://art/track/lantern.png")
]

@onready var backdrop: TextureRect = $Backdrop
@onready var lanes: Node2D = $Lanes
@onready var spark: AnimatedSprite2D = $Lanes/Spark
@onready var slots: Array[Node2D] = [$Lanes/Rail, $Lanes/Middle, $Lanes/Outside]

var _field: Array = []
var _venue := 0
var _selected := 0
var _distances := [0.0, 0.0, 0.0]
var _parading := true
var _racing := false
var _clock := 0.0
var _finish_celebrated := false
var _spark_lane := 0


func _ready() -> void:
	resized.connect(_layout)
	spark.animation_finished.connect(spark.hide)
	var atlas: Texture2D = GOLD_STRIP
	if ResourceLoader.exists(MAGIC_STRIP):
		atlas = load(MAGIC_STRIP) as Texture2D
	spark.sprite_frames = StripFrames.build(atlas, Vector2i(32, 32), 10.0, false)
	_apply_field()
	_layout()


func set_field(runners: Array, circuit_index: int) -> void:
	_field = runners
	_venue = clampi(circuit_index, 0, venues.size() - 1)
	_parading = true
	_racing = false
	_finish_celebrated = false
	if is_node_ready():
		_apply_field()
		_position_runners()


func _apply_field() -> void:
	backdrop.texture = venues[_venue]
	spark.hide()
	for lane in slots.size():
		var runner = slots[lane].get_node("Runner")
		if lane < _field.size():
			runner.species = _field[lane].species
		runner.selection.visible = lane == _selected
		runner.set_motion(_racing, _parading, lane)


func set_selection(lane: int) -> void:
	_selected = lane
	if is_node_ready():
		for i in slots.size():
			slots[i].get_node("Runner/Selection").visible = i == lane


func set_progress(lane_progress: Array, racing: bool) -> void:
	if lane_progress.size() != 3:
		return
	var changed_motion := _parading or racing != _racing
	_distances = lane_progress
	_parading = false
	_racing = racing
	if not is_node_ready():
		return
	if changed_motion:
		for lane in slots.size():
			slots[lane].get_node("Runner").set_motion(_racing, false, lane)
	_position_runners()
	if not racing and not _finish_celebrated and float(_distances.max()) >= 0.999:
		_celebrate_finish()


func _layout() -> void:
	if not is_node_ready() or size.x <= 0.0 or size.y <= 0.0:
		return
	lanes.scale = size / SOURCE_SIZE
	# Keep the pixel animals' aspect ratio as the surrounding UI resizes.
	var pixel_scale := minf(lanes.scale.x, lanes.scale.y * 1.2)
	var actor_scale := Vector2.ONE * pixel_scale / lanes.scale
	for slot in slots:
		slot.get_node("Runner").scale = actor_scale
	spark.scale = actor_scale
	_position_runners()


func _position_runners() -> void:
	for lane in slots.size():
		var slot := slots[lane]
		var target: Vector2
		if _parading:
			target = slot.get_node("Parade").position
			target.x += sin(_clock * 0.42 + lane) * 4.0
		else:
			var start: Vector2 = slot.get_node("Start").position
			var finish: Vector2 = slot.get_node("Finish").position
			target = start.lerp(finish, clampf(float(_distances[lane]), 0.0, 1.0))
		slot.get_node("Runner").position = target
	if spark.visible:
		_position_spark()


func _celebrate_finish() -> void:
	_finish_celebrated = true
	play_call_effect(_distances.find(_distances.max()))


func play_call_effect(lane: int) -> void:
	if not is_node_ready() or lane < 0 or lane >= slots.size():
		return
	_spark_lane = lane
	_position_spark()
	spark.show()
	spark.stop()
	spark.play()


func _position_spark() -> void:
	var actor := slots[_spark_lane].get_node("Runner") as Node2D
	spark.global_position = actor.to_global(Vector2(0, -22))


func _process(delta: float) -> void:
	if _parading:
		_clock = fmod(_clock + delta, 360.0)
		_position_runners()


func _gui_input(event: InputEvent) -> void:
	if not _parading or not event is InputEventMouseButton:
		return
	if event.button_index != MOUSE_BUTTON_LEFT or not event.pressed:
		return
	# Test the foremost lane first where tall animal silhouettes overlap.
	for lane in range(slots.size() - 1, -1, -1):
		var runner = slots[lane].get_node("Runner")
		var local_point: Vector2 = runner.to_local(get_global_transform() * event.position)
		if runner.contains_point(local_point):
			runner_clicked.emit(lane)
			accept_event()
			return
