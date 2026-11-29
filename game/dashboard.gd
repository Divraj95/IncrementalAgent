extends Control
## Coordinates player commands and persistence. The scene owns all views for
## the lifetime of the club; refreshing a ticket updates its existing controls.

const Campaign = preload("res://game/campaign.gd")
const Storage = preload("res://game/storage.gd")
const ClubStyle = preload("res://game/ui/club_style.gd")
const ARCHIVE := "user://previous-champion"

@onready var board = %RaceBoard
@onready var pages = %ClubPages
@onready var view_scroll: ScrollContainer = %PageScroll
@onready var club_audio = %ClubAudio
@onready var handbook = %Handbook
@onready var credits: AcceptDialog = %Credits

var model = Campaign.new()
var previous_champion: Dictionary = {}
var selected := 0
var stake_slot := 0
var tab := 0
var help_open := false
var closing := false
var narrow := false
var save_failed := false
var feedback := ""
var save_clock := 0.0
var scroll_by_tab := [0, 0, 0, 0, 0]

func _ready() -> void:
	previous_champion = Storage.read_campaign(ARCHIVE)
	var stored := Storage.read_campaign()
	if not stored.is_empty() and not model.restore(stored):
		feedback = "The saved programme could not be read. A new meet is open."
	if model.phase in ["racing", "result"]:
		selected = model.pick
	get_tree().auto_accept_quit = false
	ClubStyle.apply_to_theme(theme)
	narrow = size.x < 1070
	resized.connect(_on_size_changed)
	%Sidebar.page_requested.connect(_navigate)
	%Header.sound_requested.connect(_toggle_mute)
	%Header.handbook_requested.connect(_toggle_help)
	handbook.close_requested.connect(_toggle_help)
	handbook.credits_requested.connect(_open_credits)
	board.runner_selected.connect(_select)
	board.stake_selected.connect(_set_stake)
	board.ticket_requested.connect(_begin)
	board.call_requested.connect(_call_runner)
	board.call_window_opened.connect(club_audio.play_cue.bind("call"))
	board.next_requested.connect(_next)
	pages.page_requested.connect(_navigate)
	pages.buy_requested.connect(_buy)
	pages.promote_requested.connect(_promote)
	pages.new_career_requested.connect(_start_another_career)
	_render()

func _on_size_changed() -> void:
	var compact := size.x < 1070
	if compact != narrow and is_node_ready():
		narrow = compact
		call_deferred("_render")

func _save() -> void:
	save_failed = not Storage.write_campaign(model.to_dict())

func _notification(what: int) -> void:
	if not is_node_ready() or closing:
		return
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		closing = true
		_save()
		process_mode = Node.PROCESS_MODE_DISABLED
		club_audio.stop_for_shutdown()
		# Let the mixer drain independently of the game's time scale.
		await get_tree().create_timer(0.25, true, false, true).timeout
		get_tree().quit()
	elif what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		_save()

func _process(delta: float) -> void:
	if model.phase != "racing" or help_open:
		return
	model.advance(delta)
	if model.phase != "racing":
		club_audio.play_cue("win" if model.last_result.won else "finish")
		_save()
		_render()
		return
	save_clock += delta
	if save_clock >= 4.0:
		save_clock = 0.0
		_save()
	board.advance(model, delta)

func _render() -> void:
	var notice := "Could not save this meet. Check available disk space." if save_failed else feedback
	%Sidebar.refresh(model, tab, narrow)
	%Header.refresh(tab, model.coins, club_audio.is_muted())
	board.visible = tab == 0
	pages.visible = tab != 0
	if board.visible:
		board.refresh(model, selected, stake_slot, narrow, notice)
		if board.honours_slot.visible:
			pages.show_honours(board.honours_slot, model)
	else:
		pages.show_page(tab, model, previous_champion, notice, narrow)

