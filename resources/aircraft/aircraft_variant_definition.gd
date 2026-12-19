class_name AircraftVariantDefinition
extends Resource
## Shared catalogue defaults. Create an editable configuration before changing parameters.

@export var variant_id: StringName
@export var display_name: String
@export var platform: AircraftPlatformDefinition
@export var fuselage: FuselageDefinition
@export var wing: WingDefinition
@export var engine: EngineDefinition


func create_configuration() -> AircraftConfiguration:
	var configuration := AircraftConfiguration.new()
	configuration.variant_id = variant_id
	configuration.display_name = display_name
	# Explicit copies keep loaded .tres catalogue resources out of editable designs.
	configuration.platform = platform.duplicate(true) as AircraftPlatformDefinition
	configuration.fuselage = fuselage.duplicate(true) as FuselageDefinition
	configuration.wing = wing.duplicate(true) as WingDefinition
	configuration.engine = engine.duplicate(true) as EngineDefinition
	configuration.performance = AircraftPerformanceData.new()
	return configuration
