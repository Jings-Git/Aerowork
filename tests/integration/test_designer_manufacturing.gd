extends SceneTree
## Exercise the production panel through the same controls used by a player.

var failures := 0
var main = preload("res://scenes/ui/main.tscn").instantiate()
var ui
var panel
var path := "user://production_ui_%d_%d.tres" % [OS.get_process_id(), Time.get_ticks_usec()]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	TranslationServer.set_locale("en")
	root.size = Vector2i(1152, 648)
	root.add_child(main)
	main._show_page(&"designer")
	ui = main.designer
	ui.save_path = path
	panel = ui.manufacturing
	var completed := await _exercise()
	if FileAccess.file_exists(path):
		_check(DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK, "Clean test draft")
	print("Production UI: %d failure(s)" % failures)
	quit(0 if completed and failures == 0 else 1)


func _exercise() -> bool:
	await _layout("en")
	_check(_row(1) == ["Fuselage", "4,000,000", "1200.0"]
			and _row(2) == ["Wing pair", "3,000,000", "800.0"], "Default manufacturing rows")
	_check(_row(3) == ["Engine purchase", "4,800,000", "0.0"]
			and _row(4) == ["Engine installation", "0", "100.0"], "Purchases and installation are distinct")
	_check(_row(5) == ["Aircraft total", "11,800,000", "2100.0"]
			and panel.productivity.text == "1.0×" and panel.production_hours.text == "2100.0 h"
			and not panel.warning.visible, "Neutral totals and fixed productivity")

	var body := _picker("fuselage_material")
	var wing := _picker("wing_material")
	var body_tech := _picker("fuselage_technology")
	var wing_tech := _picker("wing_technology")
	for picker in [body, wing, wing_tech]:
		_check(picker.item_count == 2 and picker.selected == 0, "Default choice " + picker.name)
	for picker in [body_tech, wing_tech]:
		for i in picker.item_count:
			_check(picker.get_item_metadata(i).component_id == picker.name.get_slice("_", 0),
					"Technology belongs to the selected family")
	var model: Node = ui.preview.aircraft.get_node("CentralFuselage")
	var design: AircraftConfiguration = ui.config
	design.performance.measured[&"sample"] = 12.0
	design.performance.declared[&"sample"] = 13.0
	var predicted := design.performance.predicted
	var default_flow: float = predicted.cruise_fuel_flow_kg_h
	_choose(wing_tech, 1)
	_check(ui.flow.text == "1181 kg/h" and ui.mass.text == "21312 kg", "Supercritical wing reduces cruise demand")
	_choose(wing_tech, 0)
	_check(ui.flow.text == "1311 kg/h", "Standard wing restores baseline")
	_choose(body, 1)
	_check(ui.mass.text == "19715 kg" and predicted.cruise_fuel_flow_kg_h < default_flow,
			"Fuselage material refreshes predictions")
	_check(ui.status.text == "ui.designer.unsaved" and _row(1) == ["Fuselage", "8,000,000", "1800.0"]
			and _row(2)[1] == "3,000,000", "Material updates only its own family")
	_check(body_tech.item_count == 1 and body_tech.disabled and body_tech.text == "Modular fuselage", "Fixed modular fuselage")
	_check(wing.text == "Aluminum alloy" and wing_tech.text == "Standard wing", "Default wing choices")
	_choose(wing, 1)
	var carbon_flow: float = predicted.cruise_fuel_flow_kg_h
	_check(ui.mass.text == "18790 kg" and ui.flow.text == "%.0f kg/h" % carbon_flow, "Carbon wing updates summary")
	_check(_row(2) == ["Wing pair", "6,000,000", "1200.0"], "Carbon fiber on standard wing")
	_choose(wing_tech, 1)
	_check(_row(2) == ["Wing pair", "9,600,000", "1200.0"] and _row(5)[1] == "22,400,000"
			and panel.production_hours.text == "3100.0 h", "Supercritical wing increases cost with unchanged hours")
	_check(design.fuselage.material != design.wing.material and design.fuselage.material != body.get_item_metadata(1)
			and design.wing.technology != wing_tech.get_item_metadata(1), "Working copies are isolated")
	_check(model == ui.preview.aircraft.get_node("CentralFuselage")
			and predicted.cruise_fuel_flow_kg_h < carbon_flow and ui.mass.text == "18790 kg"
			and predicted.total_thrust_kn == 130 and predicted.fuel_flow_kg_h == 1400
			and design.performance.measured.sample == 12 and design.performance.declared.sample == 13,
			"Selections preserve preview, ratings and historical records")

	ui.length_input.value = 36.0
	_check(_row(1)[2] == "2025.0" and _row(2)[2] == "1200.0", "Length changes fuselage work")
	var before := _row(1)
	ui.diameter_input.value = 3.6
	_check(before[1] != _row(1)[1] and before[2] == _row(1)[2] and _row(2)[1] == "9,600,000", "Diameter updates cost only")
	ui.span_slider.value = 30.4
	_check(_row(2)[1] != "9,600,000" and _row(2)[2] != "1200.0", "Span updates wing cost and hours")
	var time_text: String = panel.production_hours.text
	_choose(ui.engine, 1)
	_check(_row(3)[1] == "5,400,000" and panel.production_hours.text == time_text, "Engine refreshes purchase only")

	var estimate: AircraftCostResult = panel.estimate
	var snapshot := var_to_bytes_with_objects(design)
	main._show_page(&"settings")
	TranslationServer.set_locale("zh_CN")
	main._show_page(&"designer")
	await _layout("zh_CN")
	_check(panel.estimate == estimate and ui.config == design and snapshot == var_to_bytes_with_objects(ui.config)
			and ui.status.tr(ui.status.text) == "未保存", "Navigation and translation preserve unsaved state without recalculation")
	_check(body.tr(body.text) == "碳纤维" and wing_tech.tr(wing_tech.text) == "超临界机翼"
			and panel.tr(_row(3)[0]) == "发动机采购" and panel.tr(_row(5)[0]) == "整机合计", "Production labels in Chinese")
	var total := _row(5)
	var saved_predictions := predicted.duplicate()
	ui._save_design()
	_check(ui.status.text == "ui.designer.saved" and FileAccess.file_exists(path), "Save selected options")
	var data := FileAccess.get_file_as_string(path)
	_check("aw_r_carbon_fiber" in data and "aw_r_wing_supercritical" in data and "碳纤维" not in data
			and "factory_productivity" not in data and "estimated_production_hours" not in data
			and "total_estimated_cost_credits" not in data, "Draft excludes translations, productivity and derived totals")
	for picker in [body, wing, wing_tech]:
		_choose(picker, 0)
	TranslationServer.set_locale("en")
	ui._load_design()
	_check(ui.config != design and ui.config.fuselage.material.material_id == &"aw_r_carbon_fiber"
			and ui.config.fuselage.technology.technology_id == &"aw_r_fuselage_modular"
			and ui.config.wing.technology.technology_id == &"aw_r_wing_supercritical"
			and ui.config.wing.material != ui.config.fuselage.material, "Cross-language load restores independent presets")
	_check(body.selected == 1 and wing.selected == 1 and body_tech.selected == 0 and wing_tech.selected == 1
			and _row(5) == total and panel.production_hours.text == time_text
			and ui.config.performance.measured.sample == 12.0 and ui.config.performance.declared.sample == 13.0,
			"Controls, estimate and historical records restored")
	var restored: Dictionary = ui.config.performance.predicted
	_check(restored.size() == saved_predictions.size(), "Load preserves prediction set")
	for key in saved_predictions:
		_check(restored.has(key) and absf(restored[key] - saved_predictions[key]) < 0.00001,
				"Load restores saved prediction %s" % key)
	return _test_availability() and _test_legacy_factors() and _test_old_draft()


