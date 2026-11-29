extends VBoxContainer
## Course motion follows every frame. Standings refresh four times a second,
## and the three call buttons retain focus while a call window is open.
signal call_requested(index: int)

const S = preload("res://game/ui/club_style.gd")
const RANKS := ["1ST", "2ND", "3RD"]
@onready var calls: HBoxContainer = $RaceCall/Insets/Instructions/Calls
@onready var sectors: HBoxContainer = $Sectors
@onready var order: HBoxContainer = $RunningOrder
var last_prompt := ""
var refresh_elapsed := 0.0

func _ready() -> void:
	for index in calls.get_child_count():
		calls.get_child(index).pressed.connect(call_requested.emit.bind(index))
	for sector in sectors.get_children():
		sector.add_theme_stylebox_override("background", S.box(S.LINE, Color.TRANSPARENT, 0, 0))
		sector.add_theme_stylebox_override("fill", S.box(S.GOLD, Color.TRANSPARENT, 0, 0))

func show_call(campaign: RefCounted, notice: String) -> void:
	var info: Dictionary = campaign.call_info()
	last_prompt = info.get("prompt", "")
	%Ticket.text = "TICKET  %d  ·  %s" % [campaign.stake, campaign.card[campaign.pick].name]
	%Prompt.text = info.get("prompt", "The field is running")
	%Hint.text = info.get("hint", "Watch your runner. A trackside call lets you guide their next move.")
	%Receipt.text = "\n".join(PackedStringArray([campaign.last_call_note, notice])).strip_edges()
	%Receipt.visible = not %Receipt.text.is_empty()
	calls.visible = not info.is_empty()
	if calls.visible:
		for index in calls.get_child_count():
			calls.get_child(index).text = info.options[index]

func update_order(campaign: RefCounted, distances: Array, delta: float, force := false) -> void:
	refresh_elapsed += delta
	if refresh_elapsed < 0.25 and not force:
		return
	refresh_elapsed = 0.0
	var fraction: float = campaign.elapsed / campaign.race_duration()
	var lanes := [0, 1, 2]
	lanes.sort_custom(func(a: int, b: int): return distances[a] > distances[b])
	for rank in lanes.size():
		sectors.get_child(rank).value = clampf(fraction * 3.0 - rank, 0.0, 1.0)
		var nameplate: Label = order.get_child(rank).get_node("Runner")
		nameplate.text = campaign.card[lanes[rank]].name
		nameplate.add_theme_color_override("font_color", S.GOLD if lanes[rank] == campaign.pick else S.TEXT)
