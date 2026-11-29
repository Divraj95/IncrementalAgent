extends SceneTree
## Headless rule checks, followed by a deterministic audit of entire careers.
## Run with godot --headless --path . --script res://tests/campaign_test.gd

const Campaign = preload("res://game/campaign.gd")
var failures := 0
var checks := 0


func _init() -> void:
	test_ticket_and_restore()
	test_progression()
	print("Campaign checks: %d passed, %d failed" % [checks - failures, failures])
	quit(1 if failures else 0)


func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(label)


func json_roundtrip(data: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(data, "", true, true))


func test_ticket_and_restore() -> void:
	var career := Campaign.new(903)
	var initial := career.coins
	check(not career.begin_race(-1, 4), "Invalid runner accepted")
	check(not career.begin_race(1, 999), "Invalid ticket accepted")
	check(career.begin_race(2, 10), "A valid ticket starts a race")
	check(career.coins == initial - 10, "Ticket cost deducted once")
	check(not career.begin_race(1, 10), "Cannot overwrite active ticket")
	check(not career.buy_upgrade(0), "Cannot change odds mid-race")
	check(not career.make_call(2), "Call rejected before first window")
	career.advance(career.race_duration() * 0.15)
	check(not career.call_info().is_empty(), "First call opens")
	check(career.make_call(0), "Active call accepted")
	check(not career.make_call(1), "Same segment cannot be called twice")
	var resumed := Campaign.new(1)
	check(resumed.restore(json_roundtrip(career.to_dict())), "Resume active heat from JSON")
	check(resumed.card == career.card and resumed.positions() == career.positions(), "Deterministic race on load")
	check(resumed.grit == career.grit and resumed.call_info().is_empty(), "Call replayed on resume")
	career.advance(99)
	resumed.advance(99)
	check(resumed.last_result == career.last_result and resumed.coins == career.coins, "Settlement matches uninterrupted heat")
	check(career.positions().find(1.0) == career.last_result.winner, "Winner reaches the finish first")
	var settled := career.coins
	career.advance(1)
	check(career.coins == settled and career.total_races == 1, "Settled heat cannot pay twice")
	var malformed := career.to_dict()
	malformed.upgrades[0] = "invalid"
	check(not career.restore(malformed) and career.coins == settled, "Invalid save leaves the current game intact")
	check(career.next_card(), "Print next ticket")
	check(career.stake_options()[0] <= career.coins, "Another ticket remains affordable")


func test_progression() -> void:
	var durations := []
	var race_counts := []
	for seed_number in 32:
		var career := Campaign.new(seed_number)
		var track_seconds := 0.0
		var promotions := 0
		var capped_upgrades := false
		while not career.finished and career.total_races < 450:
			if career.phase == "promotion":
				var level := career.prestige
				check(career.promote(), "Promotion allowed")
				check(career.prestige == level + 1 and career.upgrades == [0, 0, 0], "Promotion rebuilds with permanent benefits")
				promotions += 1
			# Steward prioritises press facilities, backs the favourite and
			# uses the smallest ticket. Open routes are called while grit lasts.
			for index in [1, 0, 2]:
				career.buy_upgrade(index)
			capped_upgrades = capped_upgrades or career.upgrades.has(3)
			var odds := career.card.map(func(runner): return runner.odds)
			check(career.begin_race(odds.find(odds.min()), career.stake_options()[0]), "Can always afford another heat")
			var seconds := career.race_duration()
			track_seconds += seconds
			for section in 3:
				var target: float = (section + 0.5) * seconds / 3.0
				career.advance(target - career.elapsed)
				var hint: String = career.call_info().hint
				var action := 1
				if career.grit > 0:
					if hint.begins_with("Rail"):
						action = 0
					elif hint.begins_with("Outside"):
						action = 2
				check(career.make_call(action), "Each section offers a tactical call")
			career.advance(seconds)
			check(career.phase == "result", "Heat reaches settlement")
			check(career.next_card(), "Resolve results and circuit progress")
		check(career.finished and career.phase == "complete", "All touring circuits reach the championship ending")
		check(promotions == 3 and capped_upgrades, "All prestige tiers and a facility cap reached")
		var copy := Campaign.new()
		check(copy.restore(json_roundtrip(career.to_dict())) and copy.finished, "Championship ending survives save/load")
		durations.append(track_seconds / 60.0)
		race_counts.append(career.total_races)
	durations.sort()
	race_counts.sort()
	print("32 seeded careers: heats %d / %d / %d, race minutes %.1f / %.1f / %.1f (min / median / max)" % [
		race_counts.front(), race_counts[16], race_counts.back(), durations.front(), durations[16], durations.back()
	])
