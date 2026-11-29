extends VBoxContainer
## Presentation for the four states of a heat. Course, cards, timing board and
## slip are authored scene instances that can be placed and previewed independently.
signal runner_selected(index: int)
signal stake_selected(index: int)
signal ticket_requested
signal call_requested(index: int)
signal next_requested
signal call_window_opened

@onready var course = %Course
@onready var timing = %LiveTiming
@onready var field: HBoxContainer = $Betting/StartingField
@onready var honours_slot: VBoxContainer = %HonoursSlot
var shown_card_number := -1
var shown_campaign: RefCounted

func _ready() -> void:
	course.runner_clicked.connect(runner_selected.emit)
	for index in field.get_child_count():
		field.get_child(index).pressed.connect(runner_selected.emit.bind(index))
	%TicketSlip.stake_selected.connect(stake_selected.emit)
	%TicketSlip.place_requested.connect(ticket_requested.emit)
	timing.call_requested.connect(call_requested.emit)
	%NextCard.pressed.connect(next_requested.emit)

func refresh(campaign: RefCounted, chosen: int, stake_slot: int, compact: bool, notice: String) -> void:
	var venue: Dictionary = campaign.stage_info()
	var race_number: int = campaign.total_races + int(campaign.phase in ["betting", "racing"])
	var field_changed := shown_campaign != campaign or shown_card_number != race_number
	if field_changed:
		course.set_field(campaign.card, campaign.stage)
		shown_card_number = race_number
		shown_campaign = campaign
	%Circuit.text = "CIRCUIT %02d   /   %s" % [campaign.stage + 1, venue.season_name.to_upper()]
	%RaceNumber.text = "RACE  %03d" % maxi(1, race_number)
	%Venue.text = venue.name
	%Surface.text = venue.surface
	%Notice.text = notice
	%Notice.visible = not notice.is_empty() and campaign.phase != "racing"
	course.custom_minimum_size.y = 233 if compact else 270
	course.set_selection(chosen)
	$Betting.visible = campaign.phase == "betting"
	timing.visible = campaign.phase == "racing"
	$FinishLine.visible = campaign.phase == "result"
	honours_slot.visible = campaign.phase in ["promotion", "complete"]
	if $Betting.visible:
		%RaceStatus.text = "ENTRIES OPEN"
		for index in field.get_child_count():
			field.get_child(index).configure(index, campaign.card[index], index == chosen, compact)
		%TicketSlip.refresh(campaign.stake_options(), campaign.card[chosen], stake_slot, compact)
		%Going.text = venue.brief
		%Commission.text = venue.commission
	else:
		course.set_progress(campaign.positions(), timing.visible)
		if timing.visible:
			timing.show_call(campaign, notice)
			timing.update_order(campaign, campaign.positions(), 0.0, true)
			_update_clock(campaign)
		else:
			%RaceStatus.text = "OFFICIAL RESULT"
			if $FinishLine.visible:
				_show_result(campaign)

func _show_result(campaign: RefCounted) -> void:
	var result: Dictionary = campaign.last_result
	%Verdict.text = "WINNING TICKET" if result.won else "TICKET SETTLED"
	%Winner.text = "%s takes the win" % campaign.card[result.winner].name
	%ResultNote.text = result.note
	%SettlementInfo.text = "Return  %d     ·     Purse grant  +%d     ·     Fame  +%d" % [result.payout, result.grant, result.fame]

func _update_clock(campaign: RefCounted) -> void:
	%RaceStatus.text = "%.0f s   /   %.0f s" % [campaign.elapsed, campaign.race_duration()]

func advance(campaign: RefCounted, delta: float) -> void:
	var distances: Array = campaign.positions()
	course.set_progress(distances, true)
	_update_clock(campaign)
	timing.update_order(campaign, distances, delta)
	var prompt: String = campaign.call_info().get("prompt", "")
	if prompt != timing.last_prompt:
		timing.show_call(campaign, "")
		if not prompt.is_empty():
			call_window_opened.emit()

func acknowledge_call(campaign: RefCounted) -> void:
	timing.show_call(campaign, "")
	course.play_call_effect(campaign.pick)
