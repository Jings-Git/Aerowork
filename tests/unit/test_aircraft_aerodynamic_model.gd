extends "res://tests/unit/performance_test_case.gd"


func exercise() -> bool:
	var standard := calculate()
	var tech := design.wing.technology
	tech.wave_drag_onset_mach = 0.8
	var advanced := calculate()
	near(advanced.metrics.wave_drag_coefficient, 0.000125, "Half the excess Mach gives 1/16 wave coefficient")
	near(advanced.metrics.cruise_fuel_flow_kg_h, 1180.8584145, "Supercritical wing cruise")
	near(advanced.metrics.induced_drag_n, standard.metrics.induced_drag_n, "Onset preserves induced drag")
	near(advanced.metrics.parasite_drag_n, standard.metrics.parasite_drag_n, "No second drag discount")
	model.wave_drag_factor = 10
	near(calculate().metrics.wave_drag_n, advanced.metrics.wave_drag_n / 2, "Wave multiplier isolated")
	model.wave_drag_factor = 20
	for onset in [0.75, 0.8]:
		tech.wave_drag_onset_mach = onset
		for offset in [-0.01, 0.0, 0.01]:
			condition.cruise_mach = onset + offset
			near(calculate().metrics.wave_drag_coefficient, 0.0000002 if offset > 0 else 0, "Wave threshold")
	condition.cruise_mach = 0.85
	tech.parasite_drag_factor = 0.9
	design.fuselage.technology.parasite_drag_factor = 1.1
	var tuned := calculate()
	near(tuned.metrics.parasite_drag_n, advanced.intermediate_values.fuselage_parasite_drag_n * 1.1
			+ advanced.intermediate_values.wing_parasite_drag_n * 0.9, "Independent parasite corrections")
	near(tuned.metrics.wave_drag_n, advanced.metrics.wave_drag_n, "Separate wave term")
	for invalid in [0.0, -1.0, NAN, INF]:
		tech.parasite_drag_factor = invalid
		check(not calculate().has_metric(&"total_drag_n"), "Invalid drag correction")
		tech.parasite_drag_factor = 1.0
		model.wave_drag_factor = invalid
		check(not calculate().has_metric(&"wave_drag_n"), "Invalid wave multiplier")
		model.wave_drag_factor = 20
		tech.wave_drag_onset_mach = invalid
		check(not calculate().has_metric(&"cruise_fuel_flow_kg_h"), "Invalid wave onset")
		tech.wave_drag_onset_mach = 0.75
	tech.wave_drag_onset_mach = 1.01
	check(not calculate().is_valid(), "Out-of-range wing threshold")
	design = VARIANT.create_configuration()
	var result := AircraftPerformanceResult.new()
	result.metrics = {&"weight_n": 100000.0, &"wing_area_m2": 40.0, &"aspect_ratio": 10.0,
			&"wing_wetted_area_m2": 70.0, &"fuselage_wetted_area_m2": 130.0}
	condition.use_explicit_inputs = true
	condition.air_density_kg_m3 = 1
	condition.true_airspeed_m_s = 100
	Service.Atmosphere.calculate(condition, result)
	Service.FlightSpeed.calculate(condition, result)
	Service.Aero.calculate(design, model, result)
	near(result.metrics.dynamic_pressure_pa, 5000, "Dynamic pressure in Pa")
	near(result.metrics.lift_coefficient, 0.5, "Required lift")
	near(result.metrics.parasite_drag_n, 3000, "Equivalent friction")
	near(result.metrics.induced_drag_n, 1989.436788649, "Finite wing")
	# Preserve the original direct-input reference point.
	condition.air_density_kg_m3 = 0.4
	condition.true_airspeed_m_s = 200
	var base := calculate().metrics
	near(base.wave_drag_n, 0, "Explicit mode uses speed / 340")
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
