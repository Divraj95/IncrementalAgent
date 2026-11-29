extends RefCounted
## Rules for a four-tour racing career. The dashboard owns input, elapsed time
## and disk I/O. A card is derived from its career seed and completed heat count.

const SAVE_VERSION := 1
const VENUES := ["Clover Downs", "Bramblebank", "Saltwind Strand", "Lantern Summit"]
const SURFACES := ["Spring turf", "Root-bound trail", "Tidal sand", "Mountain shale"]
const TOURS := ["County Circuit", "Provincial Cup", "Royal Invitational", "Crown Championship"]
const CONDITIONS := ["Firm going", "Morning mist", "Crosswind", "Rain-soft going"]
const STYLES := ["Quick feet", "Strong stride", "Sure footing"]
const COLORS := ["#e69770", "#a8c9ab", "#d9bb78"]
const SPECIES := ["fox", "hare", "badger", "squirrel", "boar", "stag", "hedgehog", "wolf"]
const RUNNERS := ["Copper Comet", "Clover Dash", "Bramble Jack", "Nutmeg Flash", "Iron Truffle", "Silver Crown", "Pip Thistle", "Ash Howler"]
const STYLE_IDS := [0, 1, 2, 0, 1, 1, 2, 2]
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
const LINES := ["rail", "middle", "outside"]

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
var card: Array = []
var last_result: Dictionary = {}
var ledger: Array = []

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
		"commission": COMMISSIONS[_commission]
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
	var pool := range(mini(SPECIES.size(), 3 + stage + season * 2))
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
		var id: int = pool[lane]
		var weight := rng.randf_range(0.78, 1.38)
		if STYLE_IDS[id] == _favoured_style:
			weight *= 1.32
		total_weight += weight
		card.append({
			"name": RUNNERS[id], "species": SPECIES[id], "trait": STYLES[STYLE_IDS[id]],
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
	return {
		"prompt": FEATURES[stage][section], "options": ["Take rail", "Hold pace", "Go wide"],
		"hint": "%s line clear · %d grit" % [LINES[clear_line].capitalize(), grit]
	}

func make_call(index: int) -> bool:
	var section := _open_call()
	if section < 0 or index < 0 or index > 2:
		return false
	_calls[section] = index
	if index == 1:
		grit = mini(3, grit + 1)
		_boost += 0.18 if _best_lines[section] == 1 else 0.025
	elif grit > 0:
		grit -= 1
		_boost += 0.36 if _best_lines[section] == index else -0.10
	else:
		_boost -= 0.12
	return true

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
			for entrant in card:
				if entrant.odds > card[pick].odds:
					return false
			return true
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

func _settle() -> void:
	var winner := 0
	for lane in range(1, card.size()):
		if _score(lane) > _score(winner):
			winner = lane
	var won := winner == pick
	var payout := 0
	if won:
		wins += 1
		payout = roundi(stake * float(card[pick].odds) * (1.0 + 0.08 * upgrades[2]))
	var grant := 7 + prestige * 2 + stage
	var bonus := _earned_commission(winner)
	var earned: int = 4 + int(won) * 3 + upgrades[1] + int(bonus) * 2
	coins += grant + payout
	fame += earned
	total_races += 1
	last_result = {
		"winner": winner, "won": won, "payout": payout, "grant": grant, "fame": earned,
		"note": "Commission earned · +2 fame" if bonus else "Appearance fee paid"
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
