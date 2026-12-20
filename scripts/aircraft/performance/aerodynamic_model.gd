extends RefCounted
## Clean, steady level flight. No stall, compressibility or thrust feasibility model.


static func calculate(condition: AircraftFlightCondition, model: AircraftPerformanceModelConfig,
		result: AircraftPerformanceResult) -> void:
	var rho := condition.air_density_kg_m3
	var speed := condition.true_airspeed_m_s
	if not is_finite(rho) or rho <= 0:
		result.fail(&"aero.invalid_air_density")
		return
	if not is_finite(speed) or speed <= 0:
		result.fail(&"aero.invalid_airspeed")
		return
	var q := 0.5 * rho * speed ** 2
	if not is_finite(q) or q <= 0:
		result.fail(&"aero.invalid_dynamic_pressure")
		return
	result.publish(&"aero.dynamic_pressure", {&"dynamic_pressure_pa": q},
			{&"true_airspeed_m_s": speed, &"air_density_kg_m3": rho})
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
	# Equivalent friction × wetted area. No extra frontal drag or unmodeled parts.
	var fuselage := q * friction * values[&"fuselage_wetted_area_m2"]
	var wing := q * friction * values[&"wing_wetted_area_m2"]
	var parasite := fuselage + wing
	var induced_coefficient := lift_coefficient ** 2 / (PI * efficiency * values[&"aspect_ratio"])
	var induced := q_area * induced_coefficient
	var drag := parasite + induced
	if not is_finite(drag) or drag <= 0:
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
		&"fuselage_parasite_drag_n": fuselage, &"wing_parasite_drag_n": wing,
		&"fuselage_parasite_drag_coefficient": fuselage / q_area,
		&"wing_parasite_drag_coefficient": wing / q_area,
		&"span_efficiency_factor": efficiency, &"equivalent_skin_friction_coefficient": friction,
	}, [&"aero.lift", &"geometry.dimensions", &"geometry.planform"])
