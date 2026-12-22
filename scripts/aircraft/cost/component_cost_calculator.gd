extends RefCounted
## Per-line arithmetic. The caller resolves component selections and billable quantity.


static func purchase(item: ComponentCostModel, unit_price: int, line: ComponentCostResult) -> void:
	# Installation belongs on a separate assembly row. Reject ambiguous price overrides.
	if unit_price < 0 or item.base_cost_credits != 0 or item.base_standard_work_hours != 0.0 \
			or not item.scaling_parameters.is_empty():
		line.errors.append(&"cost.invalid_purchase")
		return
	line.estimated_cost_credits = float(unit_price) * line.quantity
	line.standard_work_hours = 0.0


static func manufacture(item: ComponentCostModel, metrics: Dictionary[StringName, float],
		line: ComponentCostResult, material: AircraftMaterialDefinition = null,
		technology: ComponentTechnologyDefinition = null) -> void:
	if item.base_cost_credits < 0 or not is_finite(item.base_standard_work_hours) \
			or item.base_standard_work_hours < 0.0:
		line.errors.append(&"cost.invalid_baseline")
		return
	if not _scale(item, metrics, line):
		return
	var cost_factor := line.geometry_cost_factor
	var hour_factor := line.geometry_work_hour_factor
	if item.cost_type == ComponentCostModel.CostType.MANUFACTURED:
		if not material or material.material_id.is_empty() or not _positive(material.cost_factor) \
				or not _positive(material.work_hour_factor):
			line.errors.append(&"cost.invalid_material")
			return
		if not technology or technology.technology_id.is_empty() or technology.component_id != item.component_id \
				or not _positive(technology.cost_factor) or not _positive(technology.work_hour_factor):
			line.errors.append(&"cost.invalid_technology")
			return
		line.material_cost_factor = material.cost_factor
		line.material_work_hour_factor = material.work_hour_factor
		line.technology_cost_factor = technology.cost_factor
		line.technology_work_hour_factor = technology.work_hour_factor
		cost_factor *= technology.cost_factor * material.cost_factor
		hour_factor *= technology.work_hour_factor * material.work_hour_factor

	var credits := float(item.base_cost_credits) * cost_factor * line.quantity
	var hours := item.base_standard_work_hours * hour_factor * line.quantity
	if not _positive(cost_factor) or not _positive(hour_factor) or not is_finite(credits) or not is_finite(hours) \
			or (item.base_cost_credits > 0 and credits == 0.0) or (item.base_standard_work_hours > 0 and hours == 0.0):
		line.errors.append(&"cost.numeric_range")
		return
	line.estimated_cost_credits = credits
	line.standard_work_hours = hours


static func _scale(item: ComponentCostModel, metrics: Dictionary[StringName, float],
		line: ComponentCostResult) -> bool:
	var seen: Dictionary[StringName, bool] = {}
	var cost_factor := 1.0
	var hour_factor := 1.0
	for parameter in item.scaling_parameters:
		if not parameter or not _positive(parameter.reference_value) \
				or not is_finite(parameter.cost_exponent) or not is_finite(parameter.work_hour_exponent):
			line.errors.append(&"cost.invalid_scaling_parameter")
			return false
		var key := parameter.parameter_id
		if seen.has(key):
			line.errors.append(&"cost.duplicate_parameter")
			return false
		seen[key] = true
		if not metrics.has(key) or not _positive(metrics[key]):
			line.errors.append(&"cost.unavailable_metric")
			return false
		var ratio := metrics[key] / parameter.reference_value
		if not _positive(ratio):
			line.errors.append(&"cost.numeric_range")
			return false
		cost_factor *= pow(ratio, parameter.cost_exponent)
		hour_factor *= pow(ratio, parameter.work_hour_exponent)
	if not _positive(cost_factor) or not _positive(hour_factor):
		line.errors.append(&"cost.numeric_range")
		return false
	line.geometry_cost_factor = cost_factor
	line.geometry_work_hour_factor = hour_factor
	return true


static func _positive(value: float) -> bool:
	return is_finite(value) and value > 0.0
