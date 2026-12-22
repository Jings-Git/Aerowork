extends RefCounted

const NEWTONS_PER_KN := 1000.0


static func installation(wing: WingDefinition, engine: EngineDefinition, result: AircraftPerformanceResult) -> void:
	if not wing or not engine or engine.component_id.is_empty():
		result.fail(&"engine.missing_component")
		return
	if engine.interface_standard.is_empty() or engine.interface_standard != wing.engine_interface_standard:
		result.fail(&"engine.incompatible_interface")
		return
	if not result.intermediate_values.has(&"diameter_m"):
		return
	var mounts := wing.get_engine_mount_transforms(result.intermediate_values[&"diameter_m"])
	var count := mounts.size()
	var mount := wing.right_engine_mount_m
	if count != 2 or not mount.is_finite() or mount.x <= 0 or mount.x > wing.root_half_span_m:
		result.fail(&"engine.invalid_mounts")
		return
	if not is_finite(engine.nacelle_radius_m) or engine.nacelle_radius_m <= 0 or mount.x <= engine.nacelle_radius_m:
		result.fail(&"engine.invalid_nacelle_clearance")
		return
	if not is_finite(engine.thrust_kn) or engine.thrust_kn <= 0:
		result.fail(&"engine.invalid_rating")
		return
	var rating := count * engine.thrust_kn
	if not result.publish(&"engine.installation", {&"total_thrust_kn": rating},
			{&"engine_count": float(count), &"rated_thrust_n": rating * NEWTONS_PER_KN,
			&"right_engine_x_m": mounts[1].origin.x, &"nacelle_clearance_m": mount.x - engine.nacelle_radius_m},
			[&"geometry.dimensions"]):
		return
	var reference_flow_kg_h := engine.base_fuel_consumption_kg_per_hour
	if is_finite(reference_flow_kg_h) and reference_flow_kg_h > 0:
		result.publish(&"engine.reference_flow", {&"fuel_flow_kg_h": count * reference_flow_kg_h},
				{}, [&"engine.installation"])
	else:
		result.unavailable_metrics[&"fuel_flow_kg_h"] = &"engine.invalid_reference_flow"
		result.warnings.append(&"engine.invalid_reference_flow")


static func cruise(engine: EngineDefinition, result: AircraftPerformanceResult) -> void:
	if not result.has_metric(&"total_drag_n") or not result.has_metric(&"total_thrust_kn"):
		return
	# Equal thrust sharing in steady flight. A rating is not an altitude thrust map.
	var required := result.metrics[&"total_drag_n"]
	if required > result.intermediate_values[&"rated_thrust_n"]:
		result.warnings.append(&"engine.demand_exceeds_catalogue_rating")
	result.warnings.append(&"engine.cruise_feasibility_unknown")
	result.publish(&"engine.required_thrust", {
		&"required_cruise_thrust_n": required,
		&"required_thrust_per_engine_n": required / result.intermediate_values[&"engine_count"],
	}, {}, [&"aero.drag", &"engine.installation"])
	var tsfc := engine.cruise_tsfc_kg_per_n_s
	if not is_finite(tsfc) or tsfc <= 0:
		result.fail(&"engine.missing_or_invalid_tsfc")
		return
	# TSFC [kg/(N·s)] × aircraft thrust [N] already includes all engines.
	result.publish(&"engine.fuel_rate", {}, {
		&"cruise_tsfc_kg_per_n_s": tsfc, &"cruise_fuel_flow_kg_s": required * tsfc,
	}, [&"engine.required_thrust"])
