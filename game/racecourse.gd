extends Control
## Scenic race view. The campaign owns time and finishing order. This renderer
## only interpolates the visual gallop and maps normalized distance to the turf.

signal runner_clicked(lane: int)

const COURSES := [
	preload("res://art/track/clover.png"), preload("res://art/track/bramble.png"),
	preload("res://art/track/saltwind.png"), preload("res://art/track/lantern.png")
]
const SOURCE_SIZE := Vector2(512, 204)
const FRAME_SIZE := Vector2(48, 32)
const PARADE_X := [126.0, 260.0, 362.0]

var _background: Texture2D = COURSES[0]
var _strips: Array[Texture2D] = []
var _distance := [0.0, 0.0, 0.0]
var _selected := 0
var _running := false
var _parade := true
var _clock := 0.0
var _hitboxes: Array[Rect2] = []


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST
	clip_contents = true
	mouse_filter = MOUSE_FILTER_STOP


func set_field(runners: Array, circuit_index: int) -> void:
	_background = COURSES[clampi(circuit_index, 0, COURSES.size() - 1)]
	_strips.clear()
	for runner in runners:
		_strips.append(load("res://art/racers/%s_run.png" % runner.species))
	_parade = true
	_running = false
	queue_redraw()


func set_progress(lane_progress: Array, racing: bool) -> void:
	_distance = lane_progress.duplicate()
	_running = racing
	_parade = false
	queue_redraw()


func set_selection(lane: int) -> void:
	_selected = lane
	queue_redraw()


func _process(delta: float) -> void:
	_clock = fmod(_clock + delta, 360.0)
	if _running or _parade:
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if _parade and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		for i in _hitboxes.size():
			if _hitboxes[i].has_point(event.position):
				runner_clicked.emit(i)
				accept_event()
				return


func _draw() -> void:
	draw_texture_rect(_background, Rect2(Vector2.ZERO, size), false)
	var ratio := size / SOURCE_SIZE
	# Fit the ground art to its frame; keep animals proportional on wide screens.
	var sprite_scale := minf(ratio.x, ratio.y * 1.2)
	_hitboxes.clear()
	for lane in _strips.size():
		var x := float(PARADE_X[lane])
		var frame := 0
		if _parade:
			x += sin(_clock * 0.42 + lane) * 4.0
			frame = int(_clock * 2.0 + lane) % 4
		else:
			x = lerpf(48.0, 459.0, float(_distance[lane]))
			if _running:
				frame = int(_clock * (8.0 + lane * 0.38) + lane) % 4
		var feet := Vector2(x * ratio.x, (120 + lane * 25) * ratio.y).round()
		var sprite_size := (FRAME_SIZE * sprite_scale).round()
		var target := Rect2(feet - Vector2(sprite_size.x / 2.0, sprite_size.y), sprite_size)
		draw_set_transform(feet, 0, Vector2(1, 0.22))
		draw_circle(Vector2.ZERO, 13 * sprite_scale, Color(0.19, 0.17, 0.12, 0.25))
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		draw_texture_rect_region(_strips[lane], target, Rect2(Vector2(frame * 48, 0), FRAME_SIZE))
		_hitboxes.append(target.grow(3))
		if lane == _selected:
			var tip := feet - Vector2(0, 31 * sprite_scale)
			var marker := PackedVector2Array([tip, tip + Vector2(-4,-5), tip + Vector2(4,-5)])
			draw_colored_polygon(marker, Color("#fff2b8"))
