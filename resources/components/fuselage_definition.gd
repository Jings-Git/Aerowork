class_name FuselageDefinition
extends Resource
## Fictional game-balance dimensions in metres; not real aircraft specifications.

const LENGTH_RANGE_M := Vector2(29, 36)
const DIAMETER_RANGE_M := Vector2(3.0, 3.6)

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

@export_group("Manufacturing")
## Null selections are valid for legacy drafts and unconfigured presets.
@export var material: AircraftMaterialDefinition
@export var technology: ComponentTechnologyDefinition

var length_m: float:
	get:
		return nose_length_m + central_length_m + tail_length_m
	set(value):
		central_length_m = clampf(value, LENGTH_RANGE_M.x, LENGTH_RANGE_M.y) - nose_length_m - tail_length_m
