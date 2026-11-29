extends Control
## Race-office presentation and input. Campaign owns all rules and serializable state.
## Rebuild the programme on discrete actions; live frames update the course and clock only.

const S = preload("res://game/ui/club_style.gd")
const Mark = preload("res://game/ui/club_mark.gd")
const Campaign = preload("res://game/campaign.gd")
const Honours = preload("res://game/championship_honours.gd")
const ARCHIVE := "user://previous-champion"
const Course = preload("res://game/racecourse.gd")
const Storage = preload("res://game/storage.gd")
const ClubAudio = preload("res://game/club_audio.gd")
const VENUES = ["Clover Downs", "Bramblebank", "Saltwind Strand", "Lantern Summit"]
const TABS = ["Race board", "The stable", "Race ledger", "Circuits"]
const GLYPHS = ["flag", "stable", "ledger", "cup"]

var model = Campaign.new()
var previous_champion: Dictionary = {}
var club_audio = ClubAudio.new()
var closing := false
var paper: Control
var main: VBoxContainer
var course: Control
var clock_label: Label
var call_area: VBoxContainer
var selected := 0
var stake_slot := 0
var tab := 0
var help_open := false
var call_signature := ""
var save_clock := 0.0
var standings_clock := 0.0
var sector_bars: Array[ProgressBar] = []
var position_labels: Array[Label] = []
var save_failed := false
var feedback := ""
var narrow := false
var view_scroll: ScrollContainer
var scroll_by_tab := [0, 0, 0, 0, 0]

func _ready() -> void:
	# A restored race retains its original ticket and exact progress.
	previous_champion = Storage.read_campaign(ARCHIVE)
	var stored: Dictionary = Storage.read_campaign()
	if not stored.is_empty() and not model.restore(stored):
		feedback = "The saved programme could not be read. A new meet is open."
	if model.phase in ["racing", "result"]:
		selected = model.pick
	get_tree().auto_accept_quit = false
	add_child(club_audio)
	narrow = size.x < 1070
	resized.connect(_on_size_changed)
	_render()
	set_process(true)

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
		club_audio.play_cue("win" if model.last_result.get("won", false) else "finish")
		_save()
		_render()
		return
	save_clock += delta
	if save_clock >= 4.0:
		save_clock = 0.0
		_save()
	if is_instance_valid(course):
		var positions: Array = model.positions()
		course.set_progress(positions, true)
		standings_clock += delta
		if standings_clock >= 0.25:
			standings_clock = 0.0
			_refresh_standings(positions)
	if is_instance_valid(clock_label):
		clock_label.text = "%.0f s   /   %.0f s" % [model.elapsed, model.race_duration()]
	var info: Dictionary = model.call_info()
	var signature := str(info.get("prompt", "")) + str(info.get("options", []))
	if signature != call_signature and is_instance_valid(call_area):
		if not info.is_empty():
			club_audio.play_cue("call")
		_render_live_actions()

func _render() -> void:
	var previous_focus := ""
	var focused := get_viewport().gui_get_focus_owner()
	if is_instance_valid(focused):
		previous_focus = focused.get_meta("action_id", "")
	if is_instance_valid(paper):
		remove_child(paper)
		paper.queue_free()
	course = null
	clock_label = null
	call_area = null
	sector_bars.clear()
	position_labels.clear()
	paper = S.panel(self, S.INK, Color.TRANSPARENT, 0)
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shell := S.row(paper, 0)
	_sidebar(shell)
	var page := S.col(shell, 0)
	page.size_flags_horizontal = SIZE_EXPAND_FILL
	_topbar(page)
	view_scroll = ScrollContainer.new()
	view_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	view_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	page.add_child(view_scroll)
	var inset := 19 if narrow else 30
	var margin := S.padding(view_scroll, inset, 18, inset, 18)
	margin.size_flags_horizontal = SIZE_EXPAND_FILL
	main = S.col(margin, 12)
	match tab:
		0: _race_page()
		1: _stable_page()
		2: _ledger_page()
		3: _circuits_page()
		4: _stud_page()
	view_scroll.set_deferred("scroll_vertical", scroll_by_tab[tab])
	if help_open:
		_help_sheet()
	if not help_open and not previous_focus.is_empty():
		_restore_focus(paper, previous_focus)

