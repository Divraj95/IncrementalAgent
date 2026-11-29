extends RefCounted
## Rules for a four-tour racing career. The dashboard owns input, elapsed time
## and disk I/O. A card is derived from its career seed and completed heat count.

const StudBook = preload("res://game/stud_book.gd")
const Runner = preload("res://data/runners/runner_definition.gd")
const ROSTER = preload("res://data/runners/roster.tres")
const SAVE_VERSION := 1
const VENUES := ["Clover Downs", "Bramblebank", "Saltwind Strand", "Lantern Summit"]
const SURFACES := ["Spring turf", "Root-bound trail", "Tidal sand", "Mountain shale"]
const TOURS := ["County Circuit", "Provincial Cup", "Royal Invitational", "Crown Championship"]
const COURSE_RULES := [
	"The clear rail pays a larger pace bonus.",
	"Hold before a clear outside or rail call to spring off the bend.",
	"A wide surge costs 2 grit and gives extra speed on clear sand.",
	"Your final call has double the effect on this climb."
]
const TOUR_RULES := [
	"Finish commissions to build your club's fame.",
	"Read all three clear lines for 2 extra fame.",
	"Winning with the longest price returns 30% extra.",
	"Use three different calls to accelerate on the home straight."
]
const CONDITIONS := ["Firm going", "Morning mist", "Crosswind", "Rain-soft going"]
const STYLES := Runner.STYLE_NAMES
const COLORS := ["#e69770", "#a8c9ab", "#d9bb78"]
const UPGRADE_NAMES := ["Training yard", "Press tent", "Tote office"]
const UPGRADE_NOTES := [
	"Your backed runner gains speed in every heat.",
	"Each finish earns one extra fame per level.",
	"Winning tickets return 8% more per level."
]
const COMMISSIONS := [
	"Back the longest price for +2 fame.",
	"Make all three calls for +2 fame.",
	"Finish with two grit in reserve for +2 fame.",
	"Win with the favourite for +2 fame."
]
const FEATURES := [
	["Dew on the rail", "The clover bends", "A downhill straight"],
	["Roots at the bend", "The bramble tunnel", "A fallen oak"],
	["A deep sandbar", "Wind off the sea", "The tidal channel"],
	["Loose shale", "The lantern switchback", "The summit ridge"]
]
const CALL_LABELS := ["Take rail", "Hold pace", "Go wide"]
const LINES := ["rail", "middle", "outside"]

# Compatibility views for callers that read the original public roster arrays.
static var SPECIES: Array:
	get:
		return ROSTER.runners.map(func(r): return r.species_key)
static var RUNNERS: Array:
	get:
		return ROSTER.runners.map(func(r): return r.display_name)
static var STYLE_IDS: Array:
	get:
		return ROSTER.runners.map(func(r): return r.running_style)

var coins := 75
var stage := 0
var season := 0
var fame := 0
var prestige := 0
var total_races := 0
var wins := 0
var finished := false
var upgrades := [0, 0, 0]
var phase := "betting"
var elapsed := 0.0
var pick := -1
var stake := 0
var split := 0
var grit := 2
var last_call_note := ""
var card: Array = []
var last_result: Dictionary = {}
var ledger: Array = []

var stud_book := StudBook.new()

var _career_seed: int
var _card_number := 0
var _condition := 0
var _favoured_style := 0
var _commission := 0
var _finish_scores: Array = []
var _section_drift: Array = []
var _best_lines: Array = []
var _calls := [-1, -1, -1]
var _boost := 0.0

func _init(initial_seed: int = -1) -> void:
	_career_seed = randi() if initial_seed < 0 else initial_seed
	_draw_card()

func stage_info() -> Dictionary:
	return {
		"name": VENUES[stage], "surface": SURFACES[stage], "goal": _fame_goal(),
		"season_name": TOURS[season],
		"brief": "%s favours %s." % [CONDITIONS[_condition], STYLES[_favoured_style].to_lower()],
		"commission": COMMISSIONS[_commission],
		"course_rule": COURSE_RULES[stage], "tour_rule": TOUR_RULES[season]
	}

func _fame_goal() -> int:
	return 44 + stage * 6 + season * 10

