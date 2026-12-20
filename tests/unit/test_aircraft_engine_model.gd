extends "res://tests/unit/performance_test_case.gd"


func exercise() -> bool:
	var result := AircraftPerformanceResult.new()
	result.intermediate_values[&"diameter_m"] = 3.2
	Service.EngineModel.installation(design.wing, design.engine, result)
	result.metrics[&"total_drag_n"] = 10000
	Service.EngineModel.cruise(design.engine, result)
	near(result.metrics.total_thrust_kn, 130, "Twin catalogue rating in kN")
	near(result.intermediate_values.rated_thrust_n, 130000, "Rating in N")
	near(result.metrics.required_thrust_per_engine_n, 5000, "Equal thrust sharing")
	near(result.metrics.fuel_flow_kg_h, 1400, "Catalogue flow")
	var base := calculate()
	design.engine.thrust_kn = 72
	near(calculate().metrics.cruise_fuel_flow_kg_h, base.metrics.cruise_fuel_flow_kg_h, "Rating alone does not drive consumption")
	design.engine.thrust_kn = 1
	check(calculate().warnings.has(&"engine.demand_exceeds_catalogue_rating"), "Rating exceeded")
	design.engine = preload("res://data/components/engines/awe_72.tres").duplicate(true)
	var other := calculate()
	near(other.metrics.total_thrust_kn, 144, "AWE-72 rating")
	near(other.metrics.fuel_flow_kg_h, 1540, "AWE-72 legacy flow")
	near(other.metrics.empty_mass_kg, 21612.2, "Engine mass counted once per mount")
	design.engine.interface_standard = &"unsupported"
	check(not calculate().is_valid(), "Mismatched engine interface")
	design.engine = VARIANT.engine.duplicate(true)
	design.engine.nacelle_radius_m = 2.3
	check(calculate().errors.has(&"engine.invalid_nacelle_clearance"), "Nacelle intersects fuselage")
	design.engine = VARIANT.engine.duplicate(true)
	design.wing.right_engine_mount_m.x = 0
	check(not calculate().is_valid(), "Invalid mount at fuselage wall")
	design.wing = VARIANT.wing.duplicate(true)
	design.engine = null
	check(not calculate().has_metric(&"required_cruise_thrust_n"), "Missing engine")
	return true