func _test_legacy_factors() -> bool:
	var old: AircraftConfiguration = ui.config
	old.has_component_performance = false
	old.fuselage.material.structural_mass_factor = 1.0
	old.wing.technology.wave_drag_onset_mach = 0.75
	old.fuselage.material.cost_factor = 2.1
	_check(ResourceSaver.save(old, path) == OK, "Write pre-performance selections")
	var digest := FileAccess.get_sha256(path)
	ui._load_design()
	_check(ui.config.has_component_performance and ui.config.fuselage.material.structural_mass_factor == 0.8
			and ui.config.wing.technology.wave_drag_onset_mach == 0.8 and ui.config.fuselage.material.cost_factor == 2.1
			and FileAccess.get_sha256(path) == digest, "Migrate known selections in memory only")
	ui.config.fuselage.material.cost_factor = 2.0
	ui.config.fuselage.material.structural_mass_factor = 1.0
	ui.config.wing.technology.wave_drag_onset_mach = 0.75
	ui._save_design()
	_check(ui.status.text == "ui.designer.saved", "Save tuned draft")
	ui._load_design()
	_check(ui.config.fuselage.material.structural_mass_factor == 1.0
			and ui.config.wing.technology.wave_drag_onset_mach == 0.75
			and _picker("fuselage_material").text == "Saved selection"
			and _picker("wing_technology").text == "Saved selection", "Preserve explicit defaults on reload")
	return true