func _draw_card() -> void:
	# Separate card generation from live decisions. Reopening a saved ticket
	# regenerates the same quotes, course signals and underlying race.
	var rng := RandomNumberGenerator.new()
	rng.seed = _career_seed + 7919 * _card_number
	_condition = rng.randi_range(0, mini(3, season + stage))
	_favoured_style = (stage + _condition) % STYLES.size()
	_commission = (_card_number + stage) % COMMISSIONS.size()
	var pool := range(mini(ROSTER.runners.size(), 3 + stage + season * 2))
	if _card_number > 0:
		for i in range(pool.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var swap: int = pool[i]
			pool[i] = pool[j]
			pool[j] = swap
	card.clear()
	_finish_scores.clear()
	_section_drift.clear()
	var total_weight := 0.0
	for lane in 3:
		var runner: Runner = ROSTER.runners[pool[lane]]
		var weight := rng.randf_range(0.78, 1.38)
		if runner.running_style == _favoured_style:
			weight *= 1.32
		total_weight += weight
		card.append({
			"name": runner.display_name, "species": runner.species_key, "trait": runner.trait_label(),
			"chance": weight, "odds": 0.0, "color": COLORS[lane]
		})
		# The maximum of independent log(weight) + Gumbel noise samples a
		# winner in proportion to the weights, before player intervention.
		var u := clampf(rng.randf(), 0.000001, 0.999999)
		_finish_scores.append(log(weight) - log(-log(u)))
		_section_drift.append([rng.randf_range(-1.1, 1.1), rng.randf_range(-1.1, 1.1)])
	for entrant in card:
		entrant.chance /= total_weight
		entrant.odds = snappedf(0.96 / entrant.chance, 0.1)
	_best_lines.clear()
	for section in 3:
		_best_lines.append(rng.randi_range(0, 2))
	_calls = [-1, -1, -1]
	_boost = 0.0
	elapsed = 0.0
	pick = -1
	stake = 0
	split = 0
	grit = 2
	last_call_note = ""

func stake_options() -> Array:
	# Small tickets remain affordable after a losing streak.
	return [mini(coins, 4 + season), mini(coins, 10 + season * 3), mini(coins, 20 + season * 5)]

func begin_race(racer_index: int, stake_amount: int) -> bool:
	if phase != "betting" or racer_index < 0 or racer_index >= card.size():
		return false
	if stake_amount <= 0 or stake_amount > coins or stake_amount not in stake_options():
		return false
	pick = racer_index
	stake = stake_amount
	coins -= stake
	phase = "racing"
	return true

func race_duration() -> float:
	if _card_number == 0:
		return 26.0
	return 40.0 + stage * 1.5 + season * 1.5

func advance(delta: float) -> void:
	if phase != "racing" or not is_finite(delta) or delta <= 0.0:
		return
	elapsed = minf(elapsed + delta, race_duration())
	split = mini(2, floori(elapsed * 3.0 / race_duration()))
	if elapsed >= race_duration():
		_settle()

func _open_call() -> int:
	if phase != "racing":
		return -1
	var local_fraction := fmod(elapsed * 3.0 / race_duration(), 1.0)
	if _calls[split] >= 0 or local_fraction < 0.12 or local_fraction > 0.93:
		return -1
	return split

func call_info() -> Dictionary:
	var section := _open_call()
	if section < 0:
		return {}
	var clear_line: int = _best_lines[section]
	# One route is open. Calling that line spends grit; holding restores it.
	# The middle line is represented by Hold, a free opportunity to recover.
	var cue := ["Rail bonus", "Hold, then surge", "Wide costs 2", "Double last call"][stage] as String
	return {
		"prompt": FEATURES[stage][section], "options": CALL_LABELS,
		"hint": "%s clear · %d grit · %s" % [LINES[clear_line].capitalize(), grit, cue]
	}

func make_call(index: int) -> bool:
	var section := _open_call()
	if section < 0 or index < 0 or index > 2:
		return false
	_apply_call(section, index)
	return true

func _apply_call(section: int, index: int) -> void:
	_calls[section] = index
	var clear: bool = _best_lines[section] == index
	var gain := 0.0
	var grit_before := grit
	var outcome: String
	if index == 1:
		grit = mini(3, grit + 1)
		outcome = "Clear middle" if clear else "Pace held"
		gain = 0.18 if clear else 0.025
	else:
		var cost := 2 if stage == 2 and index == 2 else 1
		if grit >= cost:
			grit -= cost
			outcome = "Clean surge" if clear else "Crowded line"
			gain = 0.36 if clear else -0.10
			if clear and (stage == 0 and index == 0):
				gain += 0.22
			elif clear and stage == 1 and section > 0 and _calls[section - 1] == 1:
				gain += 0.34
			elif clear and cost == 2:
				gain += 0.38
		else:
			gain = -0.12
			outcome = "Short of grit"
	_boost += gain * 2.0 if stage == 3 and section == 2 else gain
	if season == 3 and _calls.has(0) and _calls.has(1) and _calls.has(2):
		_boost += 0.48
	last_call_note = "%s · %s · Grit %d → %d" % [CALL_LABELS[index], outcome, grit_before, grit]

func _score(lane: int) -> float:
	var score: float = _finish_scores[lane]
	if lane == pick:
		score += _boost + prestige * 0.095 + upgrades[0] * 0.13
	return score

func positions() -> Array:
	var fraction := clampf(elapsed / race_duration(), 0.0, 1.0)
	var scores: Array = []
	for lane in 3:
		var drift: Array = _section_drift[lane]
		var pace := float(drift[0]) * sin(PI * fraction) + float(drift[1]) * sin(TAU * fraction)
		scores.append(_score(lane) * fraction + pace)
	var leader: float = scores.max()
	var result := []
	for score in scores:
		# Limit margin to keep the three sprites on screen. The finish line
		# is reached first by exactly the same lane used in settlement.
		result.append(fraction * (1.0 - 0.13 * tanh((leader - score) * 0.45)))
	return result

func _earned_commission(winner: int) -> bool:
	match _commission:
		0:
			return _longest_price()
		1:
			return not _calls.has(-1)
		2:
			return grit >= 2
		3:
			for entrant in card:
				if entrant.odds < card[pick].odds:
					return false
			return winner == pick
	return false

func _longest_price() -> bool:
	for entrant in card:
		if entrant.odds > card[pick].odds:
			return false
	return true

func _settle() -> void:
	var winner := 0
	for lane in range(1, card.size()):
		if _score(lane) > _score(winner):
			winner = lane
	var won := winner == pick
	var payout := 0
	if won:
		wins += 1
		var return_factor: float = 1.0 + 0.08 * upgrades[2]
		if season == 2 and _longest_price():
			return_factor *= 1.3
		payout = roundi(stake * float(card[pick].odds) * return_factor)
	var grant := 7 + prestige * 2 + stage
	var bonus := _earned_commission(winner)
	var earned: int = 4 + int(won) * 3 + upgrades[1] + int(bonus) * 2
	var notes: Array[String] = []
	if bonus:
		notes.append("Commission +2 fame")
	if season == 1 and _calls == _best_lines:
		earned += 2
		notes.append("Clean sweep +2 fame")
	if season == 2 and won and _longest_price():
		notes.append("Upset purse +30%")
	if season == 3 and _calls.has(0) and _calls.has(1) and _calls.has(2):
		notes.append("Crown flourish")
	coins += grant + payout
	fame += earned
	total_races += 1
	stud_book.record(total_races, card, winner, pick)
	last_result = {
		"winner": winner, "won": won, "payout": payout, "grant": grant, "fame": earned,
		"note": " · ".join(notes) if not notes.is_empty() else "Appearance fee paid"
	}
	ledger.push_front({
		"runner": card[pick].name, "won": won, "payout": payout, "grant": grant,
		"stake": stake, "venue": VENUES[stage]
	})
	if ledger.size() > 24:
		ledger.pop_back()
	phase = "result"

func next_card() -> bool:
	if phase != "result":
		return false
	if fame >= _fame_goal():
		if stage == VENUES.size() - 1:
			finished = season == TOURS.size() - 1
			phase = "complete" if finished else "promotion"
			return true
		stage += 1
		fame = 0
		coins += 20 + stage * 5
	_new_heat()
	return true

func promote() -> bool:
	if phase != "promotion":
		return false
	season += 1
	prestige += 1
	stage = 0
	fame = 0
	upgrades = [0, 0, 0]
	coins = 75 + prestige * 20
	_new_heat()
	return true

func _new_heat() -> void:
	_card_number = total_races
	phase = "betting"
	_draw_card()

func upgrade_info(index: int) -> Dictionary:
	if index < 0 or index >= upgrades.size():
		return {}
	var level: int = upgrades[index]
	return {
		"name": UPGRADE_NAMES[index], "description": UPGRADE_NOTES[index],
		"level": level, "max_level": 3, "cost": [42, 95, 175, 0][level]
	}

func buy_upgrade(index: int) -> bool:
	var info := upgrade_info(index)
	if info.is_empty() or phase != "betting" or info.level >= info.max_level:
		return false
	# Keep enough for a minimum ticket, even when an upgrade is affordable.
	if coins < info.cost + 4 + season:
		return false
	coins -= int(info.cost)
	upgrades[index] += 1
	return true

## Store decisions and the seed. The card, grit, current split and pace modifiers
## can be regenerated. Settled results are stored so a restore never pays twice.
func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION, "career_seed": _career_seed, "card_number": _card_number,
		"season": season, "stage": stage, "coins": coins, "fame": fame, "wins": wins,
		"total_races": total_races, "upgrades": upgrades.duplicate(), "phase": phase,
		"elapsed": elapsed, "pick": pick, "stake": stake, "calls": _calls.duplicate(),
		"last_result": last_result.duplicate(true), "ledger": ledger.duplicate(true),
		"stud_book": stud_book.to_dict()
	}

