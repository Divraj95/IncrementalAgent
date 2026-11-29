extends Button
## One entrant on the betting board. The host owns selection and connects pressed.
## configure() works before or after the scene is added to the starting field.

const S = preload("res://game/ui/club_style.gd")
const RacerArt = preload("res://game/racer_art.gd")


func _ready() -> void:
	# Match the rest of the programme's fonts on Windows and Linux.
	%Lane.add_theme_font_override("font", S.face("caps"))
	%RunnerName.add_theme_font_override("font", S.face("display"))
	%Trait.add_theme_font_override("font", S.face("body"))
	%Chance.add_theme_font_override("font", S.face("body"))
	%Price.add_theme_font_override("font", S.face("bold"))


func configure(index: int, racer: Dictionary, chosen: bool, compact: bool = false) -> void:
	set_meta("action_id", "runner%d" % index)
	set_pressed_no_signal(chosen)
	%Lane.text = "LANE  %02d" % (index + 1)
	%Lane.add_theme_color_override("font_color", Color.from_string(racer.color, S.GOLD).lightened(0.18))
	%SelectionMark.text = "●" if chosen else "○"
	%SelectionMark.add_theme_color_override("font_color", S.GOLD if chosen else S.FAINT)
	%Portrait.texture = RacerArt.portrait(racer.species)
	%PortraitFrame.self_modulate = Color("#354738") if chosen else Color("#263d36")
	%RunnerName.text = racer.name
	%Trait.text = str(racer.trait).capitalize()
	%Chance.text = "%.0f%% form" % (float(racer.chance) * 100.0)
	%Price.text = "%.2f×" % racer.odds
	%Price.add_theme_color_override("font_color", S.GOLD if chosen else S.TEXT)
	custom_minimum_size.y = 98.0 if compact else 108.0
	var inset := 10 if compact else 13
	%Insets.add_theme_constant_override("margin_left", inset)
	%Insets.add_theme_constant_override("margin_right", inset)
	%Portrait.custom_minimum_size = Vector2.ONE * (38 if compact else 47)
	%RunnerName.add_theme_font_size_override("font_size", 18 if compact else 21)
	tooltip_text = "%s · %s · %.0f%% chance · %.2f× return" % [racer.name, racer.trait, float(racer.chance) * 100.0, racer.odds]
	accessibility_name = "Lane %d, %s" % [index + 1, tooltip_text]
