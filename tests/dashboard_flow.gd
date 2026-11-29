extends SceneTree
## Exercise the main scene using focused buttons and real viewport input events.
## Linux: data=$(mktemp -d /tmp/clover-dashboard-XXXXXX)
## XDG_CACHE_HOME="$data/cache" XDG_DATA_HOME="$data" godot --headless --fixed-fps 60 --path . --script tests/dashboard_flow.gd
## An empty temporary save directory is required. The test refuses a player's data.

const Campaign = preload("res://game/campaign.gd")
const Storage = preload("res://game/storage.gd")
const DASHBOARD := "res://game/dashboard.tscn"

var board: Control
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var data_root := OS.get_environment("XDG_DATA_HOME").simplify_path()
	if DisplayServer.get_name() != "headless" or not data_root.begins_with("/tmp/clover-dashboard-"):
		_fail("Run headless with a new XDG_DATA_HOME under /tmp/clover-dashboard-XXXXXX.")
		return
	if not OS.get_user_data_dir().simplify_path().begins_with(data_root + "/"):
		_fail("Godot's user directory must be inside the temporary directory.")
		return
	for slot in 2:
		if FileAccess.file_exists("user://campaign-%d.json" % slot):
			_fail("Choose a fresh temporary directory.")
			return

	if not await _open_board():
		return
	if not _check(board.model.total_races == 0, "A fresh race card opens"):
		return
	if not await _press("runner2") or not await _press("stake1"):
		return
	var runner: String = board.model.card[2].name
	var ticket: int = board.model.stake_options()[1]
	var funds: int = board.model.coins
	if not await _press("place-ticket"):
		return
	if not _check(board.model.phase == "racing" and board.model.pick == 2 and board.model.stake == ticket and board.model.coins == funds - ticket, "Ticket backs the chosen runner and deducts the selected stake once"):
		return

	# Speed up Godot's frame clock. The dashboard still opens the call window,
	# advances the race and publishes the result through its normal process loop.
	Engine.time_scale = 6.0
	for frame in 300:
		var button := _button("call1")
		if button != null and not button.disabled:
			break
		await process_frame
	if not await _press("call1"):
		return
	if not _check(int(board.model.to_dict().calls[0]) == 1, "A live pace call reaches the race"):
		return
	for frame in 900:
		if board.model.phase == "result":
			break
		await process_frame
	Engine.time_scale = 1.0
	if not _check(board.model.phase == "result" and board.model.total_races == 1, "The race clock settles the first heat"):
		return
	var winner: String = board.model.card[board.model.last_result.winner].name
	if not _check(_labels_contain(winner + " takes the win"), "The result panel names the winning runner"):
		return
	if not await _press("next-card") or not await _press("nav1"):
		return
	var before_upgrade: int = board.model.coins
	var cost: int = board.model.upgrade_info(0).cost
	if not await _press("buy0"):
		return
	if not _check(board.model.upgrades[0] == 1 and board.model.coins == before_upgrade - cost, "The Training yard purchase deducts its listed price"):
		return
	if not await _press("nav2"):
		return
	if not _check(_labels_contain(runner), "The ledger displays the backed runner"):
		return
	var balance: int = board.model.coins
	if not await _open_board():
		return
	if not _check(board.model.total_races == 1 and board.model.coins == balance and board.model.upgrades[0] == 1, "Reload restores the settled ticket and upgrade without a second payout"):
		return
	if not await _press("nav2"):
		return
	if not _check(_labels_contain(runner) and int(board.model.ledger.front().stake) == ticket, "The ledger entry and stake survive reload"):
		return

	await _test_circuit_boundaries()


func _open_board() -> bool:
	if change_scene_to_file(DASHBOARD) != OK:
		return _fail("Could not instantiate the main scene")
	await scene_changed
	board = current_scene as Control
	if not is_instance_valid(board) or board.get("model") == null:
		return _fail("Main scene has no campaign")
	await process_frame
	return true


func _button(action: String) -> BaseButton:
	for control in board.find_children("*", "BaseButton", true, false):
		if control.get_meta("action_id", "") == action and control.is_visible_in_tree():
			return control
	return null


func _press(action: String) -> bool:
	return await _activate(_button(action), action)


