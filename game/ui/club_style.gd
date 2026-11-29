extends RefCounted
## Shared palette, type and layout primitives for the club's printed race programme.
## Explicit container margins keep interactive areas usable with either mouse or keys.

const INK := Color("#101e1c")
const RAIL := Color("#162825")
const PANEL := Color("#1d312d")
const RAISED := Color("#253e36")
const LINE := Color("#385049")
const TEXT := Color("#f2efdc")
const MUTED := Color("#b1c4b6")
const FAINT := Color("#899e92")
const GOLD := Color("#eac37d")
const CORAL := Color("#f29b78")
const MINT := Color("#a8d3a2")

const BODY_FACE = preload("res://art/fonts/club_body.ttf")
const DISPLAY_FACE = preload("res://art/fonts/club_display.ttf")
static var skins: Dictionary = {}
static var masks: Dictionary = {}


static func face(kind: String) -> Font:
	return DISPLAY_FACE if kind == "display" else BODY_FACE


static func _mask(kind: String) -> Image:
	if masks.has(kind):
		return masks[kind]
	var imported := "res://art/minifantasy/ui/%s_mask.png" % kind
	var fallback := "res://art/ui/%s_mask.png" % kind
	var texture: Texture2D = load(imported if ResourceLoader.exists(imported) else fallback)
	var image := texture.get_image()
	image.convert(Image.FORMAT_RGBA8)
	masks[kind] = image
	return image


static func _skin(kind: String, fill: Color, border: Color) -> StyleBoxTexture:
	# The masks preserve each artist's pixel pattern. Map their six intensity
	# bands to the current card or button palette once per distinct treatment.
	var key := "%s/%s/%s" % [kind, fill.to_html(), border.to_html()]
	if skins.has(key):
		return skins[key]
	var edge := fill.darkened(0.26) if border.a == 0 else border
	var palette := {
		16: edge, 48: edge.darkened(0.2), 80: fill.lerp(edge, 0.62),
		128: fill, 176: fill.lightened(0.12), 224: edge.lerp(GOLD, 0.65)
	}
	var image: Image = _mask(kind).duplicate()
	for y in image.get_height():
		for x in image.get_width():
			var pixel := image.get_pixel(x, y)
			if pixel.a > 0.0:
				image.set_pixel(x, y, palette.get(roundi(pixel.r * 255), fill))
	var style := StyleBoxTexture.new()
	style.texture = ImageTexture.create_from_image(image)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_texture_margin(side, 6.0)
		style.set_content_margin(side, 0.0)
	style.draw_center = fill.a > 0.0
	skins[key] = style
	return style


static func box(fill: Color, border := Color.TRANSPARENT, corners := 4, width := 1) -> StyleBox:
	if width <= 0 or corners <= 1:
		# Flat fills behind gauges can be narrower than a single corner tile.
		var flat := StyleBoxFlat.new()
		flat.bg_color = fill
		flat.anti_aliasing = false
		return flat
	return _skin("panel", fill, border)


static func apply_to_theme(theme: Theme) -> void:
	# The editor theme contains baked fallback skins. Install the locally
	# licensed nine-patches once at startup so every themed scene shares them.
	theme.default_font = BODY_FACE
	theme.set_stylebox("panel", "PanelContainer", _skin("panel", PANEL, LINE))
	theme.set_stylebox("panel", "Panel", _skin("panel", PANEL, LINE))
	theme.set_stylebox("normal", "Button", _skin("button", RAISED, LINE))
	theme.set_stylebox("hover", "Button", _skin("button", LINE, GOLD))
	theme.set_stylebox("pressed", "Button", _skin("button", RAIL, GOLD))
	theme.set_stylebox("disabled", "Button", _skin("button", RAIL, LINE))
	theme.set_stylebox("focus", "Button", _skin("panel", Color.TRANSPARENT, TEXT))
	theme.set_stylebox("normal", "ActionButton", _skin("button", CORAL, CORAL.darkened(0.35)))
	theme.set_stylebox("hover", "ActionButton", _skin("button", CORAL.lightened(0.10), GOLD))
	theme.set_stylebox("pressed", "ActionButton", _skin("button", CORAL.darkened(0.12), GOLD))
	theme.set_stylebox("focus", "ActionButton", _skin("panel", Color.TRANSPARENT, TEXT))
	for nav in ["NavButton", "CurrentNav"]:
		theme.set_stylebox("hover", nav, _skin("button", LINE, GOLD))
		theme.set_stylebox("pressed", nav, _skin("button", RAIL, GOLD))
		theme.set_stylebox("focus", nav, _skin("panel", Color.TRANSPARENT, TEXT))


static func panel(parent: Control, fill: Color, border := Color.TRANSPARENT, corners := 4) -> PanelContainer:
	var node := PanelContainer.new()
	node.add_theme_stylebox_override("panel", box(fill, border, corners))
	parent.add_child(node)
	return node

static func padding(parent: Control, left: int, top: int, right: int, bottom: int) -> MarginContainer:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", left)
	margin.add_theme_constant_override("margin_top", top)
	margin.add_theme_constant_override("margin_right", right)
	margin.add_theme_constant_override("margin_bottom", bottom)
	parent.add_child(margin)
	return margin

static func row(parent: Control, gap := 8) -> HBoxContainer:
	var node := HBoxContainer.new()
	node.add_theme_constant_override("separation", gap)
	parent.add_child(node)
	return node

static func col(parent: Control, gap := 8) -> VBoxContainer:
	var node := VBoxContainer.new()
	node.add_theme_constant_override("separation", gap)
	parent.add_child(node)
	return node

static func label(parent: Control, value: String, size: int, color := TEXT, kind := "body") -> Label:
	var node := Label.new()
	node.text = value
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_font_override("font", face(kind))
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	parent.add_child(node)
	return node

static func para(parent: Control, value: String, size := 15, color := MUTED) -> Label:
	var node := label(parent, value, size, color)
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return node

static func rule(parent: Control) -> ColorRect:
	var node := ColorRect.new()
	node.color = LINE
	node.custom_minimum_size.y = 1
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	return node

static func spring(parent: Control, vertical := false) -> Control:
	var node := Control.new()
	if vertical:
		node.size_flags_vertical = Control.SIZE_EXPAND_FILL
	else:
		node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	return node

static func button(parent: Control, value: String, action: Callable, primary := false) -> Button:
	var node := Button.new()
	node.text = value
	node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	node.add_theme_font_override("font", face("bold"))
	node.add_theme_font_size_override("font_size", 15)
	var fill := CORAL if primary else PANEL
	var foreground := INK if primary else TEXT
	set_button_ink(node, foreground)
	node.add_theme_stylebox_override("normal", _skin("button", fill, fill.darkened(0.35) if primary else LINE))
	node.add_theme_stylebox_override("hover", _skin("button", fill.lightened(0.09), GOLD if primary else FAINT))
	node.add_theme_stylebox_override("pressed", _skin("button", fill.darkened(0.12), GOLD))
	node.add_theme_stylebox_override("disabled", _skin("button", PANEL, LINE))
	node.add_theme_color_override("font_disabled_color", FAINT)
	var focus := _skin("panel", Color.TRANSPARENT, TEXT)
	node.add_theme_stylebox_override("focus", focus)
	node.custom_minimum_size = Vector2(0, 38)
	node.pressed.connect(action)
	parent.add_child(node)
	return node

static func set_button_ink(node: Button, color: Color) -> void:
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		node.add_theme_color_override(state, color)

static func pass_mouse(node: Control) -> void:
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		if child is Control:
			pass_mouse(child)
