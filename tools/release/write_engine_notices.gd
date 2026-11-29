extends SceneTree
## The export editor embeds the notices for its engine version. Emit both
## package attributions and the license bodies referenced by those entries.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		printerr("Supply exactly one notice output path after --")
		quit(1)
		return
	var output := FileAccess.open(args[0], FileAccess.WRITE)
	if output == null:
		printerr("Cannot create notice file: ", args[0])
		quit(1)
		return
	output.store_line("Clover Downs uses Godot Engine " + Engine.get_version_info().string)
	output.store_line(Engine.get_license_text())
	output.store_line("THIRD-PARTY COMPONENTS IN GODOT")
	for component in Engine.get_copyright_info():
		output.store_line("\n" + component.name)
		for part in component.parts:
			output.store_line("Files: " + ", ".join(part.files))
			output.store_line("Copyright: " + "\n".join(part.copyright))
			output.store_line("License: " + part.license)
	output.store_line("\nLICENSE TEXTS")
	var licenses := Engine.get_license_info()
	var names := licenses.keys()
	names.sort()
	for license_name in names:
		output.store_line("\n" + str(license_name) + "\n" + str(licenses[license_name]))
	var error := output.get_error()
	output.close()
	quit(0 if error == OK else 1)