func _restore_focus(node: Node, action_id: String) -> bool:
	if node is Button and not node.disabled and node.get_meta("action_id", "") == action_id:
		node.grab_focus.call_deferred()
		return true
	for child in node.get_children():
		if _restore_focus(child, action_id):
			return true
	return false

func _sidebar(parent: Control) -> void:
	var rail := S.panel(parent, S.RAIL, Color.TRANSPARENT, 0)
	rail.custom_minimum_size.x = 168 if narrow else 198
	var left := S.col(S.padding(rail, 16, 21, 16, 20), 0)
	var logo := Mark.make(left, "crest", 52, S.GOLD) as Control
	logo.size_flags_horizontal = SIZE_SHRINK_CENTER
	var title := S.label(left, "Clover Downs", 24 if narrow else 27, S.TEXT, "display")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var imprint := S.label(left, "RACING CLUB", 10, S.GOLD, "caps")
	imprint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gap(left, 23)
	S.rule(left)
	_gap(left, 26)
	S.label(S.padding(left, 9, 0, 0, 0), "CLUBHOUSE", 10, S.FAINT, "caps")
	_gap(left, 10)
	for i in TABS.size():
		var btn := S.button(left, "", _navigate.bind(i))
		btn.set_meta("action_id", "nav%d" % i)
		btn.custom_minimum_size.y = 42
		var chosen := i == tab or (i == 2 and tab == 4)
		var colors := S.GOLD if chosen else S.MUTED
		btn.add_theme_stylebox_override("normal", S.box(Color("#334333") if chosen else S.RAIL, Color("#4a5541") if chosen else Color.TRANSPARENT))
		btn.tooltip_text = TABS[i]
		btn.accessibility_name = TABS[i]
		var line := S.row(S.padding(btn, 11, 0, 10, 0), 10)
		line.get_parent().set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		Mark.make(line, GLYPHS[i], 19, colors)
		S.label(line, TABS[i], 15, colors, "bold" if chosen else "body")
		if chosen:
			S.spring(line)
			S.label(line, "›", 20, S.GOLD)
		S.pass_mouse(line.get_parent())
		_gap(left, 4)
	S.spring(left, true)
	S.rule(left)
	_gap(left, 14)
	var season_row := S.row(left)
	Mark.make(season_row, "cup", 19, S.GOLD)
	S.label(season_row, "SEASON %02d" % (model.season + 1), 10, S.GOLD, "caps")
	_gap(left, 4)
	S.label(left, str(model.stage_info().season_name), 17, S.TEXT, "display")
	_gap(left, 10)
	var progress := S.row(left, 4)
	for i in VENUES.size():
		var bar := S.panel(progress, S.GOLD if i <= model.stage else S.LINE, Color.TRANSPARENT, 1)
		bar.custom_minimum_size.y = 3
		bar.size_flags_horizontal = SIZE_EXPAND_FILL
	_gap(left, 8)
	S.label(left, "Circuit %d of 4" % (model.stage + 1), 12, S.MUTED)
	S.label(left, "%d / %d fame" % [model.fame, model.stage_info().goal], 12, S.GOLD)

func _topbar(parent: Control) -> void:
	var band := S.panel(parent, S.INK, Color.TRANSPARENT, 0)
	var line := S.row(S.padding(band, 20 if narrow else 30, 10, 20 if narrow else 30, 10), 10)
	S.label(line, "CLUBHOUSE", 10, S.FAINT, "caps")
	S.label(line, "/", 13, S.FAINT)
	S.label(line, ("Stud book" if tab == 4 else str(TABS[tab])).to_upper(), 10, S.TEXT, "caps")
	S.spring(line)
	Mark.make(line, "coin", 21, S.GOLD)
	S.label(line, "%s" % model.coins, 17, S.TEXT, "bold")
	S.label(line, "tokens", 13, S.MUTED)
	_gap(line, 8, false)
	_icon_button(line, "mute" if club_audio.is_muted() else "sound", "Toggle audio", _toggle_mute)
	_icon_button(line, "help", "How to play", _toggle_help)
	S.rule(parent)

func _icon_button(parent: Control, icon: String, hint: String, action: Callable) -> Button:
	var btn := S.button(parent, "", action)
	btn.set_meta("action_id", hint)
	btn.custom_minimum_size = Vector2(32, 32)
	btn.tooltip_text = hint
	btn.accessibility_name = hint
	var center := CenterContainer.new()
	btn.add_child(center)
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	center.mouse_filter = MOUSE_FILTER_IGNORE
	Mark.make(center, icon, 18, S.MUTED)
	return btn

