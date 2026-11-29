extends VBoxContainer
## This page consumes collection statistics without changing the career.
const S = preload("res://game/ui/club_style.gd")
const RacerArt = preload("res://game/racer_art.gd")
const Campaign = preload("res://game/campaign.gd")

const NOTES := [
	"Watch the bright tail at the gate.", "Long ears catch the starter's whistle.",
	"Low to the ground through the bends.", "A flash of russet on the home straight.",
	"Leaves two deep tracks in soft going.", "A silver rack above the starting rail.",
	"The smallest shadow on the track.", "Slate-grey coat, pale winter muzzle."
]


func build(book: RefCounted) -> void:
	add_theme_constant_override("separation", 12)
	var title := S.row(self)
	S.label(title, "The stud book", 27, S.TEXT, "display")
	S.spring(title)
	S.label(title, "%d / %d discovered" % [book.discovered(), Campaign.SPECIES.size()], 13, S.GOLD)
	S.para(self, "Runners earn a gold ribbon after three winning tickets you backed.", 14)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	add_child(grid)
	for index in Campaign.SPECIES.size():
		var species: String = Campaign.SPECIES[index]
		var entry: Dictionary = book.progress(species)
		_entry_card(grid, index, entry)


func _entry_card(grid: GridContainer, index: int, entry: Dictionary) -> void:
	var seen: bool = entry.starts > 0
	var medals: int = mini(entry.tickets, 3)
	var panel := S.panel(grid, S.PANEL, S.GOLD if medals == 3 else S.LINE)
	panel.size_flags_horizontal = SIZE_EXPAND_FILL
	var row := S.row(S.padding(panel, 12, 10, 12, 10), 12)
	var picture := TextureRect.new()
	picture.texture = RacerArt.portrait(Campaign.SPECIES[index])
	picture.custom_minimum_size = Vector2(58, 58)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if not seen:
		picture.self_modulate = Color(0, 0, 0, 0.52)
	row.add_child(picture)
	var details := S.col(row, 3)
	details.size_flags_horizontal = SIZE_EXPAND_FILL
	S.label(details, Campaign.RUNNERS[index] if seen else "Unknown runner", 19, S.TEXT if seen else S.MUTED, "display")
	if seen:
		S.para(details, NOTES[index], 12)
		S.label(details, "%d starts  ·  %d wins  ·  %d/3 ribbon" % [entry.starts, entry.wins, medals], 12, S.GOLD)
	else:
		S.label(details, "Appears when sighted in a heat", 12, S.FAINT)
