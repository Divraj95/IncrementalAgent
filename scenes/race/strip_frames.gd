extends RefCounted
## Slice a single-row sprite atlas without duplicating its texture in memory.


static func build(texture: Texture2D, cell: Vector2i, fps: float, loops: bool) -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.set_animation_speed(&"default", fps)
	frames.set_animation_loop(&"default", loops)
	var column_count := floori(float(texture.get_width()) / cell.x)
	for column in column_count:
		var frame := AtlasTexture.new()
		frame.atlas = texture
		frame.region = Rect2i(column * cell.x, 0, cell.x, cell.y)
		frames.add_frame(&"default", frame)
	return frames