func _gap(parent: Control, length: int, vertical := true) -> void:
	var node := Control.new()
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.custom_minimum_size = Vector2(0, length) if vertical else Vector2(length, 0)
	parent.add_child(node)

func _heading(kicker: String, title: String, detail := "") -> void:
	var wrap := S.col(main, 1)
	S.label(wrap, kicker, 10, S.GOLD, "caps")
	var line := S.row(wrap)
	S.label(line, title, 40 if narrow else 44, S.TEXT, "display")
	S.spring(line)
	if not detail.is_empty():
		S.label(line, detail, 13, S.MUTED, "mono")

func _race_page() -> void:
	var info: Dictionary = model.stage_info()
	var round_no := int(model.total_races) + (0 if model.phase in ["result", "promotion", "complete"] else 1)
	_heading("CIRCUIT %02d   /   %s" % [model.stage + 1, str(info.season_name).to_upper()], "Race board", "RACE  %03d" % maxi(1, round_no))
	var frame := S.panel(main, S.PANEL, S.LINE, 4)
	var stack := S.col(S.padding(frame, 2, 2, 2, 0), 0)
	course = Course.new()
	course.custom_minimum_size.y = 233 if narrow else 275
	stack.add_child(course)
	course.set_field(model.card, model.stage)
	course.set_selection(selected)
	if course.has_signal("runner_clicked"):
		course.connect("runner_clicked", _select)
	if model.phase == "racing" or model.phase == "result":
		course.set_progress(model.positions(), model.phase == "racing")
	var strip := S.row(S.padding(stack, 13, 6, 13, 7), 8)
	Mark.make(strip, "flag", 16, S.GOLD)
	S.label(strip, str(info.name), 16, S.TEXT, "bold")
	S.label(strip, "·", 15, S.FAINT)
	S.label(strip, str(info.surface), 13, S.MUTED)
	S.spring(strip)
	if model.phase == "racing":
		clock_label = S.label(strip, "", 12, S.GOLD, "mono")
	else:
		var status := "ENTRIES OPEN" if model.phase == "betting" else "OFFICIAL RESULT"
		S.label(strip, status, 10, S.MINT, "caps")
	if save_failed:
		S.para(main, "Could not save this meet. Check available disk space.", 14, S.CORAL)
	if not feedback.is_empty() and model.phase != "racing":
		S.para(main, feedback, 14, S.GOLD)
	match model.phase:
		"betting": _betting_panel()
		"racing":
			call_area = S.col(main, 10)
			_render_live_actions()
			_standings_panel()
		"result": _result_panel()
		"promotion", "complete": _promotion_panel(main)

func _betting_panel() -> void:
	var line := S.row(main)
	S.label(line, "Starting field", 24, S.TEXT, "display")
	S.spring(line)
	S.label(line, "SELECT YOUR RUNNER", 10, S.FAINT, "caps")
	var entries := S.row(main, 10)
	for i in model.card.size():
		_runner_card(entries, i)
	var ticket := S.panel(main, Color("#273a32"), Color("#455648"))
	var bar := S.row(S.padding(ticket, 13, 9, 11, 9), 7)
	Mark.make(bar, "ticket", 21, S.GOLD)
	var terms := S.col(bar, 0)
	terms.size_flags_vertical = SIZE_SHRINK_CENTER
	S.label(terms, "TICKET STAKE", 10, S.GOLD, "caps")
	S.label(terms, "Club tokens", 12, S.MUTED)
	_gap(bar, 8, false)
	var amounts: Array = model.stake_options()
	stake_slot = clampi(stake_slot, 0, amounts.size() - 1)
	for i in amounts.size():
		var amount := int(amounts[i])
		var btn := S.button(bar, str(amount), _set_stake.bind(i))
		btn.set_meta("action_id", "stake%d" % i)
		btn.custom_minimum_size.x = 40 if narrow else 51
		btn.tooltip_text = "Stake %d tokens" % amount
		if i == stake_slot:
			btn.add_theme_stylebox_override("normal", S.box(Color("#48513a"), S.GOLD))
			S.set_button_ink(btn, S.GOLD)
	S.spring(bar)
	if not narrow:
		var estimate := roundi(float(amounts[stake_slot]) * float(model.card[selected].odds))
		var quote := S.col(bar, 0)
		quote.size_flags_vertical = SIZE_SHRINK_CENTER
		S.label(quote, "BASE RETURN", 9, S.FAINT, "caps")
		S.label(quote, "%d tokens" % estimate, 14, S.TEXT, "bold")
		_gap(bar, 8, false)
	var go := S.button(bar, "Place ticket   →", _begin, true)
	go.set_meta("action_id", "place-ticket")
	go.custom_minimum_size = Vector2(146 if narrow else 178, 40)
	go.tooltip_text = "Back %s for %d tokens and start the race" % [model.card[selected].name, amounts[stake_slot]]
	_course_note()

