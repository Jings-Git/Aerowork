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
