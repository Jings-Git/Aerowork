extends SceneTree

const VARIANT = preload("res://data/aircraft/variants/aw_r90.tres")
const EXAMPLE = preload("res://tests/fixtures/aw_r_cost_example.tres")
const ENGINE = preload("res://data/components/engines/awe_72.tres")

var failures := 0
var design := VARIANT.create_configuration()
var model := EXAMPLE.create_working_copy()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var hashes: Dictionary[String, String] = {}
	for source in [VARIANT, VARIANT.fuselage, VARIANT.wing, VARIANT.engine, ENGINE, EXAMPLE]:
		hashes[source.resource_path] = FileAccess.get_sha256(source.resource_path)
	var completed := _baseline() and _single_changes() and _sensitivity() and _invalid_inputs() and _limits()
	for path in hashes:
		_check(not hashes[path].is_empty() and hashes[path] == FileAccess.get_sha256(path), path)
	_check(EXAMPLE.component_models[1].quantity_basis == ComponentCostModel.QuantityBasis.PER_SET,
			"Template quantity basis")
	_check(VARIANT.engine.purchase_cost_credits == 2400000, "Template price")
	print("Cost service completed=%s failures=%d" % [completed, failures])
	quit(0 if completed and failures == 0 else 1)


func _calculate() -> AircraftCostResult:
	return AircraftCostEstimationService.calculate(design, model)


func _baseline() -> bool:
	design.fuselage.material = null
	design.wing.material = null
	var missing := _calculate()
	_invalid(missing, &"cost.invalid_material")
	_near(missing.components[2].estimated_cost_credits, 4800000, "Independent purchase line remains available")
	_check(design.wing.material == null, "No implicit draft migration")
	for family in [&"fuselage", &"wing"]:
		var part := design.get(family) as Resource
		var material := AircraftMaterialDefinition.new()
		material.material_id = &"test_material"
		var technology := ComponentTechnologyDefinition.new()
		technology.component_id = family
		technology.technology_id = &"test_technology"
		part.set(&"material", material)
		part.set(&"technology", technology)
	design.performance.predicted[&"wing_exposed_area_m2"] = -999.0
	var estimate := _calculate()
	_check(estimate.is_complete and estimate.is_cost_valid and estimate.errors.is_empty(), "Complete")
	_check(estimate.is_time_valid, "Default factory time")
	_near(estimate.estimated_production_hours, 160.0 / estimate.factory_productivity, "Factory time")
	_check(estimate.components.size() == 4 and estimate.components[1].quantity == 1, "One wing set")
	_near(estimate.total_estimated_cost_credits, 4801500.0, "Configured total")
	_near(estimate.standard_work_hours, 160.0, "Configured hours")
	_near(estimate.components[2].standard_work_hours, 0.0, "No supplier work")
	_near(estimate.components[3].standard_work_hours, 10.0, "Two installations")
	_near(estimate.components[3].estimated_cost_credits, 0.0, "No wage conversion")
	_check(design.performance.predicted[&"wing_exposed_area_m2"] == -999.0, "Ignore stored predictions")
	estimate.components[0].estimated_cost_credits = -1
	_near(_calculate().components[0].estimated_cost_credits, 1000.0, "Fresh results")
	design.engine = ENGINE.duplicate(true) as EngineDefinition
	var upgraded := _calculate()
	_near(upgraded.total_estimated_cost_credits - estimate.total_estimated_cost_credits, 600000.0, "AWE-72 delta")
	_near(upgraded.standard_work_hours, 160.0, "Same installation assumptions")
	return true


