extends RefCounted
## A journal with two alternating save files. A failed write can damage only
## the older slot. Each slot includes a checksum of the exact serialized data.

const DEFAULT_PREFIX := "user://campaign"
const FORMAT := 1


static func read_campaign(prefix: String = DEFAULT_PREFIX) -> Dictionary:
	var latest := _latest_slot(prefix)
	return latest.get("campaign", {})


static func write_campaign(data: Dictionary, prefix: String = DEFAULT_PREFIX) -> bool:
	if data.is_empty():
		return false
	var current := _latest_slot(prefix)
	var generation := int(current.get("generation", 0)) + 1
	var slot := 1 - int(current.get("slot", 1))
	var payload := JSON.stringify(data, "", true, true)
	var envelope := {
		"format": FORMAT,
		"generation": generation,
		"payload": payload,
		"checksum": payload.sha256_text()
	}
	var path := _slot_path(prefix, slot)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(envelope))
	file.flush()
	var error := file.get_error()
	file.close()
	return error == OK and not _read_slot(prefix, slot).is_empty()


static func _latest_slot(prefix: String) -> Dictionary:
	var first := _read_slot(prefix, 0)
	var second := _read_slot(prefix, 1)
	if int(second.get("generation", 0)) > int(first.get("generation", 0)):
		return second
	return first


static func _slot_path(prefix: String, slot: int) -> String:
	return "%s-%d.json" % [prefix, slot]


static func _read_slot(prefix: String, slot: int) -> Dictionary:
	var path := _slot_path(prefix, slot)
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK or not parser.data is Dictionary:
		return {}
	var record: Dictionary = parser.data
	if record.get("format") != FORMAT or not record.get("payload") is String:
		return {}
	var payload: String = record.payload
	if payload.sha256_text() != record.get("checksum") or int(record.get("generation", 0)) < 1:
		return {}
	if parser.parse(payload) != OK or not parser.data is Dictionary:
		return {}
	return {"generation": int(record.generation), "campaign": parser.data, "slot": slot}
