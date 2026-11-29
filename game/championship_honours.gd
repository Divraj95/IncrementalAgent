extends VBoxContainer
## Final scorecard. Starting another career requires a second explicit action.
## The dashboard archives the winning career before replacing its active save.

signal new_career_confirmed

const S = preload("res://game/ui/club_style.gd")


func build(career: RefCounted) -> void:
	add_theme_constant_override("separation", 8)
	var bar := S.row(self, 12)
	for metric in [
		["HEATS", career.total_races], ["TICKETS WON", career.wins],
		["RUNNERS SEEN", "%d/8" % career.stud_book.discovered()],
		["GOLD RIBBONS", career.stud_book.gilded()]
	]:
		var cell := S.panel(bar, S.RAIL, S.LINE)
		cell.size_flags_horizontal = SIZE_EXPAND_FILL
		var details := S.col(S.padding(cell, 12, 8, 12, 8), 2)
		S.label(details, str(metric[0]), 10, S.GOLD, "caps")
		S.label(details, str(metric[1]), 22, S.TEXT, "display")
	var start := S.button(self, "Start a new championship", _show_confirmation)
	start.size_flags_horizontal = SIZE_SHRINK_BEGIN
	start.set_meta("action_id", "new-championship")


func _show_confirmation() -> void:
	var confirm := ConfirmationDialog.new()
	confirm.title = "Start a new championship?"
	confirm.dialog_text = "Your last championship scorecard will stay in Circuits.\nYour new club starts with 75 tokens and an empty stud book."
	confirm.ok_button_text = "Start new club"
	confirm.cancel_button_text = "Keep this club"
	confirm.confirmed.connect(func(): new_career_confirmed.emit())
	confirm.canceled.connect(confirm.queue_free)
	add_child(confirm)
	confirm.popup_centered()
	confirm.get_cancel_button().grab_focus()