func _runner_card(parent: Control, index: int) -> void:
	var racer: Dictionary = model.card[index]
	var chosen := index == selected
	var btn := S.button(parent, "", _select.bind(index))
	btn.set_meta("action_id", "runner%d" % index)
	btn.size_flags_horizontal = SIZE_EXPAND_FILL
	btn.custom_minimum_size.y = 98 if narrow else 108
	btn.add_theme_stylebox_override("normal", S.box(Color("#2c3b30") if chosen else S.PANEL, S.GOLD if chosen else S.LINE, 4, 2 if chosen else 1))
	btn.tooltip_text = "%s · %s · %.0f%% chance · %.2f× return" % [racer.name, racer.trait, float(racer.chance)*100, racer.odds]
	btn.accessibility_name = btn.tooltip_text
	var inset := S.padding(btn, 10 if narrow else 13, 8, 10 if narrow else 13, 8)
	inset.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var v := S.col(inset, 2)
	var top := S.row(v, 4)
	S.label(top, "LANE  %02d" % (index+1), 10, Color.from_string(str(racer.color), S.GOLD).lightened(0.18), "caps")
	S.spring(top)
	S.label(top, "●" if chosen else "○", 14, S.GOLD if chosen else S.FAINT)
	var runner := S.row(v, 8)
	runner.size_flags_vertical = SIZE_EXPAND_FILL
	var portrait_panel := S.panel(runner, Color("#354738") if chosen else Color("#263d36"), Color.TRANSPARENT, 2)
	portrait_panel.size_flags_vertical = SIZE_SHRINK_CENTER
	var portrait := TextureRect.new()
	portrait.texture = load("res://art/racers/%s_portrait.png" % racer.species)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait.custom_minimum_size = Vector2.ONE * (38 if narrow else 47)
	portrait_panel.add_child(portrait)
	var bio := S.col(runner, 0)
	bio.size_flags_horizontal = SIZE_EXPAND_FILL
	bio.size_flags_vertical = SIZE_SHRINK_CENTER
	var name_tag := S.label(bio, str(racer.name), 18 if narrow else 21, S.TEXT, "display")
	name_tag.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var form := S.label(bio, str(racer.trait).capitalize(), 12, S.MUTED)
	form.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var stats := S.row(v, 4)
	S.label(stats, "%.0f%% form" % (float(racer.chance)*100), 12, S.MUTED)
	S.spring(stats)
	S.label(stats, "%.2f×" % racer.odds, 15, S.GOLD if chosen else S.TEXT, "bold")
	S.pass_mouse(inset)

func _course_note() -> void:
	var note: Dictionary = model.stage_info()
	var notes := S.row(main, 22)
	for item in [["GOING", note.brief], ["COMMISSION", note.commission]]:
		var line := S.row(notes, 7)
		line.size_flags_horizontal = SIZE_EXPAND_FILL
		S.label(line, str(item[0]), 9, S.GOLD, "caps")
		var description := S.para(line, str(item[1]), 13)
		description.size_flags_horizontal = SIZE_EXPAND_FILL

func _render_live_actions() -> void:
	for child in call_area.get_children():
		call_area.remove_child(child)
		child.queue_free()
	var info: Dictionary = model.call_info()
	call_signature = str(info.get("prompt", "")) + str(info.get("options", []))
	var section := S.panel(call_area, S.PANEL, S.LINE)
	var body := S.col(S.padding(section, 17, 12, 17, 14), 7)
	var header := S.row(body)
	S.label(header, "TRACKSIDE CALL", 10, S.GOLD, "caps")
	S.spring(header)
	S.label(header, "TICKET  %d  ·  %s" % [model.stake, model.card[model.pick].name], 12, S.MUTED, "mono")
	if info.is_empty():
		S.label(body, "The field is running", 24, S.TEXT, "display")
		S.para(body, "Watch your runner. A trackside call lets you guide their next move.", 14)
	else:
		S.para(body, str(info.prompt), 19, S.TEXT)
		S.para(body, str(info.hint), 14)
		var options := S.row(body, 8)
		for i in info.options.size():
			var btn := S.button(options, str(info.options[i]), _call_runner.bind(i))
			btn.set_meta("action_id", "call%d" % i)
			btn.size_flags_horizontal = SIZE_EXPAND_FILL
	var receipt = model.get("last_call_note")
	if receipt is String and not receipt.is_empty():
		S.para(body, receipt, 14, S.GOLD)
	if not feedback.is_empty():
		S.para(body, feedback, 13, S.GOLD)

