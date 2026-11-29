extends VBoxContainer
## Wallet and both utility buttons remain present as the player changes pages.
signal sound_requested
signal handbook_requested

const SOUND = preload("res://art/ui/marks/sound.png")
const MUTE = preload("res://art/ui/marks/mute.png")
const TITLES := ["Race board", "The stable", "Race ledger", "Circuits", "Stud book"]

func _ready() -> void:
	%Sound.pressed.connect(sound_requested.emit)
	%Handbook.pressed.connect(handbook_requested.emit)

func refresh(page: int, coins: int, muted: bool) -> void:
	%PageCrumb.text = TITLES[page].to_upper()
	%Wallet.text = str(coins)
	%Sound.icon = MUTE if muted else SOUND
