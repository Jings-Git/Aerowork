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
	for picker in [body, wing, body_tech, wing_tech]:
		_check(picker.item_count >= 2 and picker.selected == 0, "Default choice " + picker.name)
	for picker in [body_tech, wing_tech]:
		for i in picker.item_count:
			_check(picker.get_item_metadata(i).component_id == picker.name.get_slice("_", 0),
					"Technology belongs to the selected family")
	var model: Node = ui.preview.aircraft.get_node("CentralFuselage")
	var design: AircraftConfiguration = ui.config
	design.performance.measured[&"sample"] = 12.0
	design.performance.declared[&"sample"] = 13.0
	var performance := var_to_bytes_with_objects(design.performance)
	_choose(body, 1)
	_check(ui.status.text == "ui.designer.unsaved" and _row(1) == ["Fuselage", "4,400,000", "1020.0"]
			and _row(2)[1] == "3,000,000", "Material updates only its own family")
	_choose(body_tech, 1)
	_check(_row(1) == ["Fuselage", "4,620,000", "918.0"], "Technology combines with material")
	_choose(wing, 1)
	_choose(wing_tech, 1)
	_check(_row(2) == ["Wing pair", "3,036,000", "782.0"] and _row(5)[1] == "12,456,000"
			and panel.production_hours.text == "1800.0 h", "Wing choices and totals refresh immediately")
	_check(design.fuselage.material != design.wing.material and design.fuselage.material != body.get_item_metadata(1)
			and design.wing.technology != wing_tech.get_item_metadata(1), "Working copies are isolated")
	_check(model == ui.preview.aircraft.get_node("CentralFuselage")
			and performance == var_to_bytes_with_objects(design.performance), "Manufacturing edits preserve preview and predictions")

	ui.length_input.value = 36.0
	_check(_row(1)[2] == "1032.8" and _row(2)[2] == "782.0", "Length changes fuselage work")
	var before := _row(1)
	ui.diameter_input.value = 3.6
	_check(before[1] != _row(1)[1] and before[2] == _row(1)[2] and _row(2)[1] == "3,036,000", "Diameter updates cost only")
	ui.span_slider.value = 30.4
	_check(_row(2)[1] != "3,036,000" and _row(2)[2] != "782.0", "Span updates wing cost and hours")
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
	_check(body.tr(body.text) == "预成型材料" and wing_tech.tr(wing_tech.text) == "组合式机翼"
			and panel.tr(_row(3)[0]) == "发动机采购" and panel.tr(_row(5)[0]) == "整机合计", "Production labels in Chinese")
	var total := _row(5)
	ui._save_design()
	_check(ui.status.text == "ui.designer.saved" and FileAccess.file_exists(path), "Save selected options")
	var data := FileAccess.get_file_as_string(path)
	_check("aw_r_preformed" in data and "aw_r_wing_built_up" in data and "预成型材料" not in data
			and "factory_productivity" not in data and "estimated_production_hours" not in data
			and "total_estimated_cost_credits" not in data, "Draft excludes translations, productivity and derived totals")
	for picker in [body, wing, body_tech, wing_tech]:
		_choose(picker, 0)
	TranslationServer.set_locale("en")
	ui._load_design()
	_check(ui.config != design and ui.config.fuselage.material.material_id == &"aw_r_preformed"
			and ui.config.fuselage.technology.technology_id == &"aw_r_fuselage_modular"
			and ui.config.wing.technology.technology_id == &"aw_r_wing_built_up"
			and ui.config.wing.material != ui.config.fuselage.material, "Cross-language load restores independent presets")
	_check(body.selected == 1 and wing.selected == 1 and body_tech.selected == 1 and wing_tech.selected == 1
			and _row(5) == total and panel.production_hours.text == time_text
			and ui.config.performance.measured.sample == 12.0 and ui.config.performance.declared.sample == 13.0,
			"Controls, estimate and historical records restored")
	return _test_availability() and _test_old_draft()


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
	_check(_row(1)[1] == "—" and _row(2)[1] == "4,500,000" and _row(5)[1] == "—" and _row(5)[2] == "—"
			and panel.production_hours.text == "—" and panel.warning.visible, "Invalid choice preserves valid lines, hides totals")
	ui._save_design()
	_check(ui.status.text == "ui.designer.saved", "Invalid estimate still allows draft save")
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