## Each bar covers one third of the route. Updating only text and range values
## leaves keyboard focus and the animated course intact while the order changes.
func _standings_panel() -> void:
	var lines := S.col(main, 7)
	var heading := S.row(lines)
	S.label(heading, "Running order", 22, S.TEXT, "display")
	S.spring(heading)
	S.label(heading, "DISTANCE RUN", 10, S.FAINT, "caps")
	var sections := S.row(lines, 5)
	for i in 3:
		var sector := ProgressBar.new()
		sector.custom_minimum_size.y = 5
		sector.size_flags_horizontal = SIZE_EXPAND_FILL
		sector.show_percentage = false
		sector.max_value = 1.0
		sector.step = 0.001
		sector.add_theme_stylebox_override("background", S.box(S.LINE, Color.TRANSPARENT, 1, 0))
		sector.add_theme_stylebox_override("fill", S.box(S.GOLD, Color.TRANSPARENT, 1, 0))
		sections.add_child(sector)
		sector_bars.append(sector)
	var order := S.row(lines, 8)
	for rank in 3:
		var column := S.col(order, 1)
		column.size_flags_horizontal = SIZE_EXPAND_FILL
		S.label(column, ["1ST", "2ND", "3RD"][rank], 10, S.FAINT, "caps")
		position_labels.append(S.label(column, "", 16, S.TEXT, "bold"))
	_refresh_standings(model.positions())

func _refresh_standings(positions: Array) -> void:
	if position_labels.size() != 3:
		return
	var race_fraction: float = model.elapsed / model.race_duration()
	var order := [0, 1, 2]
	order.sort_custom(func(a: int, b: int): return positions[a] > positions[b])
	for i in 3:
		sector_bars[i].value = clampf(race_fraction * 3.0 - i, 0.0, 1.0)
		var lane: int = order[i]
		position_labels[i].text = model.card[lane].name
		position_labels[i].add_theme_color_override("font_color", S.GOLD if lane == model.pick else S.TEXT)

func _result_panel() -> void:
	var result: Dictionary = model.last_result
	var winner: Dictionary = model.card[int(result.winner)]
	var results := S.panel(main, Color("#2a3d31"), Color("#66704c"))
	var body := S.col(S.padding(results, 17, 13, 17, 15), 6)
	var header := S.row(body)
	Mark.make(header, "cup", 19, S.GOLD)
	S.label(header, "FINISH LINE", 11, S.GOLD, "caps")
	S.spring(header)
	S.label(header, "WINNING TICKET" if result.won else "TICKET SETTLED", 10, S.MINT if result.won else S.MUTED, "caps")
	S.label(body, "%s takes the win" % winner.name, 27, S.TEXT, "display")
	S.para(body, str(result.note), 14)
	S.rule(body)
	var balance := S.row(body)
	var summary := "Return  %d     ·     Purse grant  +%d     ·     Fame  +%d" % [result.payout, result.grant, result.fame]
	var recap := S.para(balance, summary, 14, S.TEXT)
	recap.size_flags_horizontal = SIZE_EXPAND_FILL
	var go := S.button(balance, "Next card   →", _next, true)
	go.set_meta("action_id", "next-card")
	go.custom_minimum_size.x = 142

