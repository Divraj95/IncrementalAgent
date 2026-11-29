extends PanelContainer
## This scene only quotes a ticket. The campaign debits the stake after confirmation.
signal stake_selected(index: int)
signal place_requested

@onready var stakes: HBoxContainer = $Insets/Slip/Stakes

func _ready() -> void:
	for index in stakes.get_child_count():
		stakes.get_child(index).pressed.connect(stake_selected.emit.bind(index))
	%PlaceTicket.pressed.connect(place_requested.emit)

func refresh(amounts: Array, runner: Dictionary, chosen: int, compact: bool) -> void:
	for index in amounts.size():
		var button: Button = stakes.get_child(index)
		button.text = str(amounts[index])
		button.tooltip_text = "Stake %d tokens" % amounts[index]
		button.theme_type_variation = &"ChosenStake" if index == chosen else &"Button"
	%Quote.text = "%d tokens" % roundi(float(amounts[chosen]) * runner.odds)
	%Quote.get_parent().visible = not compact
	%PlaceTicket.tooltip_text = "Back %s for %d tokens" % [runner.name, amounts[chosen]]
