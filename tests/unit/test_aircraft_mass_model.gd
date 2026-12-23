extends "res://tests/unit/performance_test_case.gd"


func exercise() -> bool:
	var result := AircraftPerformanceResult.new()
	result.intermediate_values = {&"engine_count": 2.0, &"length_m": 32.0, &"diameter_m": 3.2}
	result.metrics[&"exposed_wing_span_m"] = 21.8
	Service.Mass.empty(design, model, result)
	Service.Mass.loaded(condition, result)
	near(result.intermediate_values.fuselage_mass_kg, 7987.2, "Shell")
	near(result.intermediate_values.wing_mass_kg, 4625, "Wing")
	near(result.metrics.installed_engine_mass_kg, 2200, "Two engines")
	near(result.metrics.empty_mass_kg, 21312.2, "Legacy mass budget")
	near(result.metrics.total_mass_kg, 33312.2, "Payload and fuel added once")
	near(result.metrics.weight_n, 326681.08613, "Gravity in N")
	var baseline := calculate()
	design.fuselage.material.structural_mass_factor = 0.8
	var lighter := calculate()
	near(lighter.intermediate_values.fuselage_mass_kg, 6389.76, "Carbon fuselage")
	near(lighter.intermediate_values.wing_mass_kg, 4625, "Wing unaffected")
	near(lighter.metrics.empty_mass_kg, 19714.76, "Only shell mass changes")
	near(lighter.metrics.wave_drag_n, baseline.metrics.wave_drag_n, "Material leaves wave drag unchanged")
	near(lighter.metrics.parasite_drag_n, baseline.metrics.parasite_drag_n, "Material leaves skin drag unchanged")
	check(lighter.metrics.induced_drag_n < baseline.metrics.induced_drag_n
			and lighter.metrics.cruise_fuel_flow_kg_h < baseline.metrics.cruise_fuel_flow_kg_h,
			"Lower lift demand reduces fuel flow")
	design.wing.material.structural_mass_factor = 0.8
	design.wing.technology.structural_mass_factor = 1.1
	design.fuselage.technology.structural_mass_factor = 0.9
	var combined := Service.calculate_design(design, model, true)
	near(combined.intermediate_values.wing_mass_kg, 4070, "Wing combines independent factors")
	near(combined.intermediate_values.fuselage_mass_kg, 5750.784, "Shell combines independent factors")
	near(combined.intermediate_values.base_wing_mass_kg, 4625, "Unmodified wing budget recorded")
	near(combined.metrics.empty_mass_kg, 18520.784, "Engines and fixed equipment excluded")
	for invalid in [0.0, -1.0, NAN, INF]:
		design.wing.technology.structural_mass_factor = invalid
		check(not calculate().has_metric(&"empty_mass_kg"), "Invalid technology factor")
		design.wing.technology.structural_mass_factor = 1.0
		design.fuselage.material.structural_mass_factor = invalid
		check(not calculate().has_metric(&"cruise_fuel_flow_kg_h"), "Invalid material factor")
		design.fuselage.material.structural_mass_factor = 1.0
	design.wing.material = null
	check(not calculate().is_valid(), "Missing material")
	design = VARIANT.create_configuration()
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