func _promotion_panel(parent: Control) -> void:
	var frame := S.panel(parent, Color("#2b3b2e"), S.GOLD)
	var body := S.col(S.padding(frame, 20, 17, 20, 17), 8)
	var title := S.row(body)
	Mark.make(title, "cup", 36, S.GOLD)
	S.label(title, "Club champion" if model.finished else "Circuit honours", 31, S.TEXT, "display")
	if model.finished:
		S.para(body, "The four-season championship is yours. Your results, stud book and stable remain in the clubhouse.", 16)
		var honours := Honours.new()
		body.add_child(honours)
		honours.build(model)
		honours.new_career_confirmed.connect(_start_another_career)
		var recap := S.button(body, "View race ledger", _navigate.bind(2))
		recap.set_meta("action_id", "champion-ledger")
		recap.custom_minimum_size.x = 155
		recap.size_flags_horizontal = SIZE_SHRINK_BEGIN
	else:
		var description := "Prestige into the next season. Facilities reset to level zero. Start with %d tokens, improved runner odds and a higher appearance fee." % (75 + (model.prestige + 1) * 20)
		S.para(body, description, 15)
		var btn := S.button(body, "Prestige club   →", _promote, true)
		btn.set_meta("action_id", "promote")
		btn.custom_minimum_size.x = 195
		btn.size_flags_horizontal = SIZE_SHRINK_BEGIN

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

func _stable_page() -> void:
	_heading("CLUBHOUSE   /   FACILITIES", "The stable")
	S.para(main, "Invest race earnings in your stable. Each level improves future tickets.", 16)
	for i in 3:
		var up: Dictionary = model.upgrade_info(i)
		var panel := S.panel(main, S.PANEL, S.LINE)
		var line := S.row(S.padding(panel, 17, 13, 17, 13), 15)
		Mark.make(line, ["stable","ticket","cup"][i], 29, S.GOLD)
		var body := S.col(line, 3)
		body.size_flags_horizontal = SIZE_EXPAND_FILL
		S.label(body, "LEVEL  %d / %d" % [up.level, up.max_level], 10, S.GOLD, "caps")
		S.label(body, str(up.name), 22, S.TEXT, "display")
		S.para(body, str(up.description), 14)
		var maxed := int(up.level) >= int(up.max_level)
		var buy := S.button(line, "Fully trained" if maxed else "Buy · %d" % up.cost, _buy.bind(i))
		buy.set_meta("action_id", "buy%d" % i)
		buy.custom_minimum_size.x = 112
		buy.size_flags_vertical = SIZE_SHRINK_CENTER
		buy.disabled = maxed or model.phase != "betting" or model.coins < int(up.cost) + int(model.stake_options()[0])
	S.para(main, "Upgrades are available between races. Keep enough tokens for your next ticket.", 14)
	if not feedback.is_empty():
		S.para(main, feedback, 14, S.GOLD)

func _ledger_page() -> void:
	_heading("CLUB ARCHIVES", "Race ledger")
	var banner := S.panel(main, S.PANEL, S.LINE)
	var totals := S.row(S.padding(banner, 17, 12, 17, 12), 24)
	for item in [["RACES",model.total_races],["WINS",model.wins],["PRESTIGE",model.prestige]]:
		var metric := S.col(totals, 1)
		S.label(metric, str(item[0]), 10, S.GOLD, "caps")
		S.label(metric, str(item[1]), 24, S.TEXT, "display")
	S.spring(totals)
	var book := S.button(totals, "Stud book", _navigate.bind(4))
	book.custom_minimum_size.x = 111
	book.size_flags_vertical = SIZE_SHRINK_CENTER
	book.set_meta("action_id", "stud-book")
	S.label(main, "Settled tickets", 23, S.TEXT, "display")
	if model.ledger.is_empty():
		S.para(main, "Place your first ticket on the race board. Your returns and grants will appear here.", 16)
		return
	for entry in model.ledger:
		var row := S.row(main, 12)
		Mark.make(row, "ticket", 23, S.GOLD if entry.won else S.FAINT)
		var details := S.col(row, 1)
		S.label(details, str(entry.runner), 17, S.TEXT, "bold")
		S.label(details, str(entry.venue), 13, S.MUTED)
		S.spring(row)
		S.label(row, "Stake  %d" % entry.stake, 13, S.MUTED)
		S.label(row, "Return  %d" % entry.payout, 14, S.GOLD if entry.won else S.TEXT, "bold")
		S.label(row, "Grant  +%d" % entry.grant, 13, S.MUTED)
		S.rule(main)

func _stud_page() -> void:
	S.label(main, "CLUB ARCHIVES   /   COLLECTION", 10, S.GOLD, "caps")
	var view = preload("res://game/stud_book_view.gd").new()
	view.size_flags_horizontal = SIZE_EXPAND_FILL
	main.add_child(view)
	view.build(model.stud_book)
	var back := S.button(main, "Back to race ledger", _navigate.bind(2))
	back.custom_minimum_size.x = 170
	back.size_flags_horizontal = SIZE_SHRINK_BEGIN

