class_name ComponentTechnologyDefinition
extends Resource
## Technology for one component family. Geometry stays on the selected component.

@export var technology_id: StringName
## Component family shared by technology alternatives, independent of the preset ID.
@export var component_id: StringName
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

## Multiplier on this component's parasite drag only.
@export_range(0.000001, 10, 0.000001, "or_greater") var parasite_drag_factor := 1.0
## Wing only. Game Mach setting above which wave drag grows.
@export_range(0.001, 1, 0.001) var wave_drag_onset_mach := 0.75
