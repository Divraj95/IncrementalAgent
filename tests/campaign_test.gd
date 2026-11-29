extends SceneTree
## Headless rule checks, followed by a deterministic audit of entire careers.
## Run with godot --headless --path . --script res://tests/campaign_test.gd

const Campaign = preload("res://game/campaign.gd")
var failures := 0
var checks := 0


func _init() -> void:
	test_ticket_and_restore()
	test_progression()
	test_other_policies()
	test_course_rules()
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
	check(career.last_call_note.contains("Grit 2 → 1"), "Live response shows the grit spent")
	var resumed := Campaign.new(1)
	check(resumed.restore(json_roundtrip(career.to_dict())), "Resume active heat from JSON")
	check(resumed.card == career.card and resumed.positions() == career.positions(), "Deterministic race on load")
	check(resumed.grit == career.grit and resumed.call_info().is_empty(), "Call replayed on resume")
	check(resumed.last_call_note == career.last_call_note, "Live call feedback restored")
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
	var early_promotion := career.to_dict()
	early_promotion.phase = "promotion"
	check(not career.restore(early_promotion), "A local venue cannot skip directly to promotion")
	check(career.next_card(), "Print next ticket")
	check(career.last_call_note.is_empty(), "New heat clears old call feedback")
	check(resumed.restore(json_roundtrip(career.to_dict())), "Resume between heats after JSON number conversion")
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

## Compare less specialised players against the press-first baseline. Each
## strategy consumes the same clock as the application, advanced in sections.
func test_other_policies() -> void:
	for policy in ["mixed", "passive"]:
		var minutes := []
		for seed_number in 32:
			var career := Campaign.new(seed_number)
			var track_seconds := 0.0
			while not career.finished and career.total_races < 450:
				if career.phase == "promotion":
					career.promote()
				if policy == "mixed":
					var first := career.total_races % 3
					for offset in 3:
						career.buy_upgrade((first + offset) % 3)
				var lane := career.total_races % 3
				var ticket_slot := 1 if policy == "mixed" else 2
				if not career.begin_race(lane, career.stake_options()[ticket_slot]):
					break
				var duration := career.race_duration()
				track_seconds += duration
				if policy == "mixed":
					for section in 3:
						career.advance((section + 0.5) * duration / 3.0 - career.elapsed)
						var hint: String = career.call_info().hint
						var choice := 1
						if career.grit >= 2:
							if hint.begins_with("Rail"):
								choice = 0
							elif hint.begins_with("Outside"):
								choice = 2
						career.make_call(choice)
				career.advance(duration)
				check(career.coins > 0, "Purse prevents bankruptcy")
				career.next_card()
			check(career.finished, "Alternative policy completes")
			minutes.append((track_seconds + 13.0 * career.total_races) / 60.0)
		minutes.sort()
		print("%s policy, 13 seconds combined between heats: %.1f / %.1f / %.1f minutes" % [
			policy, minutes.front(), minutes[16], minutes.back()
		])


func test_course_rules() -> void:
	var career := Campaign.new(5)
	var seed_save := career.to_dict()
	# Build normal starting cards on each venue with an otherwise common seed.
	# The campaign's public save format lets the test concentrate on the course.
	for venue in 4:
		var start: Dictionary = seed_save.duplicate(true)
		start.stage = venue
		check(career.restore(start), "Scenario save accepted")
		check(career.begin_race(0, 4), "Venue race starts")
		for section in 3:
			var time: float = (section + 0.5) * career.race_duration() / 3.0
			career.advance(time - career.elapsed)
			var before: int = career.grit
			var action := 1 if section == 0 else 2
			check(career.make_call(action), "Player can choose a route at every venue")
			var cost := 2 if venue == 2 else 1
			var expected := mini(3, before + 1) if action == 1 else (before - cost if before >= cost else before)
			check(career.grit == expected, "Venue grit rule respected")