func _activate(button: BaseButton, action: String) -> bool:
	if button == null or button.disabled:
		return _fail("Button missing or disabled: " + action)
	button.grab_focus()
	if not button.has_focus():
		return _fail("Button cannot take focus: " + action)
	var target := button.get_viewport()
	for down in [true, false]:
		var key := InputEventKey.new()
		key.keycode = KEY_ENTER
		key.pressed = down
		target.push_input(key, true)
	await process_frame
	await process_frame
	return true


func _labels_contain(value: String) -> bool:
	for label in board.find_children("*", "Label", true, false):
		if label.is_visible_in_tree() and value.to_lower() in label.text.to_lower():
			return true
	return false


func _test_circuit_boundaries() -> void:
	# Produce late-game fixtures by actually playing the rules. Load the last
	# settled heat before each milestone, then exercise the scene transition.
	var career := Campaign.new(140)
	var before_promotion := {}
	var before_ending := {}
	while career.phase != "complete" and career.total_races < 450:
		if career.phase == "promotion":
			career.promote()
		career.buy_upgrade(1)
		career.begin_race(0, career.stake_options()[0])
		career.advance(career.race_duration())
		var settled := career.to_dict()
		career.next_card()
		if career.phase == "promotion" and before_promotion.is_empty():
			before_promotion = settled
		elif career.phase == "complete":
			before_ending = settled
	if not _check(not before_promotion.is_empty() and not before_ending.is_empty(), "Reached both late-game fixtures"):
		return
	if not await _load_settled_heat(before_promotion):
		return
	if not _check(board.model.phase == "promotion", "The final venue opens promotion"):
		return
	if not await _press("promote"):
		return
	if not _check(board.model.phase == "betting" and board.model.season == 1 and board.model.prestige == 1, "Promotion opens the next tour with a permanent club upgrade"):
		return
	if not await _load_settled_heat(before_ending):
		return
	if not _check(board.model.finished and board.model.phase == "complete", "The last tour reaches its championship ending"):
		return
	if not await _open_board():
		return
	if not _check(board.model.finished and _labels_contain("Club champion"), "Reload restores the visible championship ending"):
		return
	if not await _press("champion-ledger"):
		return
	if not _check(_labels_contain("Settled tickets"), "The championship links to the final ledger"):
		return
	if not await _test_new_championship():
		return
	# A fixed-rate headless run can outpace the audio mixing thread. Remove the
	# scene and give the native mixer time to retire pending playback objects.
	unload_current_scene()
	for frame in 12:
		OS.delay_msec(10)
		await process_frame
	print("Dashboard flow: %d checks passed." % checks)
	quit(0)


func _test_new_championship() -> bool:
	var champion_heats: int = board.model.total_races
	var archive := "user://previous-champion"
	if not await _press("nav0") or not await _answer_replay(false):
		return false
	if not _check(board.model.finished and board.model.total_races == champion_heats and Storage.read_campaign(archive).is_empty(), "Cancel keeps the champion active without writing an archive"):
		return false
	if not await _answer_replay(true):
		return false
	if not _check(board.model.phase == "betting" and board.model.coins == 75 and board.model.total_races == 0, "Confirmed replay opens a new club with 75 tokens"):
		return false
	var previous := Storage.read_campaign(archive)
	if not _check(previous.get("phase") == "complete" and previous.get("total_races") == champion_heats, "The completed championship is archived with its race count"):
		return false
	if not await _open_board():
		return false
	if not _check(board.model.phase == "betting" and board.model.coins == 75 and board.model.total_races == 0, "The new championship remains active after reload"):
		return false
	return _check(Storage.read_campaign(archive) == previous, "Reload preserves the archived champion")


func _answer_replay(confirm: bool) -> bool:
	if not await _press("new-championship"):
		return false
	for window in board.find_children("*", "ConfirmationDialog", true, false):
		var dialog := window as ConfirmationDialog
		if dialog.visible:
			var button := dialog.get_ok_button() if confirm else dialog.get_cancel_button()
			return await _activate(button, button.text)
	return _fail("The new championship control did not open a confirmation dialog")


func _load_settled_heat(data: Dictionary) -> bool:
	if not Storage.write_campaign(data):
		return _fail("Could not write settled circuit fixture")
	if not await _open_board():
		return false
	return await _press("next-card")


func _check(ok: bool, description: String) -> bool:
	if not ok:
		return _fail(description)
	checks += 1
	print("PASS ", description)
	return true


func _fail(message: String) -> bool:
	push_error("Dashboard flow: " + message)
	quit(1)
	return false
