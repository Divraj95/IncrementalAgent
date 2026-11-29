class_name RunnerRoster
extends Resource
## Stable draw order. The campaign unlocks longer prefixes of this array.

const Runner = preload("res://data/runners/runner_definition.gd")

@export var runners: Array[Runner] = []
