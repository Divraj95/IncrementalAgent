extends VBoxContainer
## The ledger and scorecard have variable length. Build rows on a page change
## or successful purchase; navigation, the course and the current ticket stay mounted.
signal page_requested(index: int)
signal buy_requested(index: int)
signal promote_requested
signal new_career_requested

const S = preload("res://game/ui/club_style.gd")
const Mark = preload("res://game/ui/club_mark.gd")
const Honours = preload("res://game/championship_honours.gd")
const Campaign = preload("res://game/campaign.gd")

var model: RefCounted
var previous_champion: Dictionary
var feedback := ""
var narrow := false

func show_page(page: int, campaign: RefCounted, archive: Dictionary, notice: String, compact: bool) -> void:
	clear_content(self)
	model = campaign
	previous_champion = archive
	feedback = notice
	narrow = compact
	match page:
		1: _stable_page()
		2: _ledger_page()
		3: _circuits_page()
		4: _stud_page()

func clear_content(parent: Control) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func show_honours(parent: Control, campaign: RefCounted) -> void:
	clear_content(parent)
	model = campaign
	_promotion_panel(parent)

func _heading(kicker: String, title: String, detail := "") -> void:
	var wrap := S.col(self, 1)
	S.label(wrap, kicker, 10, S.GOLD, "caps")
	var line := S.row(wrap)
	S.label(line, title, 40 if narrow else 44, S.TEXT, "display")
	S.spring(line)
	if not detail.is_empty():
		S.label(line, detail, 13, S.MUTED, "mono")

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
		honours.new_career_confirmed.connect(new_career_requested.emit)
		var recap := S.button(body, "View race ledger", page_requested.emit.bind(2))
		recap.set_meta("action_id", "champion-ledger")
		recap.custom_minimum_size.x = 155
		recap.size_flags_horizontal = SIZE_SHRINK_BEGIN
	else:
		var description := "Prestige into the next season. Facilities reset to level zero. Start with %d tokens, improved runner odds and a higher appearance fee." % (75 + (model.prestige + 1) * 20)
		S.para(body, description, 15)
		var btn := S.button(body, "Prestige club   →", promote_requested.emit, true)
		btn.set_meta("action_id", "promote")
		btn.custom_minimum_size.x = 195
		btn.size_flags_horizontal = SIZE_SHRINK_BEGIN

func _stable_page() -> void:
	_heading("CLUBHOUSE   /   FACILITIES", "The stable")
	S.para(self, "Invest race earnings in your stable. Each level improves future tickets.", 16)
	for i in 3:
		var up: Dictionary = model.upgrade_info(i)
		var panel := S.panel(self, S.PANEL, S.LINE)
		var line := S.row(S.padding(panel, 17, 13, 17, 13), 15)
		Mark.make(line, ["stable","ticket","cup"][i], 29, S.GOLD)
		var body := S.col(line, 3)
		body.size_flags_horizontal = SIZE_EXPAND_FILL
		S.label(body, "LEVEL  %d / %d" % [up.level, up.max_level], 10, S.GOLD, "caps")
		S.label(body, str(up.name), 22, S.TEXT, "display")
		S.para(body, str(up.description), 14)
		var maxed := int(up.level) >= int(up.max_level)
		var buy := S.button(line, "Fully trained" if maxed else "Buy · %d" % up.cost, buy_requested.emit.bind(i))
		buy.set_meta("action_id", "buy%d" % i)
		buy.custom_minimum_size.x = 112
		buy.size_flags_vertical = SIZE_SHRINK_CENTER
		buy.disabled = maxed or model.phase != "betting" or model.coins < int(up.cost) + int(model.stake_options()[0])
	S.para(self, "Upgrades are available between races. Keep enough tokens for your next ticket.", 14)
	if not feedback.is_empty():
		S.para(self, feedback, 14, S.GOLD)

func _ledger_page() -> void:
	_heading("CLUB ARCHIVES", "Race ledger")
	var banner := S.panel(self, S.PANEL, S.LINE)
	var totals := S.row(S.padding(banner, 17, 12, 17, 12), 24)
	for item in [["RACES",model.total_races],["WINS",model.wins],["PRESTIGE",model.prestige]]:
		var metric := S.col(totals, 1)
		S.label(metric, str(item[0]), 10, S.GOLD, "caps")
		S.label(metric, str(item[1]), 24, S.TEXT, "display")
	S.spring(totals)
	var book := S.button(totals, "Stud book", page_requested.emit.bind(4))
	book.custom_minimum_size.x = 111
	book.size_flags_vertical = SIZE_SHRINK_CENTER
	book.set_meta("action_id", "stud-book")
	S.label(self, "Settled tickets", 23, S.TEXT, "display")
	if model.ledger.is_empty():
		S.para(self, "Place your first ticket on the race board. Your returns and grants will appear here.", 16)
		return
	for entry in model.ledger:
		var row := S.row(self, 12)
		Mark.make(row, "ticket", 23, S.GOLD if entry.won else S.FAINT)
		var details := S.col(row, 1)
		S.label(details, str(entry.runner), 17, S.TEXT, "bold")
		S.label(details, str(entry.venue), 13, S.MUTED)
		S.spring(row)
		S.label(row, "Stake  %d" % entry.stake, 13, S.MUTED)
		S.label(row, "Return  %d" % entry.payout, 14, S.GOLD if entry.won else S.TEXT, "bold")
		S.label(row, "Grant  +%d" % entry.grant, 13, S.MUTED)
		S.rule(self)

func _stud_page() -> void:
	S.label(self, "CLUB ARCHIVES   /   COLLECTION", 10, S.GOLD, "caps")
	var view = preload("res://game/stud_book_view.gd").new()
	view.size_flags_horizontal = SIZE_EXPAND_FILL
	add_child(view)
	view.build(model.stud_book)
	var back := S.button(self, "Back to race ledger", page_requested.emit.bind(2))
	back.custom_minimum_size.x = 170
	back.size_flags_horizontal = SIZE_SHRINK_BEGIN

func _circuits_page() -> void:
	var info: Dictionary = model.stage_info()
	_heading("SEASON %02d   /   CHAMPIONSHIP" % (model.season + 1), str(info.season_name))
	var sheet := S.panel(self, S.PANEL, S.LINE)
	var body := S.col(S.padding(sheet, 17, 14, 17, 14), 8)
	for i in Campaign.VENUES.size():
		var line := S.row(body)
		S.label(line, "%02d" % (i+1), 14, S.GOLD if i <= model.stage else S.FAINT, "mono")
		S.label(line, Campaign.VENUES[i], 21, S.TEXT if i <= model.stage else S.MUTED, "display")
		S.spring(line)
		var status := "UPCOMING"
		if i == model.stage:
			status = "%d / %d FAME" % [mini(model.fame, info.goal), info.goal]
		if i < model.stage or model.finished:
			status = "QUALIFIED"
		S.label(line, status, 10, S.GOLD if i == model.stage else S.MUTED, "caps")
		if i < 3:
			S.rule(body)
	S.para(self, str(info.get("course_rule", info.brief)), 15)
	S.para(self, str(info.get("tour_rule", "")), 15)
	if not previous_champion.is_empty():
		S.rule(self)
		S.label(self, "Last championship", 21, S.GOLD, "display")
		S.para(self, "%d heats  ·  %d winning tickets  ·  %d tokens at retirement" % [
			previous_champion.get("total_races", 0), previous_champion.get("wins", 0), previous_champion.get("coins", 0)
		], 14)
	if model.phase in ["promotion", "complete"]:
		_promotion_panel(self)

