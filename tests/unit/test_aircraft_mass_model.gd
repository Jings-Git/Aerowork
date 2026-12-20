extends "res://tests/unit/performance_test_case.gd"


func exercise() -> bool:
	var result := AircraftPerformanceResult.new()
	result.intermediate_values = {&"engine_count": 2.0, &"length_m": 32.0, &"diameter_m": 3.2}
	result.metrics[&"exposed_wing_span_m"] = 21.8
	Service.Mass.empty(design.engine, model, result)
	Service.Mass.loaded(condition, result)
	near(result.intermediate_values.fuselage_mass_kg, 7987.2, "Shell")
	near(result.intermediate_values.wing_mass_kg, 4625, "Wing")
	near(result.metrics.installed_engine_mass_kg, 2200, "Two engines")
	near(result.metrics.empty_mass_kg, 21312.2, "Legacy mass budget")
	near(result.metrics.total_mass_kg, 33312.2, "Payload and fuel added once")
	near(result.metrics.weight_n, 326681.08613, "Gravity in N")
	condition.payload_mass_kg = 0
	near(calculate().metrics.total_mass_kg, 25312.2, "Zero payload")
	condition.fuel_mass_kg = 0
	near(calculate().metrics.total_mass_kg, 21312.2, "Zero fuel mass")
	condition.fuel_mass_kg = -1
	check(not calculate().has_metric(&"weight_n"), "Negative fuel")
	condition.fuel_mass_kg = 0
	model.fixed_mass_kg += 125
	near(calculate().metrics.empty_mass_kg, 21437.2, "Replaceable mass budget")
	model.wing_mass_factor_kg_m = INF
	check(not calculate().is_valid(), "Infinite mass factor")
	model.wing_mass_factor_kg_m = MODEL.wing_mass_factor_kg_m
	design.engine.mass_kg = -10
	check(not calculate().has_metric(&"empty_mass_kg"), "Negative engine mass")
	return true
