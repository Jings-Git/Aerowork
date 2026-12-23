extends "res://tests/unit/performance_test_case.gd"

const Estimates = preload("res://scripts/aircraft/performance/design_estimates.gd")


func exercise() -> bool:
	var presets := [VARIANT, VARIANT.platform, VARIANT.fuselage, VARIANT.wing, VARIANT.engine,
			preload("res://data/components/engines/awe_72.tres"), MODEL, CONDITION]
	var hashes := {}
	for preset in presets:
		hashes[preset.resource_path] = FileAccess.get_sha256(preset.resource_path)
	design.performance.predicted[&"existing"] = 12
	design.performance.measured[&"sample"] = 10
	design.performance.declared[&"sample"] = 11
	design.performance.declared_estimated_metrics.append(&"sample")
	var catalogue := var_to_bytes_with_objects(presets)
	var inputs := var_to_bytes_with_objects([design, model, condition])
	var result := calculate()
	check(result.is_valid() and result.steps.is_empty(), "Valid default, steps disabled")
	check(result.warnings.has(&"aero.incomplete_parasite_drag") and
			result.warnings.has(&"engine.cruise_feasibility_unknown"), "Model limitations explicit")
	for key in Service.DESIGN_METRICS + Service.CRUISE_METRICS:
		check(result.has_metric(key) and not result.unavailable_metrics.has(key), "Available %s" % key)
	for key in result.unavailable_metrics:
		check(result.get_metric(key) == null, "No placeholder for %s" % key)
	var v := result.metrics
	near(v.parasite_drag_n, 18698.368145817, "AW-R90 parasite force")
	near(v.induced_drag_n, 4285.878446323, "AW-R90 induced force")
	near(v.wave_drag_coefficient, 0.002, "AW-R90 wave coefficient")
	near(v.wave_drag_n, 2717.43947347, "AW-R90 wave force")
	near(v.required_cruise_thrust_n, 25701.68606561, "AW-R90 required force")
	near(v.cruise_fuel_flow_kg_h, 1310.78598935, "AW-R90 hourly cruise demand")
	near(v.cruise_fuel_kg_km, 1.259886571844, "AW-R90 kg/km")
	near(v.cruise_fuel_kg_seat_km, 0.013998739687, "AW-R90 kg/seat-km")
	var traced := Service.calculate(design, condition, model, true)
	check(traced.metrics == v and traced.intermediate_values == result.intermediate_values
			and traced.warnings == result.warnings and traced.errors == result.errors
			and traced.unavailable_metrics == result.unavailable_metrics, "Step capture preserves results")
	var seen := []
	var outputs := {}
	for step in traced.steps:
		check(not seen.has(step.id)
				and step.depends_on.all(func(id): return seen.has(id)), "Ordered dependencies %s" % step.id)
		if step.id in [&"mass.empty", &"aero.drag", &"aero.wave_drag"]:
			check(step.validated and not step.formula.is_empty() and step.units.size() == step.outputs.size()
					and step.sources.wing_technology == design.wing.technology.technology_id,
					"Step metadata and isolated sources %s" % step.id)
		if step.id == &"aero.wave_drag":
			check(step.units.wave_drag_n == "N" and step.inputs.mach_number == v.mach_number,
					"Wave input and output units")
			check(step.outputs.wave_drag_onset_mach == 0.75 and step.outputs.wave_drag_factor == 20.0
					and step.outputs.wave_drag_n == v.wave_drag_n, "Trace captures wave parameters and force")
		if step.id == &"aero.drag":
			check(&"aero.wave_drag" in step.depends_on, "Total drag depends on wave drag")
		seen.append(step.id)
		outputs.merge(step.outputs)
	check(&"aero.wave_drag" in seen and &"aero.drag" in seen, "Wave drag included in trace")
	check(outputs == v.merged(result.intermediate_values), "Captured values match actual outputs")
	traced.metrics.clear()
	traced.steps[0].outputs.clear()
	check(calculate().metrics == v and not v.is_empty(), "Independent deterministic results")
	var summary := Service.calculate_design(design, model)
	check(summary.is_valid() and summary.unavailable_metrics.has(&"cruise_fuel_flow_kg_h")
			and summary.metrics.fuel_flow_kg_h == 1400, "No implicit cruise condition")
	check(not inputs.is_empty() and inputs == var_to_bytes_with_objects([design, model, condition]),
			"Input resources and all performance records unchanged")
	check(_round_trip(result), "Saved tuning inputs reproduce reference cruise")

	condition.payload_mass_kg += 1000
	check(calculate().metrics.induced_drag_n > v.induced_drag_n, "Payload increases induced drag")
	condition.payload_mass_kg -= 1000
	condition.fuel_mass_kg += 500
	near(calculate().metrics.total_mass_kg, 33812.2, "Fuel contributes to lift demand")
	condition.fuel_mass_kg -= 500
	model.fixed_mass_kg += 100
	near(calculate().metrics.empty_mass_kg, 21412.2, "Isolated model override")
	check(Service.calculate(design, CONDITION, MODEL).metrics == v, "Reference resources still reproduce baseline")
	check(not Service.calculate(null, condition, model).is_valid(), "Missing design")
	check(not Service.calculate(design, null, model).is_valid(), "Missing condition")
	check(not Service.calculate(design, condition, null).is_valid(), "Missing model")
	condition.cruise_mach = 1e300
	var extreme := calculate()
	check(not extreme.is_valid() and not extreme.has_metric(&"total_drag_n"), "Reject arithmetic overflow")

	Estimates.update(design)
	check(design.performance.predicted.size() == 5 and design.performance.predicted.cruise_fuel_flow_kg_h == v.cruise_fuel_flow_kg_h and design.performance.predicted.existing == 12
			and design.performance.measured.sample == 10 and design.performance.declared.sample == 11
			and design.performance.declared_estimated_metrics.has(&"sample"), "Adapter updates catalogue and cruise predictions only")
	design.engine.mass_kg = -1
	Estimates.update(design)
	check(not design.performance.predicted.has(&"empty_mass_kg"), "Invalid mass clears stale prediction")
	check(not catalogue.is_empty() and catalogue == var_to_bytes_with_objects(presets), "Shared catalogue unchanged")
	for path in hashes:
		check(not hashes[path].is_empty() and FileAccess.get_sha256(path) == hashes[path], "File unchanged %s" % path)
	return true


