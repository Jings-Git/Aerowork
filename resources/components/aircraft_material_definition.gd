class_name AircraftMaterialDefinition
extends Resource
## Shared engineering material identity, independent of visual materials.

@export var material_id: StringName
@export var display_name: String
@export_multiline var data_note: String

@export_group("Manufacturing")
## Positive, dimensionless multiplier on direct manufacturing cost.
@export_range(0.000001, 10.0, 0.000001, "or_greater") var cost_factor := 1.0
## Positive, dimensionless multiplier on standard work hours.
@export_range(0.000001, 10.0, 0.000001, "or_greater") var work_hour_factor := 1.0

@export_group("Performance")
## Multiplier on this component's structural mass only.
@export_range(0.000001, 10, 0.000001, "or_greater") var structural_mass_factor := 1.0