func _test_availability() -> bool:
	var factory := FactoryProductivityConfig.new()
	factory.factory_productivity = 2.0
	var original := _row(5)
	panel.show_estimate(AircraftCostEstimationService.calculate(ui.config, panel.MODEL, factory))
	_check(_row(5) == original and panel.productivity.text == "2.0×"
			and panel.production_hours.text == "%.1f h" % panel.estimate.estimated_production_hours, "Use service duration")
	factory.factory_productivity = 0.0
	panel.show_estimate(AircraftCostEstimationService.calculate(ui.config, panel.MODEL, factory))
	_check(_row(5) == original and panel.production_hours.text == "—" and panel.productivity.text == "—"
			and panel.warning.visible and panel.warning.text == "ui.designer.invalid_productivity", "Invalid productivity preserves totals")
	panel.show_estimate(AircraftCostEstimationService.calculate(ui.config, null))
	_check(panel.details.get_child_count() == 6 and _row(1) == ["Aircraft total", "—", "—"]
			and panel.warning.visible, "Missing model clears stale lines and totals")
	return true


func _test_old_draft() -> bool:
	var old: AircraftConfiguration = ui.preview.DEFAULT_VARIANT.create_configuration()
	old.fuselage.material = null
	old.wing.technology = null
	old.wing.material.material_id = &"old_alloy"
	old.wing.material.cost_factor = 1.5
	old.fuselage.technology.component_id = &"wing"
	_check(ResourceSaver.save(old, path) == OK, "Write legacy draft with incompatible technology")
	var digest := FileAccess.get_sha256(path)
	ui._load_design()
	_check(_picker("fuselage_material").selected == 0 and _picker("wing_technology").selected == 0
			and _picker("wing_material").text == "Saved selection" and ui.config.wing.material.material_id == &"old_alloy"
			and FileAccess.get_sha256(path) == digest, "Only missing options default, preserving unknown selections and file")
	_check(ui.flow.text == "—" and ui.mass.text == "—", "Wrong technology family clears stale predictions")
	_check(_row(1)[1] == "—" and _row(2)[1] == "4,500,000" and _row(5)[1] == "—" and _row(5)[2] == "—"
			and panel.production_hours.text == "—" and panel.warning.visible, "Invalid choice preserves valid lines, hides totals")
	ui._save_design()
	_check(ui.status.text == "ui.designer.saved", "Invalid estimate still allows draft save")
	_check(not _picker("fuselage_technology").disabled, "Allow legacy technology replacement")
	_choose(_picker("fuselage_technology"), 0)
	_check(not panel.warning.visible and _row(5)[1] == "13,300,000", "Replacing the invalid selection repairs totals")
	return true


func _layout(locale: String) -> void:
	for i in 4:
		await process_frame
	var bounds: Rect2 = root.get_visible_rect()
	var scroll: Control = ui.inputs.get_parent()
	_check(bounds.encloses(panel.get_global_rect()) and bounds.encloses(ui.get_global_rect())
			and scroll.get_global_rect().encloses(ui.engine.get_global_rect())
			and ui.preview.size.y > 0 and panel.get_global_rect().encloses(panel.details.get_global_rect())
			and not panel.details.get_global_rect().intersects(panel.selectors.get_global_rect()),
			"Default layout fits " + locale)


func _picker(key: String) -> OptionButton:
	return panel.selectors.get_node(key)


func _choose(picker: OptionButton, index: int) -> void:
	picker.select(index)
	picker.item_selected.emit(index)


func _row(index: int) -> Array:
	var cells := []
	for column in 3:
		cells.append(panel.details.get_child(index * 3 + column).text)
	return cells


func _check(ok: bool, description: String) -> void:
	if ok:
		print("PASS: " + description)
	else:
		failures += 1
		push_error("FAIL: " + description)
