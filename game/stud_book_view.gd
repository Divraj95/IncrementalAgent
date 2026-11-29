extends VBoxContainer
## This page consumes collection statistics without changing the career.
const S = preload("res://game/ui/club_style.gd")
const RacerArt = preload("res://game/racer_art.gd")
const Runner = preload("res://data/runners/runner_definition.gd")
const ROSTER = preload("res://data/runners/roster.tres")


func build(book: RefCounted) -> void:
	add_theme_constant_override("separation", 12)
	var title := S.row(self)
	S.label(title, "The stud book", 27, S.TEXT, "display")
	S.spring(title)
	S.label(title, "%d / %d discovered" % [book.discovered(), ROSTER.runners.size()], 13, S.GOLD)
	S.para(self, "Runners earn a gold ribbon after three winning tickets you backed.", 14)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	add_child(grid)
	for runner in ROSTER.runners:
		_entry_card(grid, runner, book.progress(runner.species_key))


func _entry_card(grid: GridContainer, runner: Runner, entry: Dictionary) -> void:
	var seen: bool = entry.starts > 0
	var medals: int = mini(entry.tickets, 3)
	var panel := S.panel(grid, S.PANEL, S.GOLD if medals == 3 else S.LINE)
	panel.size_flags_horizontal = SIZE_EXPAND_FILL
	var row := S.row(S.padding(panel, 12, 10, 12, 10), 12)
	var picture := TextureRect.new()
	picture.texture = RacerArt.portrait(runner.species_key)
	picture.custom_minimum_size = Vector2(58, 58)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if not seen:
		picture.self_modulate = Color(0, 0, 0, 0.52)
	row.add_child(picture)
	var details := S.col(row, 3)
	details.size_flags_horizontal = SIZE_EXPAND_FILL
	S.label(details, runner.display_name if seen else "Unknown runner", 19, S.TEXT if seen else S.MUTED, "display")
	if seen:
		S.para(details, "%s · %s" % [runner.trait_label(), runner.collection_note], 12)
		S.label(details, "%d starts  ·  %d wins  ·  %d/3 ribbon" % [entry.starts, entry.wins, medals], 12, S.GOLD)
	else:
		S.label(details, "Appears when sighted in a heat", 12, S.FAINT)