func restore(data: Dictionary) -> bool:
	if not _valid_save(data):
		return false
	_career_seed = int(data.career_seed)
	_card_number = int(data.card_number)
	season = int(data.season)
	prestige = season
	stage = int(data.stage)
	coins = int(data.coins)
	fame = int(data.fame)
	wins = int(data.wins)
	total_races = int(data.total_races)
	upgrades = data.upgrades.map(func(n): return int(n))
	phase = data.phase
	finished = phase == "complete"
	_draw_card()
	elapsed = float(data.elapsed)
	pick = int(data.pick)
	stake = int(data.stake)
	split = mini(2, floori(elapsed * 3.0 / race_duration()))
	for section in 3:
		var call_index := int(data.calls[section])
		if call_index >= 0:
			_apply_call(section, call_index)
	last_result = data.last_result.duplicate(true)
	ledger = data.ledger.duplicate(true)
	stud_book.restore(data.get("stud_book", {}), total_races)
	return true

static func _integer(value: Variant, low: int, high: int) -> bool:
	if typeof(value) not in [TYPE_INT, TYPE_FLOAT]:
		return false
	return is_finite(value) and value >= low and value <= high and floor(value) == value

static func _valid_triplet(value: Variant, low: int, high: int) -> bool:
	if not value is Array or value.size() != 3:
		return false
	for n in value:
		if not _integer(n, low, high):
			return false
	return true

