class_name AircraftPlatformDefinition
extends Resource
## Platform identity and fixed module selections; no tail/gear designer in this version.

@export var platform_id: StringName
@export var display_name: String
@export_multiline var data_note: String
@export var fixed_tail_id: StringName
@export var fixed_landing_gear_id: StringName
@export var reserved_variant_ids: Array[StringName] = []
