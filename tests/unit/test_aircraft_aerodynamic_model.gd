extends "res://tests/unit/performance_test_case.gd"


func exercise() -> bool:
	var result := AircraftPerformanceResult.new()
	result.metrics = {&"weight_n": 100000.0, &"wing_area_m2": 40.0, &"aspect_ratio": 10.0,
			&"wing_wetted_area_m2": 70.0, &"fuselage_wetted_area_m2": 130.0}
	condition.use_explicit_inputs = true
	condition.air_density_kg_m3 = 1
	condition.true_airspeed_m_s = 100
	Service.Atmosphere.calculate(condition, result)
	Service.FlightSpeed.calculate(condition, result)
	Service.Aero.calculate(model, result)
	near(result.metrics.dynamic_pressure_pa, 5000, "Dynamic pressure in Pa")
	near(result.metrics.lift_coefficient, 0.5, "Required lift")
	near(result.metrics.parasite_drag_n, 3000, "Equivalent friction")
	near(result.metrics.induced_drag_n, 1989.436788649, "Finite wing")
	# Preserve the original direct-input reference point.
	condition.air_density_kg_m3 = 0.4
	condition.true_airspeed_m_s = 200
	var base := calculate().metrics
	near(base.lift_coefficient, 0.476422621876, "Reference CL")
	near(base.total_drag_coefficient, 0.02614705418, "Reference CD")
	near(base.lift_to_drag_ratio, 18.22089091, "Reference L/D")
	near(base.induced_drag_n, base.weight_n ** 2 / (PI * 0.8 * 8000 * 625), "Independent induced force check")
	condition.true_airspeed_m_s *= 0.5
	var slower := calculate().metrics
	near(slower.parasite_drag_n, base.parasite_drag_n / 4, "Half speed quarters parasite drag")
	near(slower.induced_drag_n, base.induced_drag_n * 4, "Half speed quadruples induced drag")
	condition.true_airspeed_m_s = 200
	condition.air_density_kg_m3 *= 2
	near(calculate().metrics.dynamic_pressure_pa, 16000, "Double density")
	condition.air_density_kg_m3 = 0.4
	model.span_efficiency_factor = 1
	near(calculate().metrics.induced_drag_n, base.induced_drag_n * 0.8, "Efficiency upper bound")
	model.span_efficiency_factor = 0.8
	model.equivalent_skin_friction_coefficient *= 2
	near(calculate().metrics.parasite_drag_n, base.parasite_drag_n * 2, "Friction slope")
	for value in [0.0, -1.0, NAN, INF]:
		condition.true_airspeed_m_s = value
		check(not calculate().has_metric(&"total_drag_n"), "Invalid speed %s" % value)
		condition.true_airspeed_m_s = 200
		condition.air_density_kg_m3 = value
		check(not calculate().is_valid(), "Invalid density %s" % value)
		condition.air_density_kg_m3 = 0.4
		model.span_efficiency_factor = value
		check(not calculate().is_valid(), "Invalid efficiency %s" % value)
		model.span_efficiency_factor = 0.8
	model.span_efficiency_factor = 1.01
	check(not calculate().is_valid(), "Super-ideal efficiency")
	return true
