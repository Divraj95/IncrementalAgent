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

static var faces := {}

static func face(kind: String) -> Font:
	if faces.has(kind):
		return faces[kind]
	var font := SystemFont.new()
	if kind == "display":
		font.font_names = PackedStringArray(["Georgia", "Liberation Serif", "DejaVu Serif"])
		font.font_weight = 700
	elif kind == "mono":
		font.font_names = PackedStringArray(["Consolas", "Liberation Mono", "DejaVu Sans Mono"])
	else:
		font.font_names = PackedStringArray(["Inter", "Segoe UI", "Liberation Sans", "DejaVu Sans"])
		font.font_weight = 650 if kind in ["bold", "caps"] else 400
	var result := FontVariation.new()
	result.base_font = font
	if kind == "caps":
		result.spacing_glyph = 2
	faces[kind] = result
	return result

static func box(fill: Color, border := Color.TRANSPARENT, corners := 4, width := 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(corners)
	style.content_margin_left = 0
	style.content_margin_right = 0
	style.content_margin_top = 0
	style.content_margin_bottom = 0
	return style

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
	node.add_theme_stylebox_override("normal", box(fill, fill if primary else LINE, 4))
	node.add_theme_stylebox_override("hover", box(fill.lightened(0.09), GOLD if primary else FAINT))
	node.add_theme_stylebox_override("pressed", box(fill.darkened(0.12), GOLD))
	node.add_theme_stylebox_override("disabled", box(PANEL, LINE))
	node.add_theme_color_override("font_disabled_color", FAINT)
	var focus := box(Color.TRANSPARENT, TEXT, 4, 2)
	focus.draw_center = false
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
