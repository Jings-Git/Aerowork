class_name AircraftCostEstimationService
extends RefCounted
## Read-only manufacturer estimate. Completeness covers the configured items only.

const Calculator = preload("component_cost_calculator.gd")
const DEFAULT_FACTORY = preload("res://data/factory/default_productivity.tres")


## No wages, scheduling or delivery lead time. NAN means the estimate is unavailable.
static func estimate_production_hours(standard_work_hours: float, factory_productivity: float) -> float:
	if not is_finite(standard_work_hours) or standard_work_hours < 0.0 \
			or not is_finite(factory_productivity) or factory_productivity <= 0.0:
		return NAN
	var hours := standard_work_hours / factory_productivity
	return hours if is_finite(hours) and (hours > 0.0 or standard_work_hours == 0.0) else NAN


static func calculate(design: AircraftConfiguration, model: AircraftCostModelConfig,
		factory: FactoryProductivityConfig = DEFAULT_FACTORY) -> AircraftCostResult:
	var result := AircraftCostResult.new()
	if factory:
		result.factory_productivity = factory.factory_productivity
	if not design or not design.platform or not model or model.model_id.is_empty():
		result.errors.append(&"cost.missing_design_or_model")
		return result
	if model.platform_id.is_empty() or model.platform_id != design.platform.platform_id:
		result.errors.append(&"cost.incompatible_platform")
		return result
	if model.component_models.is_empty():
		result.errors.append(&"cost.unconfigured")
		return result

	# Only evaluate the existing geometry model. Never read cached draft predictions.
	var geometry := AircraftPerformanceResult.new()
	AircraftPerformanceService.Geometry.calculate(design.fuselage, design.wing, geometry)
	result.errors.append_array(geometry.errors)
	result.warnings.append_array(geometry.warnings)
	var metrics := geometry.metrics.duplicate()
	if geometry.intermediate_values.has(&"length_m"):
		metrics[&"fuselage_length_m"] = geometry.intermediate_values[&"length_m"]
		metrics[&"fuselage_diameter_m"] = geometry.intermediate_values[&"diameter_m"]

	var seen: Dictionary[StringName, bool] = {}
	var purchased: Dictionary[StringName, bool] = {}
	var credits := 0.0
	var hours := 0.0
	for item in model.component_models:
		if not item:
			result.errors.append(&"cost.missing_item")
			continue
		var line := ComponentCostResult.new()
		line.item_id = item.item_id
		line.component_id = item.component_id
		line.production_category = item.production_category
		line.cost_type = item.cost_type
		line.quantity_basis = item.quantity_basis
		result.components.append(line)
		if item.item_id.is_empty() or item.component_id.is_empty() or item.production_category.is_empty():
			line.errors.append(&"cost.missing_identity")
		elif seen.has(item.item_id):
			line.errors.append(&"cost.duplicate_item")
		elif item.cost_type == ComponentCostModel.CostType.PURCHASED and purchased.has(item.component_id):
			line.errors.append(&"cost.duplicate_purchase")
		else:
			seen[item.item_id] = true
			if item.cost_type == ComponentCostModel.CostType.PURCHASED:
				purchased[item.component_id] = true
			_evaluate(design, item, metrics, line)
		if not line.errors.is_empty():
			result.errors.append_array(line.errors)
			continue
		credits += line.estimated_cost_credits
		hours += line.standard_work_hours

	# Keep valid rows available for inspection. Never publish a partial aircraft total.
	if not result.errors.is_empty():
		return result
	if not is_finite(credits) or not is_finite(hours):
		result.errors.append(&"cost.total_overflow")
		return result
	result.total_estimated_cost_credits = credits
	result.standard_work_hours = hours
	result.is_cost_valid = true
	result.is_complete = true
	result.estimated_production_hours = estimate_production_hours(hours, result.factory_productivity)
	result.is_time_valid = is_finite(result.estimated_production_hours)
	if not result.is_time_valid:
		if not is_finite(result.factory_productivity) or result.factory_productivity <= 0.0:
			result.errors.append(&"cost.invalid_productivity")
		else:
			result.errors.append(&"cost.numeric_range")
	return result


static func _evaluate(design: AircraftConfiguration, item: ComponentCostModel,
		metrics: Dictionary[StringName, float], line: ComponentCostResult) -> void:
	var material: AircraftMaterialDefinition
	var technology: ComponentTechnologyDefinition
	var units := 1
	match item.component_id:
		&"fuselage":
			if not design.fuselage:
				line.errors.append(&"cost.missing_fuselage")
				return
			material = design.fuselage.material
			technology = design.fuselage.technology
		&"wing":
			if not design.wing:
				line.errors.append(&"cost.missing_wing")
				return
			units = 2 # Left and right panels. Geometric metrics describe the complete pair.
			material = design.wing.material
			technology = design.wing.technology
		&"engine":
			if not design.engine or design.engine.component_id.is_empty() or not design.wing or not design.fuselage:
				line.errors.append(&"engine.missing_component")
				return
			if design.engine.interface_standard.is_empty() or design.engine.interface_standard != design.wing.engine_interface_standard:
				line.errors.append(&"engine.incompatible_interface")
				return
			var mounts := design.get_engine_mount_transforms()
			units = mounts.size()
			for mount in mounts:
				if not mount.is_finite():
					line.errors.append(&"engine.invalid_mounts")
					return
		_:
			line.errors.append(&"cost.unsupported_component")
			return
	if units <= 0 or item.quantity_basis not in [ComponentCostModel.QuantityBasis.PER_UNIT,
			ComponentCostModel.QuantityBasis.PER_SET]:
		line.errors.append(&"cost.invalid_quantity")
		return
	line.quantity = units if item.quantity_basis == ComponentCostModel.QuantityBasis.PER_UNIT else 1
	match item.cost_type:
		ComponentCostModel.CostType.PURCHASED:
			if item.component_id != &"engine" or item.quantity_basis != ComponentCostModel.QuantityBasis.PER_UNIT:
				line.errors.append(&"cost.unsupported_purchase")
				return
			Calculator.purchase(item, design.engine.purchase_cost_credits, line)
		ComponentCostModel.CostType.MANUFACTURED:
			Calculator.manufacture(item, metrics, line, material, technology)
		ComponentCostModel.CostType.ASSEMBLY:
			Calculator.manufacture(item, metrics, line)
		_:
			line.errors.append(&"cost.invalid_type")
