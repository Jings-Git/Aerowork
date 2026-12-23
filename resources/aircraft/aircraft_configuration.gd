class_name AircraftConfiguration
extends Resource
## Editable design instance. Create through AircraftVariantDefinition.create_configuration().

@export var variant_id: StringName
@export var display_name: String
@export var platform: AircraftPlatformDefinition
@export var fuselage: FuselageDefinition
@export var wing: WingDefinition
## A single preset is used for both engines, including its optional model scene.
@export var engine: EngineDefinition
@export var performance: AircraftPerformanceData
## Older drafts embedded manufacturing selections without their performance parameters.
@export_storage var has_component_performance := false

## Tip-to-tip span belongs to the assembled design, not the wing alone.
var wing_span_m: float:
	get:
		return wing.total_span_m(fuselage.diameter_m)
	set(value):
		wing.set_total_span_m(value, fuselage.diameter_m)


func get_engine_mount_transforms() -> Array[Transform3D]:
	return wing.get_engine_mount_transforms(fuselage.diameter_m)