func _round_trip(reference: AircraftPerformanceResult) -> bool:
	var prefix := "user://aw_performance_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var restored: Array[Resource] = []
	for source: Resource in [design, model, condition]:
		var path := prefix + "_%d.tres" % restored.size()
		var status := ResourceSaver.save(source, path)
		var exists := FileAccess.file_exists(path)
		check(status == OK and exists, "Write temporary resource %s" % path)
		if not exists:
			return false
		var copy := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP)
		check(DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK, "Remove %s" % path)
		if not copy or copy == source or copy.get_script() != source.get_script():
			return false
		restored.append(copy)
	var draft := restored[0] as AircraftConfiguration
	var tuning := restored[1] as AircraftPerformanceModelConfig
	var point := restored[2] as AircraftFlightCondition
	check(draft.engine != design.engine and draft.wing != design.wing and draft.fuselage != design.fuselage
			and draft.platform != design.platform and draft.performance != design.performance, "Restored components isolated")
	check(draft.performance.predicted == design.performance.predicted
			and draft.performance.measured == design.performance.measured
			and draft.performance.declared == design.performance.declared
			and draft.performance.declared_estimated_metrics == design.performance.declared_estimated_metrics,
			"All performance records restored")
	check(tuning.model_id == model.model_id and tuning.model_version == model.model_version, "Tuning identity")
	var actual := Service.calculate(draft, point, tuning)
	if not actual.is_valid():
		return false
	for key in reference.metrics:
		near(actual.metrics[key], reference.metrics[key], "Restored %s" % key)
	return true
