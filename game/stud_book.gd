extends RefCounted
## Collection statistics are independent of ticket income and tour progression.
## Count each settled card once, including finishes by runners the player did
## not back. Saving at a result screen must never award the same ribbon twice.

const FORMAT := 1
const GOLD_THRESHOLD := 3
var _runners: Dictionary = {}
var _last_heat := 0


func record(heat_number: int, card: Array, winner: int, pick: int) -> void:
	if heat_number <= _last_heat or winner < 0 or winner >= card.size() or pick < 0 or pick >= card.size():
		return
	for lane in card.size():
		var species := String(card[lane].species)
		var entry := progress(species)
		entry.starts += 1
		if lane == winner:
			entry.wins += 1
			if lane == pick:
				entry.tickets += 1
		_runners[species] = entry
	_last_heat = heat_number


func progress(species: String) -> Dictionary:
	var entry: Dictionary = _runners.get(species, {"starts": 0, "wins": 0, "tickets": 0})
	return entry.duplicate()


func discovered() -> int:
	return _runners.size()


func gilded() -> int:
	var count := 0
	for entry in _runners.values():
		if entry.tickets >= GOLD_THRESHOLD:
			count += 1
	return count


func to_dict() -> Dictionary:
	return {"format": FORMAT, "runners": _runners.duplicate(true)}


func restore(data: Variant, settled_heats: int) -> void:
	# A save from before collections starts counting at the next heat. Earlier
	# ledgers only contain backed runners and cannot reconstruct the full field.
	_runners.clear()
	_last_heat = settled_heats
	if not data is Dictionary or data.get("format") != FORMAT or not data.get("runners") is Dictionary:
		return
	for species in data.runners:
		var entry: Variant = data.runners[species]
		if not species is String or not entry is Dictionary:
			continue
		if not _valid_count(entry.get("starts"), 1, settled_heats):
			continue
		if not _valid_count(entry.get("wins"), 0, int(entry.starts)):
			continue
		if not _valid_count(entry.get("tickets"), 0, int(entry.wins)):
			continue
		_runners[species] = {"starts": int(entry.starts), "wins": int(entry.wins), "tickets": int(entry.tickets)}


func _valid_count(value: Variant, low: int, high: int) -> bool:
	if typeof(value) not in [TYPE_FLOAT, TYPE_INT]:
		return false
	return is_finite(value) and floor(value) == value and value >= low and value <= high
