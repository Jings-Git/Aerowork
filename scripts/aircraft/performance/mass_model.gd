extends RefCounted

const STANDARD_GRAVITY_M_S2 := 9.80665


static func empty(design: AircraftConfiguration, model: AircraftPerformanceModelConfig,
		result: AircraftPerformanceResult) -> void:
	var inputs := result.intermediate_values
	if not inputs.has(&"length_m") or not inputs.has(&"engine_count"):
		return
	var engine := design.engine
	if not is_finite(engine.mass_kg) or engine.mass_kg <= 0:
		result.fail(&"mass.invalid_engine_mass")
		return
	if not is_finite(model.fixed_mass_kg) or model.fixed_mass_kg < 0 \
			or not is_finite(model.fuselage_mass_factor_kg_m2) or model.fuselage_mass_factor_kg_m2 <= 0 \
			or not is_finite(model.wing_mass_factor_kg_m) or model.wing_mass_factor_kg_m <= 0:
		result.fail(&"mass.invalid_budget")
		return
	var body := design.fuselage
	var pair := design.wing
	if not body.material or not pair.material or not body.technology or not pair.technology \
			or body.technology.component_id != &"fuselage" or pair.technology.component_id != &"wing":
		result.fail(&"mass.invalid_component_selection")
		return
	for factor in [body.material.structural_mass_factor, body.technology.structural_mass_factor,
			pair.material.structural_mass_factor, pair.technology.structural_mass_factor]:
		if not is_finite(factor) or factor <= 0:
			result.fail(&"mass.invalid_structural_factor")
			return
	# Fixed equipment and engines are outside the structural budget.
	var base_shell := model.fuselage_mass_factor_kg_m2 * inputs[&"length_m"] * inputs[&"diameter_m"]
	var base_wing := model.wing_mass_factor_kg_m * result.metrics[&"exposed_wing_span_m"]
	var shell := base_shell * body.material.structural_mass_factor * body.technology.structural_mass_factor
	var wing := base_wing * pair.material.structural_mass_factor * pair.technology.structural_mass_factor
	if shell <= 0 or wing <= 0:
		result.fail(&"mass.invalid_structural_mass")
		return
	var engines := engine.mass_kg * inputs[&"engine_count"]
	result.publish(&"mass.empty", {
		&"estimated_structure_mass_kg": shell + wing, &"installed_engine_mass_kg": engines,
		&"empty_mass_kg": model.fixed_mass_kg + shell + wing + engines,
	}, {
		&"base_fuselage_mass_kg": base_shell, &"base_wing_mass_kg": base_wing,
		&"fuselage_material_mass_factor": body.material.structural_mass_factor,
		&"fuselage_technology_mass_factor": body.technology.structural_mass_factor,
		&"wing_material_mass_factor": pair.material.structural_mass_factor,
		&"wing_technology_mass_factor": pair.technology.structural_mass_factor,
		&"fuselage_mass_kg": shell, &"wing_mass_kg": wing, &"fixed_mass_kg": model.fixed_mass_kg,
	}, [&"geometry.dimensions", &"engine.installation"], {
		"name": "Empty mass", "formula": "fixed + sum(base mass × material × technology) + engine count × engine mass",
		"inputs": {"length_m": inputs.length_m, "diameter_m": inputs.diameter_m,
				"exposed_wing_span_m": result.metrics.exposed_wing_span_m,
				"fuselage_mass_factor_kg_m2": model.fuselage_mass_factor_kg_m2,
				"wing_mass_factor_kg_m": model.wing_mass_factor_kg_m,
				"engine_count": inputs.engine_count, "engine_mass_kg": engine.mass_kg},
		"sources": {"model": model.model_id, "fuselage_material": body.material.material_id,
				"fuselage_technology": body.technology.technology_id, "wing_material": pair.material.material_id,
				"wing_technology": pair.technology.technology_id, "engine": engine.component_id},
		"warnings": [],
	} if result.capture_steps else {})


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
