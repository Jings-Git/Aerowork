class_name FuselageDefinition
extends Resource
## Fictional game-balance dimensions in metres; not real aircraft specifications.

@export var component_id: StringName
@export var display_name: String
@export var nose_length_m: float
@export var central_length_m: float
@export var tail_length_m: float
@export var diameter_m: float
@export var window_spacing_m: float
@export var seat_pitch_m: float
@export var cabin_front_clearance_m: float
@export var cabin_rear_clearance_m: float
@export var seats_per_row: int
@export var cabin_layout_id: StringName

var length_m: float:
	get:
		return nose_length_m + central_length_m + tail_length_m
