extends SceneTree
## Round-trip and interrupted-write recovery. Never uses the player's save.
const Storage = preload("res://game/storage.gd")


func _initialize() -> void:
	var prefix := "user://test-save-%d" % OS.get_process_id()
	var ok := Storage.read_campaign(prefix).is_empty()
	ok = ok and Storage.write_campaign({"coins": 150, "phase": "betting"}, prefix)
	ok = ok and Storage.write_campaign({"coins": 170, "phase": "result"}, prefix)
	ok = ok and Storage.read_campaign(prefix).get("coins") == 170
	var damaged := FileAccess.open(prefix + "-1.json", FileAccess.WRITE)
	if damaged:
		damaged.store_string('{"partial":')
		damaged.close()
	ok = ok and Storage.read_campaign(prefix).get("coins") == 150
	ok = ok and Storage.write_campaign({"coins": 180}, prefix)
	ok = ok and Storage.read_campaign(prefix).get("coins") == 180
	for slot in range(2):
		DirAccess.remove_absolute(prefix + "-%d.json" % slot)
	print("Save journal round-trip, interrupted write, and recovery: ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
