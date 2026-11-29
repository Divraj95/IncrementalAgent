extends AcceptDialog
## In a source checkout the club seal fills the portrait slot until packs are prepared.

const STEWARD := "res://art/minifantasy/officials/steward.png"


func _ready() -> void:
	if ResourceLoader.exists(STEWARD):
		%Steward.texture = load(STEWARD)
