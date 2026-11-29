extends SceneTree
## Verify the scene independently of betting rules or player saves.

const Course := preload("res://scenes/race/racecourse.tscn")
var clicked := -1
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var course = Course.instantiate()
	root.add_child(course)
	course.size = Vector2(780, 305)
	course.set_field([{"species":"fox"}, {"species":"hare"}, {"species":"badger"}], 2)
	course.set_selection(2)
	await process_frame
	check(course.backdrop.texture.resource_path.ends_with("saltwind.png"), "venue")
	var outside = course.get_node("Lanes/Outside/Runner")
	check(outside.selection.visible and not course.get_node("Lanes/Rail/Runner/Selection").visible, "selection")
	check(outside.animal.sprite_frames.get_frame_count(&"default") == 4, "frames")
	var art := outside.animal.sprite_frames.get_frame_texture(&"default", 0) as AtlasTexture
	var private_strip := "res://art/minifantasy/racers/badger_run.png"
	var expected := private_strip if ResourceLoader.exists(private_strip) else "res://art/racers/badger_run.png"
	check(art.atlas.resource_path == expected, "runner uses the available art set")
	course.runner_clicked.connect(func(lane): clicked = lane)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = outside.to_global(Vector2(0, -12))
	course._gui_input(click)
	check(clicked == 2, "hit testing at non-native size")
	course.set_progress([0.25, 0.60, 0.32], true)
	check(is_equal_approx(outside.position.x, lerpf(48.0, 459.0, 0.32)), "normalized race position")
	clicked = -1
	course._gui_input(click)
	check(clicked == -1, "racing locks selection")
	course.play_call_effect(1)
	check(course.spark.visible and course.spark.is_playing(), "live call burst")
	var sparkle := course.spark.sprite_frames.get_frame_texture(&"default", 0) as AtlasTexture
	var magic := "res://art/minifantasy/effects/call_sparkle.png"
	expected = magic if ResourceLoader.exists(magic) else "res://art/track/gold_spark.png"
	check(sparkle.atlas.resource_path == expected, "call effect uses the available art set")
	course.set_progress([0.94, 0.97, 1.0], false)
	check(not outside.animal.is_playing(), "finished runners stop")
	check(course.spark.global_position.is_equal_approx(outside.to_global(Vector2(0, -22))), "winner sparkle")
	course.set_field([{"species":"wolf"}, {"species":"boar"}, {"species":"squirrel"}], 3)
	check(not course.spark.visible and outside.animal.is_playing(), "next card clears transient effect")
	course.free()
	print("Race scene checks, failures=", failures)
	quit(int(failures > 0))


func check(value: bool, what: String) -> void:
	if not value:
		printerr("Failed: ", what)
		failures += 1
