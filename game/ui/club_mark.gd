extends TextureRect
## Shared pixel glyphs for the programme rail, ticket stub and toolbar. Use
## nearest sampling to preserve their hand-placed stepped edges at every size.

static func make(parent: Control, symbol: String, side: float, color: Color) -> TextureRect:
	var icon := TextureRect.new()
	var path := "res://art/ui/marks/%s.png" % symbol
	if not ResourceLoader.exists(path):
		path = "res://art/ui/marks/clover.png"
	icon.texture = load(path)
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(side, side)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.self_modulate = color
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(icon)
	return icon
