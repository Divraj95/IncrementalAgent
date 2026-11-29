extends SceneTree
## Standalone editor scene contract. No dashboard, campaign, save or audio needed.

const Card = preload("res://scenes/race_card/runner_card.tscn")
var presses := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var card := Card.instantiate() as Button
	var preview: Texture2D = card.get_node("%Portrait").texture
	var quote := {
		"name": "Silver Crown", "species": "stag", "trait": "Strong stride",
		"color": "#d9bb78", "chance": 0.42, "odds": 2.3
	}
	# Embedded scene instances can receive their data before entering the tree.
	card.configure(2, quote, false)
	root.add_child(card)
	await process_frame
	var fields_match: bool = (
		card.get_node("%Lane").text == "LANE  03"
		and card.get_node("%RunnerName").text == "Silver Crown"
		and card.get_node("%Trait").text == "Strong Stride"
		and card.get_node("%Chance").text == "42% form"
		and card.get_node("%Price").text == "2.30×"
		and card.get_node("%SelectionMark").text == "○"
		and card.get_node("%Portrait").texture != null
		and card.get_node("%Portrait").texture != preview
	)
	if not fields_match or card.button_pressed or card.get_meta("action_id") != "runner2":
		push_error("Runner scene did not bind the supplied quote")
		quit(1)
		return

	card.pressed.connect(func(): presses += 1)
	card.grab_focus()
	for down in [true, false]:
		var key := InputEventKey.new()
		key.keycode = KEY_ENTER
		key.pressed = down
		root.push_input(key, true)
	card.configure(2, quote, true, true)
	var selected: bool = (
		card.button_pressed
		and card.get_node("%SelectionMark").text == "●"
		and card.get_node("%Portrait").custom_minimum_size == Vector2(38, 38)
		and "Silver Crown" in card.accessibility_name
	)
	if presses != 1 or not selected:
		push_error("Runner scene did not activate or rebind in compact selection")
		quit(1)
		return
	print("Runner card passes editor scene binding, selection and native keyboard input.")
	quit(0)