func _single_changes() -> bool:
	var wing := design.wing
	var original := _calculate()
	wing.material.cost_factor = 1.5
	var material := _calculate()
	_near(material.total_estimated_cost_credits - original.total_estimated_cost_credits, 250, "Material only")
	_near(material.standard_work_hours, original.standard_work_hours, "Material cost leaves work unchanged")
	wing.material.cost_factor = 1.0
	wing.technology.work_hour_factor = 1.5
	var technology := _calculate()
	_near(technology.standard_work_hours - original.standard_work_hours, 25, "Technology work only")
	_near(technology.total_estimated_cost_credits, original.total_estimated_cost_credits, "Technology work leaves price unchanged")
	wing.technology.work_hour_factor = 1.0
	var scaling := model.component_models[0].scaling_parameters[0]
	scaling.cost_exponent = 0.5
	design.fuselage.length_m = 36.0
	_near(_calculate().components[0].estimated_cost_credits, 1060.66017177982, "Fractional power")
	scaling.cost_exponent = -1.0
	_near(_calculate().components[0].estimated_cost_credits, 888.88888888889, "Negative power")
	model = EXAMPLE.create_working_copy()
	design.fuselage.length_m = 32.0
	model.component_models.reverse()
	var reversed := _calculate()
	_near(reversed.total_estimated_cost_credits, original.total_estimated_cost_credits, "Order independent")
	_near(reversed.standard_work_hours, original.standard_work_hours, "Work independent of order")
	model = EXAMPLE.create_working_copy()
	return true


func _sensitivity() -> bool:
	design.fuselage.length_m = 36.0
	design.fuselage.diameter_m = 3.6
	design.fuselage.material.cost_factor = 2.0
	design.fuselage.material.work_hour_factor = 0.5
	design.fuselage.technology.cost_factor = 1.5
	design.fuselage.technology.work_hour_factor = 1.2
	var resized := _calculate()
	var body := resized.components[0]
	_near(body.geometry_cost_factor, 1.423828125, "Two ratios, independent powers")
	_near(body.geometry_work_hour_factor, 1.125, "Zero diameter work exponent")
	_near(body.estimated_cost_credits, 4271.484375, "Full precision, both modifiers")
	_near(body.standard_work_hours, 67.5, "Work modifiers")
	_near(resized.components[1].estimated_cost_credits, 500.0, "No virtual area charge")
	_near(resized.components[1].standard_work_hours, 50.0, "No diameter-induced wing work")
	design.wing_span_m = 30.4
	var extended := _calculate()
	_check(extended.components[1].estimated_cost_credits > 500.0 and extended.components[1].standard_work_hours > 50.0,
			"Extension affects area and span")
	_near(extended.components[2].estimated_cost_credits, 5400000.0, "Purchase independent of span")
	model.component_models[1].quantity_basis = ComponentCostModel.QuantityBasis.PER_UNIT
	model.component_models[3].quantity_basis = ComponentCostModel.QuantityBasis.PER_SET
	var per_side := _calculate()
	_near(per_side.components[1].estimated_cost_credits, 2 * extended.components[1].estimated_cost_credits,
			"Two individual wings")
	_near(per_side.components[3].standard_work_hours, 5.0, "Installation per set")
	return true


