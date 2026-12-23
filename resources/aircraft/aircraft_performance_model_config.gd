class_name AircraftPerformanceModelConfig
extends Resource
## Uncalibrated game coefficients. Supply a saved model or an independent experiment copy.

@export_group("Model Information")
## Stable model identity for comparing experiments. Does not select formulas.
@export var model_id: StringName
## Revision label for the coefficient set.
@export var model_version: String

@export_group("Mass Model")
## Nonnegative fixed equipment budget. Adds directly to empty mass, excluding engines and structure.
@export_range(0, 100000, 0.1, "or_greater", "suffix:kg") var fixed_mass_kg: float
## Positive mass per length × diameter. Increases the cost in mass of a larger fuselage.
@export_range(0.001, 1000, 0.001, "or_greater", "suffix:kg/m²") var fuselage_mass_factor_kg_m2: float
## Positive structural mass per metre of exposed span. Longer wings add more mass.
@export_range(0.001, 1000, 0.001, "or_greater", "suffix:kg/m") var wing_mass_factor_kg_m: float

@export_group("Aerodynamic Model")
## Positive dimensionless equivalent skin friction. Parasite drag scales linearly with it.
@export_range(0.00001, 0.02, 0.00001, "or_greater") var equivalent_skin_friction_coefficient: float
## Span efficiency in (0, 1]. Higher values reduce induced drag at fixed lift.
@export_range(0.001, 1, 0.001) var span_efficiency_factor: float
## Positive multiplier for the fourth-power wave drag rise.
@export_range(0.001, 100, 0.001, "or_greater") var wave_drag_factor := 20.0
