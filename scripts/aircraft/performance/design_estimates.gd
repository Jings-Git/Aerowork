extends RefCounted
## Compatibility boundary for the designer's three persisted predictions.

const MODEL = preload("res://data/aircraft/performance/aw_r_performance_model.tres")


static func update(config: AircraftConfiguration) -> void:
	var result := AircraftPerformanceService.calculate_design(config, MODEL)
	var predicted := config.performance.predicted
	for key in [&"empty_mass_kg", &"total_thrust_kn", &"fuel_flow_kg_h"]:
		if result.has_metric(key):
			predicted[key] = result.metrics[key]
		else:
			predicted.erase(key)