func _invalid_inputs() -> bool:
	_invalid(AircraftCostEstimationService.calculate(null, model), &"cost.missing_design_or_model")
	_invalid(AircraftCostEstimationService.calculate(design, null), &"cost.missing_design_or_model")
	model.platform_id = &"unknown"
	_invalid(_calculate(), &"cost.incompatible_platform")
	model = EXAMPLE.create_working_copy()
	model.component_models.clear()
	_invalid(_calculate(), &"cost.unconfigured")
	model = EXAMPLE.create_working_copy()
	model.component_models.append(null)
	_invalid(_calculate(), &"cost.missing_item")
	model.component_models.pop_back()
	model.component_models[3].item_id = model.component_models[2].item_id
	_invalid(_calculate(), &"cost.duplicate_item")
	model = EXAMPLE.create_working_copy()
	var duplicate_purchase := model.component_models[2].duplicate() as ComponentCostModel
	duplicate_purchase.item_id = &"other_engine_purchase"
	model.component_models.append(duplicate_purchase)
	_invalid(_calculate(), &"cost.duplicate_purchase")
	model.component_models.pop_back()
	model.component_models[3].quantity_basis = ComponentCostModel.QuantityBasis.UNSET
	_invalid(_calculate(), &"cost.invalid_quantity")
	model = EXAMPLE.create_working_copy()
	var purchase := model.component_models[2]
	purchase.base_standard_work_hours = 1.0
	_invalid(_calculate(), &"cost.invalid_purchase")
	purchase.base_standard_work_hours = 0.0
	purchase.quantity_basis = ComponentCostModel.QuantityBasis.PER_SET
	_invalid(_calculate(), &"cost.unsupported_purchase")
	model = EXAMPLE.create_working_copy()
	var scale := model.component_models[0].scaling_parameters[0]
	scale.reference_value = 0.0
	_invalid(_calculate(), &"cost.invalid_scaling_parameter")
	scale.reference_value = 1.0
	scale.cost_exponent = INF
	_invalid(_calculate(), &"cost.invalid_scaling_parameter")
	scale.cost_exponent = 10000.0
	_invalid(_calculate(), &"cost.numeric_range")
	scale.cost_exponent = 1.0
	scale.parameter_id = &"unknown"
	_invalid(_calculate(), &"cost.unavailable_metric")
	scale.parameter_id = &"fuselage_diameter_m"
	_invalid(_calculate(), &"cost.duplicate_parameter")
	model = EXAMPLE.create_working_copy()
	design.wing.technology.component_id = &"fuselage"
	_invalid(_calculate(), &"cost.invalid_technology")
	design.wing.technology.component_id = &"wing"
	design.wing.material.cost_factor = NAN
	_invalid(_calculate(), &"cost.invalid_material")
	design.wing.material.cost_factor = 1.0
	design.engine.purchase_cost_credits = -1
	_invalid(_calculate(), &"cost.invalid_purchase")
	design.engine = null
	_invalid(_calculate(), &"engine.missing_component")
	design.fuselage = null
	_invalid(_calculate(), &"geometry.missing_component")
	return true


func _limits() -> bool:
	design = VARIANT.create_configuration()
	model = EXAMPLE.create_working_copy()
	design.fuselage.material = AircraftMaterialDefinition.new()
	design.fuselage.material.material_id = &"test"
	design.fuselage.technology = ComponentTechnologyDefinition.new()
	design.fuselage.technology.component_id = &"fuselage"
	design.fuselage.technology.technology_id = &"test_body"
	model.component_models.resize(1)
	var item := model.component_models[0]
	item.base_standard_work_hours = -1
	_invalid(_calculate(), &"cost.invalid_baseline")
	item.base_standard_work_hours = 1e308
	var other := item.duplicate(true) as ComponentCostModel
	other.item_id = &"second_operation"
	model.component_models.append(other)
	_invalid(_calculate(), &"cost.total_overflow")
	model.component_models.pop_back()
	item.base_standard_work_hours = 100
	item.scaling_parameters[0].reference_value = 1.0
	item.scaling_parameters[0].cost_exponent = -10000
	_invalid(_calculate(), &"cost.numeric_range")
	item.scaling_parameters.clear()
	item.scaling_parameters.append(null)
	_invalid(_calculate(), &"cost.invalid_scaling_parameter")
	item.scaling_parameters.clear()
	design.fuselage.diameter_m = 3.60001
	_invalid(_calculate(), &"geometry.invalid_fuselage_dimensions")
	design.fuselage.diameter_m = 3.2
	design.wing.extension_half_span_m = INF
	_invalid(_calculate(), &"geometry.invalid_span")
	return true


func _invalid(result: AircraftCostResult, reason: StringName) -> void:
	_check(result.errors.has(reason) and not result.is_complete and not result.is_cost_valid
			and is_nan(result.total_estimated_cost_credits) and is_nan(result.standard_work_hours)
			and not result.is_time_valid and is_nan(result.estimated_production_hours), str(reason))


func _near(actual: float, expected: float, label: String) -> void:
	_check(absf(actual - expected) <= maxf(1e-10, absf(expected) * 1e-8),
			"%s (got %.12f, expected %.12f)" % [label, actual, expected])


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: " + label)