func _start_another_career() -> void:
	# Archive first. If either write fails, keep the championship open and
	# let the player retry. The two journals each retain a complete checkpoint.
	if not model.finished:
		return
	var completed: Dictionary = model.to_dict()
	var fresh := Campaign.new()
	if not Storage.write_campaign(completed, ARCHIVE) or not Storage.write_campaign(fresh.to_dict()):
		save_failed = true
		_render()
		return
	previous_champion = completed
	model = fresh
	save_failed = false
	selected = 0
	stake_slot = 0
	tab = 0
	scroll_by_tab.fill(0)
	feedback = "A new county meet is open. Your last championship is recorded in Circuits."
	club_audio.play_cue("gate")
	_render()

func _navigate(index: int) -> void:
	if help_open:
		return
	scroll_by_tab[tab] = view_scroll.scroll_vertical
	if model.phase == "racing" and index != 0:
		feedback = "Finish the race before leaving the board."
		_render()
		return
	tab = index
	view_scroll.set_deferred("scroll_vertical", scroll_by_tab[tab])
	feedback = ""
	club_audio.play_cue("select")
	_render()

func _select(index: int) -> void:
	if model.phase != "betting" or tab != 0 or help_open or index < 0 or index >= model.card.size():
		return
	selected = index
	club_audio.play_cue("select")
	_render()

func _set_stake(index: int) -> void:
	if model.phase != "betting" or help_open:
		return
	stake_slot = index
	club_audio.play_cue("select")
	_render()

func _begin() -> void:
	if help_open or tab != 0 or model.phase != "betting":
		return
	if model.begin_race(selected, model.stake_options()[stake_slot]):
		feedback = ""
		club_audio.play_cue("gate")
		_save()
		_render()

func _call_runner(index: int) -> void:
	if not help_open and model.make_call(index):
		feedback = ""
		club_audio.play_cue("call")
		_save()
		board.acknowledge_call(model)

func _next() -> void:
	var prior_stage: int = model.stage
	var prior_coins: int = model.coins
	if not help_open and model.next_card():
		selected = 0
		stake_slot = 0
		feedback = ""
		if model.stage > prior_stage:
			feedback = "Qualified for %s! The club awards %d tokens." % [Campaign.VENUES[model.stage], model.coins - prior_coins]
			club_audio.play_cue("upgrade")
		_save()
		_render()

func _buy(index: int) -> void:
	if not help_open and model.buy_upgrade(index):
		feedback = "%s upgraded to level %d." % [model.upgrade_info(index).name, model.upgrade_info(index).level]
		club_audio.play_cue("upgrade")
		_save()
		_render()

func _promote() -> void:
	if not help_open and model.promote():
		feedback = ""
		selected = 0
		stake_slot = 0
		tab = 0
		club_audio.play_cue("prestige")
		_save()
		_render()

func _toggle_mute() -> void:
	club_audio.set_muted(not club_audio.is_muted())
	%Header.refresh(tab, model.coins, club_audio.is_muted())

func _toggle_help() -> void:
	if credits.visible:
		return
	help_open = not help_open
	if help_open:
		handbook.open_book()
	else:
		handbook.hide()
		%Header.get_node("%Handbook").grab_focus()

func _open_credits() -> void:
	credits.popup_centered()
	credits.get_ok_button().grab_focus()

func _input(event: InputEvent) -> void:
	if not is_node_ready() or credits.visible:
		return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.ctrl_pressed or event.alt_pressed or event.meta_pressed:
		return
	if event.keycode == KEY_H or (event.keycode == KEY_ESCAPE and help_open):
		_toggle_help()
	elif event.keycode == KEY_M:
		_toggle_mute()
	elif help_open or tab != 0:
		return
	elif event.keycode in [KEY_1, KEY_2, KEY_3]:
		var index: int = event.keycode - KEY_1
		if model.phase == "racing":
			_call_runner(index)
		else:
			_select(index)
	elif event.keycode == KEY_SPACE:
		if model.phase == "betting":
			_begin()
		elif model.phase == "result":
			_next()
		else:
			return
	else:
		return
	get_viewport().set_input_as_handled()
