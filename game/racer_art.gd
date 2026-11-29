extends RefCounted
## Resolve the prepared production art and the bundled developer art through
## the same interface. Use ResourceLoader so imported textures work in a PCK.

static func portrait(species: String) -> Texture2D:
	return _texture(species + "_portrait.png")


static func run_strip(species: String) -> Texture2D:
	return _texture(species + "_run.png")


static func _texture(filename: String) -> Texture2D:
	var prepared := "res://art/minifantasy/racers/" + filename
	if ResourceLoader.exists(prepared):
		return load(prepared) as Texture2D
	return load("res://art/racers/" + filename) as Texture2D
