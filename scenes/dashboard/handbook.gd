extends ColorRect
## The dashboard owns race pause state and credits. This overlay owns its controls.

signal close_requested
signal credits_requested

const STEWARD_PORTRAIT := "res://art/minifantasy/officials/steward.png"


func _ready() -> void:
	if ResourceLoader.exists(STEWARD_PORTRAIT):
		%Steward.texture = load(STEWARD_PORTRAIT)
	resized.connect(_fit_page)
	_fit_page()


func _fit_page() -> void:
	%Page.custom_minimum_size.x = minf(612.0, maxf(0.0, size.x - 32.0))


func open_book() -> void:
	show()
	%ReturnButton.grab_focus.call_deferred()


func _input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close_requested.emit()


func _on_return_pressed() -> void:
	close_requested.emit()


func _on_credits_pressed() -> void:
	credits_requested.emit()
