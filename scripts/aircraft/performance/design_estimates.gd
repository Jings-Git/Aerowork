extends RefCounted
## Only the designer synchronizes these predictions with its isolated editable draft.

const CONDITION = preload("res://data/aircraft/performance/conditions/aw_r_reference_cruise.tres")
const MODEL = preload("res://data/aircraft/performance/aw_r_performance_model.tres")


static func update(config: AircraftConfiguration) -> void:
	var result := AircraftPerformanceService.calculate(config, CONDITION, MODEL)
	var predicted := config.performance.predicted
	for key in [&"empty_mass_kg", &"total_thrust_kn", &"fuel_flow_kg_h", &"cruise_fuel_flow_kg_h"]:
		if result.has_metric(key):
			predicted[key] = result.metrics[key]
		else:
			predicted.erase(key)
