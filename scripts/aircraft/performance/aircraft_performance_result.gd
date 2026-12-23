class_name AircraftPerformanceResult
extends RefCounted
## Per-call values. Only metrics are candidates for explicit prediction storage.
## Missing keys mean unknown. Diagnostics are language-independent domain IDs.

var metrics: Dictionary[StringName, float] = {}
var intermediate_values: Dictionary[StringName, float] = {}
var unavailable_metrics: Dictionary[StringName, StringName] = {
	&"operating_empty_mass_kg": &"mass.incomplete_equipment_breakdown",
	&"available_cruise_thrust_n": &"engine.no_thrust_map",
	&"thrust_margin_n": &"engine.no_thrust_map",
	&"stall_speed_m_s": &"aero.no_maximum_lift_coefficient",
	&"range_km": &"fuel.no_mission_model",
	&"block_fuel_kg": &"fuel.no_mission_model",
}
var warnings: Array[StringName] = []
var errors: Array[StringName] = []
var capture_steps := false
var steps: Array[Dictionary] = []


func is_valid() -> bool:
	return errors.is_empty()


func has_metric(key: StringName) -> bool:
	return metrics.has(key)


func get_metric(key: StringName) -> Variant:
	return metrics.get(key)


func fail(reason: StringName) -> void:
	if not errors.has(reason):
		errors.append(reason)


## Publish a complete step only after checking its outputs. The optional snapshot
## contains scalar data only and never runs a formula a second time.
func publish(id: StringName, values: Dictionary[StringName, float],
		parts: Dictionary[StringName, float] = {}, depends_on: Array[StringName] = [],
		details: Dictionary = {}) -> bool:
	for group in [values, parts]:
		for key in group:
			if not is_finite(group[key]):
				fail(&"performance.non_finite_result")
				unavailable_metrics[key] = &"performance.non_finite_result"
				return false
	metrics.merge(values)
	intermediate_values.merge(parts)
	if capture_steps:
		var step := {"id": id, "depends_on": depends_on.duplicate(), "outputs": values.merged(parts)}
		if not details.is_empty():
			step.merge(details)
			step["validated"] = true
			step["category"] = String(id).get_slice(".", 0)
			var units := {}
			for key in step.outputs:
				units[key] = "kg" if key.ends_with("_kg") else ("N" if key.ends_with("_n") else "1")
			step["units"] = units
		steps.append(step)
	return true
