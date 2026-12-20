extends "res://tests/unit/performance_test_case.gd"


func exercise() -> bool:
	var result := AircraftPerformanceResult.new()
	result.intermediate_values[&"diameter_m"] = 3.2
	Service.EngineModel.installation(design.wing, design.engine, result)
	result.metrics[&"total_drag_n"] = 10000
	result.metrics[&"seat_count"] = 100
	var point := AircraftFlightCondition.new()
	point.use_explicit_inputs = true
	point.true_airspeed_m_s = 100
	Service.FlightSpeed.calculate(point, result)
	design.engine.cruise_tsfc_kg_per_n_s = 0.05 / 3600
	Service.EngineModel.cruise(design.engine, result)
	Service.Fuel.calculate(result)
	near(result.metrics.cruise_fuel_flow_kg_h, 500, "Total thrust × TSFC without double counting")
	near(result.metrics.true_airspeed_km_h, 360, "m/s to km/h")
	near(result.metrics.cruise_fuel_kg_km, 1.388888889, "Still-air consumption")
	near(result.metrics.cruise_fuel_kg_seat_km, 0.013888889, "Available seat-km")
	var base := calculate()
	design.engine.cruise_tsfc_kg_per_n_s *= 2
	near(calculate().metrics.cruise_fuel_flow_kg_h, base.metrics.cruise_fuel_flow_kg_h * 2, "TSFC slope")
	design.engine.cruise_tsfc_kg_per_n_s = 0
	var missing := calculate()
	check(not missing.is_valid() and missing.has_metric(&"required_cruise_thrust_n")
			and not missing.has_metric(&"cruise_fuel_flow_kg_h"), "Legacy TSFC absent")
	design.engine = VARIANT.engine.duplicate(true)
	design.fuselage.seats_per_row = 0
	var cargo := calculate()
	check(cargo.is_valid() and cargo.has_metric(&"cruise_fuel_kg_km")
			and not cargo.has_metric(&"cruise_fuel_kg_seat_km"), "No seats preserves distance metrics")
	design.fuselage.seats_per_row = 5
	design.fuselage.seat_pitch_m = 0
	check(calculate().unavailable_metrics.has(&"seat_count"), "Bad pitch has no seat estimate")
	return true
