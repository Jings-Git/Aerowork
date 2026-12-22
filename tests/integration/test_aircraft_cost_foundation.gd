extends SceneTree
## Synthetic fixtures only. Exercise external paths, nested arrays and draft serialization.

const VARIANT = preload("res://data/aircraft/variants/aw_r90.tres")
const MODEL = preload("res://data/aircraft/cost/aw_r_cost_model.tres")

var failures := 0
var temporary_paths: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var hashes: Dictionary[String, String] = {}
	for source in [VARIANT, VARIANT.fuselage, VARIANT.wing, MODEL]:
		hashes[source.resource_path] = FileAccess.get_sha256(source.resource_path)
	var complete := _check_design() and _check_models() and _check_results()
	for path in temporary_paths:
		_check(DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK, "Cleanup " + path)
	for path in hashes:
		_check(not hashes[path].is_empty() and hashes[path] == FileAccess.get_sha256(path), path)
	var passed := complete and failures == 0
	print("Aircraft cost foundation: ", "PASS" if passed else "FAIL")
	quit(0 if passed else 1)


func _check_design() -> bool:
	var old := VARIANT.create_configuration()
	old.fuselage.material = null
	old.fuselage.technology = null
	old.wing.material = null
	old.wing.technology = null
	var legacy := _round_trip(old) as AircraftConfiguration
	if legacy == null:
		return false
	_check(legacy.fuselage.material == null and legacy.fuselage.technology == null
			and legacy.wing.material == null and legacy.wing.technology == null, "Unconfigured draft")
	var material := AircraftMaterialDefinition.new()
	material.material_id = &"test_material"
	material.cost_factor = 1.5
	material.work_hour_factor = 0.75
	material = _round_trip(material) as AircraftMaterialDefinition
	var technology := ComponentTechnologyDefinition.new()
	technology.technology_id = &"test_wing"
	technology.component_id = &"wing"
	technology.cost_factor = 2.0
	technology.work_hour_factor = 1.25
	technology = _round_trip(technology) as ComponentTechnologyDefinition
	if material == null or technology == null:
		return false

	var preset := VARIANT.duplicate_deep(Resource.DEEP_DUPLICATE_ALL) as AircraftVariantDefinition
	preset.wing.material = material
	preset.fuselage.material = material
	preset.wing.technology = technology
	preset.fuselage.technology = ComponentTechnologyDefinition.new()
	preset.fuselage.technology.component_id = &"fuselage"
	preset.fuselage.technology.technology_id = &"test_body"
	var first := preset.create_configuration()
	var second := preset.create_configuration()
	first.wing.material.cost_factor = 3.0
	first.wing.technology.work_hour_factor = 4.0
	first.fuselage.technology.cost_factor = 5.0
	_check(first.fuselage.material.cost_factor == 1.5 and second.wing.material.cost_factor == 1.5
			and material.cost_factor == 1.5, "Material isolated across components, aircraft and template")
	_check(technology.work_hour_factor == 1.25 and second.wing.technology.work_hour_factor == 1.25
			and second.fuselage.technology.cost_factor == 1.0, "Technology isolation")
	var span := first.wing_span_m
	var selected := first.wing.material
	first.wing.technology = technology.duplicate() as ComponentTechnologyDefinition
	_check(first.wing_span_m == span and first.wing.material == selected, "Independent technology choice")
	first.performance.predicted[&"empty_mass_kg"] = 123.0
	var restored := _round_trip(first) as AircraftConfiguration
	if restored == null:
		return false
	_check(restored.wing.material.material_id == &"test_material"
			and restored.wing.material.cost_factor == 3.0
			and restored.wing.material.work_hour_factor == 0.75, "Material persisted")
	_check(restored.wing.technology.technology_id == &"test_wing"
			and restored.wing.technology.cost_factor == 2.0
			and restored.wing.technology.work_hour_factor == 1.25
			and restored.fuselage.technology.cost_factor == 5.0, "Technologies persisted")
	_check(restored.wing_span_m == span and restored.performance.predicted == first.performance.predicted,
			"Existing design and performance persisted")
	restored.wing.material.cost_factor = 6.0
	_check(first.wing.material.cost_factor == 3.0, "Reloaded draft isolated")
	return true


func _check_models() -> bool:
	_check(MODEL.platform_id == VARIANT.platform.platform_id, "Matching platform")
	var parameter := CostScalingParameter.new()
	parameter.parameter_id = &"fuselage_length_m"
	parameter.reference_value = 10.0
	parameter.cost_exponent = 1.5
	parameter.work_hour_exponent = 0.5
	parameter = _round_trip(parameter) as CostScalingParameter
	if parameter == null:
		return false
	var item := ComponentCostModel.new()
	item.item_id = &"test_manufacturing"
	item.component_id = &"fuselage"
	item.production_category = &"test_production"
	item.cost_type = ComponentCostModel.CostType.MANUFACTURED
	item.quantity_basis = ComponentCostModel.QuantityBasis.PER_UNIT
	item.base_cost_credits = 1000
	item.base_standard_work_hours = 20.5
	item.scaling_parameters.append(parameter)
	item = _round_trip(item) as ComponentCostModel
	if item == null:
		return false
	var catalogue := MODEL.create_working_copy()
	catalogue.component_models.append(item)
	catalogue = _round_trip(catalogue) as AircraftCostModelConfig
	if catalogue == null or catalogue.component_models.is_empty():
		return false
	var baseline := catalogue.component_models.back() as ComponentCostModel
	_check(baseline.item_id == item.item_id and baseline.component_id == item.component_id
			and baseline.production_category == item.production_category
			and baseline.cost_type == item.cost_type and baseline.quantity_basis == item.quantity_basis
			and baseline.base_cost_credits == 1000 and baseline.base_standard_work_hours == 20.5,
			"Production item persisted")
	var copy := catalogue.create_working_copy()
	var edited := copy.component_models.back() as ComponentCostModel
	edited.scaling_parameters[0].work_hour_exponent = 2.0
	edited.base_cost_credits = 500
	copy.component_models.clear()
	var original := baseline.scaling_parameters[0]
	_check(original.reference_value == 10.0 and original.cost_exponent == 1.5
			and original.work_hour_exponent == 0.5 and edited.scaling_parameters[0].cost_exponent == 1.5,
			"Independent exponents and external parameter isolation")
	_check(baseline.base_cost_credits == 1000 and catalogue.component_models.size() == MODEL.component_models.size() + 1,
			"External model and array isolation")
	return true


func _check_results() -> bool:
	var result := AircraftCostResult.new()
	var other := AircraftCostResult.new()
	var line := ComponentCostResult.new()
	result.components.append(line)
	result.errors.append(&"test.error")
	_check(other.components.is_empty() and other.errors.is_empty(), "Result isolation")
	_check(not result.is_complete and not result.is_cost_valid and not result.is_time_valid
			and is_nan(result.total_estimated_cost_credits) and is_nan(line.estimated_cost_credits)
			and is_nan(result.estimated_production_hours), "Missing estimates stay unavailable")
	return true


func _round_trip(value: Resource) -> Resource:
	var path := "user://cost_test_%d_%d_%d.tres" % [
		OS.get_process_id(), Time.get_ticks_usec(), temporary_paths.size()]
	var error := ResourceSaver.save(value, path)
	if FileAccess.file_exists(path):
		temporary_paths.append(path)
	if error != OK or not FileAccess.file_exists(path):
		_check(false, "Save " + path)
		return null
	var restored := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP)
	_check(restored != null and restored != value, "Reload " + path)
	return restored


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
