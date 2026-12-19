class_name EngineDefinition
extends Resource
## Fictional preset engine. All numbers are game-balance values, not real specifications.

@export var component_id: StringName
@export var display_name: String
@export var thrust_kn: float
@export var nacelle_radius_m: float = 0.784
@export var mass_kg: float
## Reference fuel flow per engine; no flight-condition formula is implemented yet.
@export var base_fuel_consumption_kg_per_hour: float
@export var purchase_cost_credits: int
@export var interface_standard: StringName
## Optional future visual, shared by both engine instances; model forward is -Z.
@export var model_scene: PackedScene