static func _valid_save(data: Dictionary) -> bool:
	if data.get("version") != SAVE_VERSION or not _integer(data.get("career_seed"), 0, 0xffffffff):
		return false
	for key in ["card_number", "total_races", "wins", "fame", "coins"]:
		if not _integer(data.get(key), 0, 2147483647):
			return false
	if not _integer(data.get("season"), 0, 3) or not _integer(data.get("stage"), 0, 3):
		return false
	if not _valid_triplet(data.get("upgrades"), 0, 3) or not _valid_triplet(data.get("calls"), -1, 2):
		return false
	if data.get("phase") not in ["betting", "racing", "promotion", "result", "complete"]:
		return false
	if not _integer(data.get("stake"), 0, 100) or not _integer(data.get("pick"), -1, 2):
		return false
	if typeof(data.get("elapsed")) not in [TYPE_INT, TYPE_FLOAT]:
		return false
	if not _valid_race_state(data):
		return false
	var settled: bool = data.phase in ["result", "promotion", "complete"]
	if not data.get("last_result") is Dictionary or not data.get("ledger") is Array or data.ledger.size() > 24:
		return false
	if settled or not data.last_result.is_empty():
		if not _integer(data.last_result.get("winner"), 0, 2) or not data.last_result.get("won") is bool:
			return false
		if not data.last_result.get("note") is String:
			return false
		for key in ["payout", "grant", "fame"]:
			if not _integer(data.last_result.get(key), 0, 2147483647):
				return false
	for entry in data.ledger:
		if not entry is Dictionary or not entry.get("won") is bool:
			return false
		if not entry.get("runner") is String or not entry.get("venue") is String:
			return false
		for key in ["payout", "grant", "stake"]:
			if not _integer(entry.get(key), 0, 2147483647):
				return false
	return true

## A valid save may be between cards, on the track, at settlement or at one
## of the two tour boundaries. Keep these combinations safe before restoring.
static func _valid_race_state(data: Dictionary) -> bool:
	var duration := 26.0 if data.card_number == 0 else 40.0 + 1.5 * (int(data.stage) + int(data.season))
	if not is_finite(data.elapsed) or data.elapsed < 0 or data.elapsed > duration:
		return false
	if data.wins > data.total_races:
		return false
	var settled: bool = data.phase in ["result", "promotion", "complete"]
	if data.card_number + int(settled) != data.total_races:
		return false
	if data.phase == "betting":
		return data.pick == -1 and data.stake == 0 and data.elapsed == 0 and data.coins > 0 and _valid_triplet(data.calls, -1, -1)
	if data.pick < 0 or data.stake < 1:
		return false
	if data.phase == "racing":
		return data.elapsed < duration
	if data.elapsed != duration:
		return false
	if data.phase in ["promotion", "complete"]:
		if data.stage != VENUES.size() - 1:
			return false
		return (data.season == TOURS.size() - 1) == (data.phase == "complete")
	return true
