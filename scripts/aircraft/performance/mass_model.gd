extends RefCounted

const STANDARD_GRAVITY_M_S2 := 9.80665


static func empty(engine: EngineDefinition, model: AircraftPerformanceModelConfig,
		result: AircraftPerformanceResult) -> void:
	var inputs := result.intermediate_values
	if not inputs.has(&"length_m") or not inputs.has(&"engine_count"):
		return
	if not is_finite(engine.mass_kg) or engine.mass_kg <= 0:
		result.fail(&"mass.invalid_engine_mass")
		return
	if not is_finite(model.fixed_mass_kg) or model.fixed_mass_kg < 0 \
			or not is_finite(model.fuselage_mass_factor_kg_m2) or model.fuselage_mass_factor_kg_m2 <= 0 \
			or not is_finite(model.wing_mass_factor_kg_m) or model.wing_mass_factor_kg_m <= 0:
		result.fail(&"mass.invalid_budget")
		return
	# Legacy game budget. Fixed equipment excludes shell, wing and installed engines.
	var shell := model.fuselage_mass_factor_kg_m2 * inputs[&"length_m"] * inputs[&"diameter_m"]
	var wing := model.wing_mass_factor_kg_m * result.metrics[&"exposed_wing_span_m"]
	var engines := engine.mass_kg * inputs[&"engine_count"]
	result.publish(&"mass.empty", {
		&"estimated_structure_mass_kg": shell + wing, &"installed_engine_mass_kg": engines,
		&"empty_mass_kg": model.fixed_mass_kg + shell + wing + engines,
	}, {
		&"fuselage_mass_kg": shell, &"wing_mass_kg": wing, &"fixed_mass_kg": model.fixed_mass_kg,
	}, [&"geometry.dimensions", &"engine.installation"])


static func loaded(condition: AircraftFlightCondition, result: AircraftPerformanceResult) -> void:
	var payload := condition.payload_mass_kg
	var fuel := condition.fuel_mass_kg
	if not is_finite(payload) or payload < 0 or not is_finite(fuel) or fuel < 0:
		result.fail(&"mass.invalid_loading")
		return
	if not result.has_metric(&"empty_mass_kg"):
		return
	var total := result.metrics[&"empty_mass_kg"] + payload + fuel
	result.publish(&"mass.loaded", {
		&"payload_mass_kg": payload, &"fuel_mass_kg": fuel,
		&"total_mass_kg": total, &"weight_n": total * STANDARD_GRAVITY_M_S2,
	}, {}, [&"mass.empty"])
