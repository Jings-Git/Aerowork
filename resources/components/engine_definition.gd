class_name EngineDefinition
extends Resource
## Fictional preset engine. All numbers are game-balance values, not real specifications.

@export var component_id: StringName
@export var display_name: String
@export var thrust_kn: float
@export var nacelle_radius_m: float = 0.784
@export var mass_kg: float
## Per-engine catalogue flow in kg/h, independent of the cruise model.
@export var base_fuel_consumption_kg_per_hour: float
@export var purchase_cost_credits: int
@export var interface_standard: StringName
## Optional future visual, shared by both engine instances; model forward is -Z.
@export var model_scene: PackedScene

@export_group("Cruise")
## Positive constant cruise TSFC in kg/(N·s). Multiply by 3600 for kg/(N·h).
## Fuel flow scales linearly at fixed thrust. Zero means absent in legacy drafts.
@export_range(0.000000000001, 0.001, 0.000000000001, "or_greater", "suffix:kg/(N·s)") var cruise_tsfc_kg_per_n_s: float