func _circuits_page() -> void:
	var info: Dictionary = model.stage_info()
	_heading("SEASON %02d   /   CHAMPIONSHIP" % (model.season + 1), str(info.season_name))
	var sheet := S.panel(main, S.PANEL, S.LINE)
	var body := S.col(S.padding(sheet, 17, 14, 17, 14), 8)
	for i in VENUES.size():
		var line := S.row(body)
		S.label(line, "%02d" % (i+1), 14, S.GOLD if i <= model.stage else S.FAINT, "mono")
		S.label(line, VENUES[i], 21, S.TEXT if i <= model.stage else S.MUTED, "display")
		S.spring(line)
		var status := "UPCOMING"
		if i == model.stage:
			status = "%d / %d FAME" % [mini(model.fame, info.goal), info.goal]
		if i < model.stage or model.finished:
			status = "QUALIFIED"
		S.label(line, status, 10, S.GOLD if i == model.stage else S.MUTED, "caps")
		if i < 3:
			S.rule(body)
	S.para(main, str(info.get("course_rule", info.brief)), 15)
	S.para(main, str(info.get("tour_rule", "")), 15)
	if not previous_champion.is_empty():
		S.rule(main)
		S.label(main, "Last championship", 21, S.GOLD, "display")
		S.para(main, "%d heats  ·  %d winning tickets  ·  %d tokens at retirement" % [
			previous_champion.get("total_races", 0), previous_champion.get("wins", 0), previous_champion.get("coins", 0)
		], 14)
	if model.phase in ["promotion", "complete"]:
		_promotion_panel(main)

func _help_sheet() -> void:
	# A full-frame blocker captures pointer input. Keyboard/gamepad focus is isolated too.
	var screen := ColorRect.new()
	screen.color = Color("#07110fe8")
	screen.mouse_filter = Control.MOUSE_FILTER_STOP
	paper.add_child(screen)
	screen.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var center := CenterContainer.new()
	screen.add_child(center)
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var frame := S.panel(center, S.RAIL, S.GOLD)
	frame.custom_minimum_size.x = minf(550, size.x - 38)
	var body := S.col(S.padding(frame, 24, 20, 24, 20), 9)
	S.label(body, "MEMBER HANDBOOK", 10, S.GOLD, "caps")
	S.label(body, "How to play", 32, S.TEXT, "display")
	S.para(body, "Study the field, choose a runner and set a stake. Form estimates win chance before training, prestige and calls. The multiplier includes your original stake.", 16)
	S.para(body, "Call the clear line during the race. Rail and wide spend grit. Holding pace restores one grit. Every finish pays a grant and earns fame. Meet commissions for extra fame.", 16)
	S.para(body, "Invest earnings in the stable, qualify for each circuit and prestige after the fourth. Finish all four seasons to claim the championship.", 16)
	S.rule(body)
	S.para(body, "1–3  Select runner or call     •     Space  Place ticket / continue     •     H  Handbook     •     M  Audio", 13)
	S.para(body, "The club saves after each decision and during every race. The handbook pauses race time.", 13)
	var close := S.button(body, "Return to clubhouse", _toggle_help, true)
	close.focus_neighbor_left = close.get_path_to(close)
	close.focus_neighbor_right = close.get_path_to(close)
	close.focus_neighbor_top = close.get_path_to(close)
	close.focus_neighbor_bottom = close.get_path_to(close)
	close.focus_next = close.get_path_to(close)
	close.focus_previous = close.get_path_to(close)
	close.grab_focus.call_deferred()

func _navigate(index: int) -> void:
	if help_open:
		return
	scroll_by_tab[tab] = view_scroll.scroll_vertical
	if model.phase == "racing" and index != 0:
		feedback = "Finish the race before leaving the board."
		_render()
		return
	tab = index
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
		_render_live_actions()

func _next() -> void:
	var prior_stage: int = model.stage
	var prior_coins: int = model.coins
	if not help_open and model.next_card():
		selected = 0
		stake_slot = 0
		feedback = ""
		if model.stage > prior_stage:
			feedback = "Qualified for %s! The club awards %d tokens." % [VENUES[model.stage], model.coins - prior_coins]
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
	_render()

func _toggle_help() -> void:
	help_open = not help_open
	_render()

func _input(event: InputEvent) -> void:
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
