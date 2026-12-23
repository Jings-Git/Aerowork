extends RefCounted
## Clean, steady level flight. Simplified wave drag. No stall or thrust feasibility model.


static func calculate(design: AircraftConfiguration, model: AircraftPerformanceModelConfig,
		result: AircraftPerformanceResult) -> void:
	if not result.has_metric(&"air_density_kg_m3") or not result.has_metric(&"true_airspeed_m_s"):
		return
	var rho := result.metrics[&"air_density_kg_m3"]
	var speed := result.metrics[&"true_airspeed_m_s"]
	var q := 0.5 * rho * speed ** 2
	if not is_finite(q) or q <= 0:
		result.fail(&"aero.invalid_dynamic_pressure")
		return
	result.publish(&"aero.dynamic_pressure", {&"dynamic_pressure_pa": q},
			{}, [&"atmosphere.density", &"speed.true_airspeed"])
	var values := result.metrics
	if not values.has(&"wing_area_m2") or not values.has(&"weight_n"):
		return
	var q_area := q * values[&"wing_area_m2"]
	if not is_finite(q_area) or q_area <= 0:
		result.fail(&"aero.invalid_reference_force")
		return
	# Lift = weight. All coefficients use the same gross wing area.
	var lift_coefficient := values[&"weight_n"] / q_area
	if not result.publish(&"aero.lift", {&"lift_coefficient": lift_coefficient},
			{&"reference_force_n": q_area}, [&"aero.dynamic_pressure", &"geometry.planform", &"mass.loaded"]):
		return
	var friction := model.equivalent_skin_friction_coefficient
	var efficiency := model.span_efficiency_factor
	if not is_finite(friction) or friction <= 0:
		result.fail(&"aero.invalid_skin_friction")
		return
	if not is_finite(efficiency) or efficiency <= 0 or efficiency > 1:
		result.fail(&"aero.invalid_span_efficiency")
		return
	var body_tech := design.fuselage.technology
	var wing_tech := design.wing.technology
	if not _wave_drag(wing_tech, model, q_area, result):
		return
	var body_factor := body_tech.parasite_drag_factor
	var wing_factor := wing_tech.parasite_drag_factor
	if not is_finite(body_factor) or body_factor <= 0 or not is_finite(wing_factor) or wing_factor <= 0:
		result.fail(&"aero.invalid_parasite_drag_factor")
		return
	var base_fuselage := q * friction * values[&"fuselage_wetted_area_m2"]
	var base_wing := q * friction * values[&"wing_wetted_area_m2"]
	var fuselage := base_fuselage * body_factor
	var wing := base_wing * wing_factor
	var parasite := fuselage + wing
	var induced_coefficient := lift_coefficient ** 2 / (PI * efficiency * values[&"aspect_ratio"])
	var induced := q_area * induced_coefficient
	var drag := parasite + induced + values[&"wave_drag_n"]
	if not is_finite(drag) or drag <= 0 or fuselage <= 0 or wing <= 0:
		result.fail(&"aero.invalid_drag")
		return
	result.warnings.append(&"aero.incomplete_parasite_drag")
	result.publish(&"aero.drag", {
		&"parasite_drag_coefficient": parasite / q_area,
		&"induced_drag_coefficient": induced_coefficient,
		&"total_drag_coefficient": drag / q_area,
		&"parasite_drag_n": parasite, &"induced_drag_n": induced,
		&"total_drag_n": drag, &"lift_to_drag_ratio": values[&"weight_n"] / drag,
	}, {
		&"base_fuselage_parasite_drag_n": base_fuselage, &"base_wing_parasite_drag_n": base_wing,
		&"fuselage_parasite_drag_factor": body_factor, &"wing_parasite_drag_factor": wing_factor,
		&"fuselage_parasite_drag_n": fuselage, &"wing_parasite_drag_n": wing,
		&"fuselage_parasite_drag_coefficient": fuselage / q_area,
		&"wing_parasite_drag_coefficient": wing / q_area,
		&"span_efficiency_factor": efficiency, &"equivalent_skin_friction_coefficient": friction,
	}, [&"aero.lift", &"geometry.dimensions", &"geometry.planform", &"aero.wave_drag"], {
		"name": "Total drag", "formula": "sum(q × Cfe × wetted area × technology) + qS × CL²/(πeAR) + wave drag",
		"inputs": {"dynamic_pressure_pa": q, "reference_force_n": q_area, "lift_coefficient": lift_coefficient,
				"aspect_ratio": values.aspect_ratio, "fuselage_wetted_area_m2": values.fuselage_wetted_area_m2,
				"wing_wetted_area_m2": values.wing_wetted_area_m2, "wave_drag_n": values.wave_drag_n},
		"sources": {"model": model.model_id, "fuselage_technology": body_tech.technology_id,
				"wing_technology": wing_tech.technology_id},
		"warnings": [&"aero.incomplete_parasite_drag"],
	} if result.capture_steps else {})


static func _wave_drag(technology: ComponentTechnologyDefinition, model: AircraftPerformanceModelConfig,
		reference_force_n: float, result: AircraftPerformanceResult) -> bool:
	var onset := technology.wave_drag_onset_mach
	var factor := model.wave_drag_factor
	if not is_finite(onset) or onset <= 0 or onset > 1:
		result.fail(&"aero.invalid_wave_drag_onset")
		return false
	if not is_finite(factor) or factor <= 0:
		result.fail(&"aero.invalid_wave_drag_factor")
		return false
	var excess := maxf(0.0, result.metrics[&"mach_number"] - onset)
	var coefficient := factor * excess ** 4
	return result.publish(&"aero.wave_drag", {
		&"wave_drag_coefficient": coefficient, &"wave_drag_n": reference_force_n * coefficient,
	}, {
		&"wave_drag_onset_mach": onset, &"wave_drag_factor": factor, &"excess_mach": excess,
	}, [&"speed.true_airspeed", &"aero.lift"], {
		"name": "Wing wave drag", "formula": "qS × factor × max(0, Mach − onset)⁴",
		"inputs": {"mach_number": result.metrics.mach_number, "reference_force_n": reference_force_n,
				"wave_drag_onset_mach": onset, "wave_drag_factor": factor},
		"sources": {"model": model.model_id, "wing_technology": technology.technology_id},
		"warnings": [&"speed.fixed_reference_no_compressibility"],
	} if result.capture_steps else {})
