extends SceneTree
## Run from the staged bundle directory using --main-pack. Load each texture
## and the credits scene through the PCK's exported resource remaps.

func _initialize() -> void:
	var paths := OS.get_cmdline_user_args()
	if paths.is_empty():
		printerr("No exported resources supplied for verification.")
		quit(1)
		return
	for path in paths:
		if not path.begins_with("res://") or ResourceLoader.load(path) == null:
			printerr("Missing or unreadable exported resource: ", path)
			quit(1)
			return
	print("Loaded ", paths.size(), " shipped resources from the PCK.")
	quit()
