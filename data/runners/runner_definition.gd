class_name RunnerDefinition
extends Resource
## A named entrant. The species key links art and the stud book across saves.

enum RunningStyle { QUICK_FEET, STRONG_STRIDE, SURE_FOOTING }
const STYLE_NAMES := ["Quick feet", "Strong stride", "Sure footing"]

@export var species_key: String
@export var display_name: String
@export var running_style: RunningStyle = RunningStyle.QUICK_FEET
@export_multiline var collection_note: String


func trait_label() -> String:
	return STYLE_NAMES[running_style]
