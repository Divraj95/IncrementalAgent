extends PanelContainer
## Navigation entries and season summary are editable in sidebar.tscn.
signal page_requested(index: int)

const S = preload("res://game/ui/club_style.gd")
@onready var navigation: VBoxContainer = $Insets/Stack/Navigation
@onready var progress: HBoxContainer = $Insets/Stack/Progress

func _ready() -> void:
	for index in navigation.get_child_count():
		navigation.get_child(index).pressed.connect(page_requested.emit.bind(index))

func refresh(campaign: RefCounted, page: int, compact: bool) -> void:
	custom_minimum_size.x = 172 if compact else 202
	for index in navigation.get_child_count():
		var button: Button = navigation.get_child(index)
		var active := index == page or (page == 4 and index == 2)
		button.theme_type_variation = &"CurrentNav" if active else &"NavButton"
		var tint := S.GOLD if active else S.MUTED
		button.add_theme_color_override("icon_normal_color", tint)
	var venue: Dictionary = campaign.stage_info()
	%SeasonIndex.text = "SEASON %02d" % (campaign.season + 1)
	%SeasonName.text = venue.season_name
	%VenueCount.text = "Circuit %d of 4" % (campaign.stage + 1)
	%Fame.text = "%d / %d fame" % [campaign.fame, venue.goal]
	for index in progress.get_child_count():
		progress.get_child(index).color = S.GOLD if index <= campaign.stage else S.LINE
