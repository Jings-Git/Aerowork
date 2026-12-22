extends SceneTree

var failures := 0
var main = preload("res://scenes/ui/main.tscn").instantiate()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.add_child(main)
	var path := "user://designer_test_%d_%d.tres" % [OS.get_process_id(), Time.get_ticks_usec()]
	var completed := _exercise(path)
	if FileAccess.file_exists(path):
		_check(DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK, "Clean test draft")
	quit(0 if completed and failures == 0 else 1)


func _exercise(path: String) -> bool:
	_press("ui.nav.designer")
	var ui = main.designer
	ui.save_path = path
	_press("ui.designer.load")
	_check(ui.status.text == "ui.designer.no_save", "Missing save reported")
	var original := ui.config as AircraftConfiguration
	var plane: Node3D = ui.preview.aircraft
	var mount: Transform3D = plane.get_node("RightEngine").transform
	var mass: String = ui.mass.text
	var sliders: Array[Node] = ui.inputs.find_children("*", "HSlider", true, false)
	_check(ui.flow.text == "1172 kg/h", "Reference cruise instead of catalogue flow")
	ui.diameter_input.value = 3.6
	_check(is_equal_approx(ui.span_input.value, 25.4) and original.wing.extension_half_span_m == 7,
			"Diameter updates shared total span without changing extension")
	_check(ui.flow.text == "1258 kg/h" and is_equal_approx(ui.span_input.max_value, 30.4), "Wide cruise and upper limit")
	sliders[0].value = 99
	ui.diameter_input.value = 0
	_check(is_equal_approx(plane.get_node("RightEngine").position.x, mount.origin.x - 0.1), "Mount moves with diameter")
	mount = plane.get_node("RightEngine").transform
	var before_span: String = ui.flow.text
	ui.span_input.value = 99
	_check(ui.flow.text != before_span and plane.get_node("RightEngine").transform == mount, "Span changes flow without moving mounts")
	_check(original.fuselage.length_m == 36 and original.fuselage.diameter_m == 3, "Fuselage limits")
	_check(is_equal_approx(original.wing_span_m, 29.8), "Wing limit")
	_check(plane.get_node("CentralFuselage").mesh.height == 23 and plane.get_node("CentralFuselage").mesh.top_radius == 1.5, "Geometry follows controls")
	_check(is_equal_approx(plane.get_node("RightWing/Wingtip").global_position.x, 13.4), "Wingtip moves")
	_check(ui.mass.text != mass, "Predicted mass changes")
	var before_engine: String = ui.flow.text
	ui.engine.select(1)
	ui.engine.item_selected.emit(1)
	_check(ui.thrust.text == "144 kN" and ui.flow.text != before_engine
			and ui.flow.text == "%.0f kg/h" % original.performance.predicted.cruise_fuel_flow_kg_h
			and original.performance.predicted.fuel_flow_kg_h == 1540, "Preset updates predictions")
	_check(plane.get_node("RightEngine").transform == mount and is_equal_approx(plane.get_node("RightEngine/Nacelle").mesh.top_radius, 0.86), "Engine changes in place")
	_check(original.performance.measured.is_empty() and original.performance.declared.is_empty(), "Predictions only")
	_press("ui.designer.save")
	_check(ui.status.text == "ui.designer.saved" and FileAccess.file_exists(path), "Save to disk")
	ui.length_input.value = 31
	ui.engine.select(0)
	ui.engine.item_selected.emit(0)
	_press("ui.nav.dashboard")
	_press("ui.main.advance")
	_check(not ui.visible and main.page_text.visible and main.week == 2, "Dashboard and week navigation")
	_press("ui.nav.designer")
	_check(ui.visible and ui.config.fuselage.length_m == 31, "Draft retained")
	_press("ui.designer.load")
	_check(ui.config != original and ui.config == ui.preview.configuration, "Fresh configuration bound")
	_check(ui.length_input.value == 36 and sliders[0].value == 36 and ui.engine.selected == 1, "Inputs restored")
	_check(ui.thrust.text == "144 kN" and plane.get_node("CentralFuselage").mesh.height == 23, "Summary and preview restored")
	_check(ui.preview.DEFAULT_VARIANT.fuselage.length_m == 32 and ui.preview.DEFAULT_VARIANT.engine.thrust_kn == 65, "Catalogue isolated")
	return _exercise_limits(ui, sliders) and _legacy_drafts(ui)


func _exercise_limits(ui: Control, sliders: Array[Node]) -> bool:
	for length_m in [29.0, 36.0]:
		for diameter_m in [3.0, 3.6]:
			for span_m in [18.8 + diameter_m, 26.8 + diameter_m]:
				sliders[0].value = length_m
				sliders[1].value = diameter_m
				sliders[2].value = span_m
				_press("ui.designer.save")
				var saved: bool = ui.status.text == "ui.designer.saved"
				ui.diameter_input.value = 3.2
				_press("ui.designer.load")
				var draft: AircraftConfiguration = ui.config
				_check(saved and ui.status.text == "ui.designer.loaded"
						and draft.fuselage.length_m == length_m and draft.fuselage.diameter_m == diameter_m
						and is_equal_approx(draft.wing_span_m, span_m) and ui.diameter_input.value == diameter_m,
						"Round-trip boundary %.1f / %.1f / %.1f" % [length_m, diameter_m, span_m])

	var active: AircraftConfiguration = ui.config
	var invalid := active.duplicate(true) as AircraftConfiguration
	invalid.fuselage.diameter_m = 3.61
	_check(ResourceSaver.save(invalid, ui.save_path) == OK, "Write invalid test draft")
	_press("ui.designer.load")
	_check(ui.status.text == "ui.designer.invalid" and ui.config == active, "Reject diameter out of range without replacing draft")
	return true


func _legacy_drafts(ui: Control) -> bool:
	for data in [[3.6, 22.0], [3.0, 30.0], [3.2, 25.0]]:
		var old: AircraftConfiguration = ui.preview.DEFAULT_VARIANT.create_configuration()
		old.fuselage.diameter_m = data[0]
		old.fuselage.material = null
		old.wing.technology = null
		old.wing.material.material_id = &"test_saved_material"
		old.wing.wall_mounted = false
		old.wing.root_half_span_m = 4
		old.wing.extension_half_span_m = data[1] / 2.0 - 5.5
		old.wing.right_engine_mount_m.x = 3.8
		old.wing.root_chord_m = 6.08
		old.performance.measured[&"sample"] = 15
		if data[1] == 25:
			old.engine.cruise_tsfc_kg_per_n_s = 0
			old.wing.root_chord_m = 0
			old.wing.root_end_chord_m = 0
			old.wing.extension_end_chord_m = 0
			old.wing.tip_chord_m = 0
		_check(ResourceSaver.save(old, ui.save_path) == OK, "Write old draft")
		var digest := FileAccess.get_sha256(ui.save_path)
		_press("ui.designer.load")
		var migrated: AircraftConfiguration = ui.config
		_check(migrated.fuselage.material != null and migrated.wing.technology != null
				and migrated.wing.material.material_id == &"test_saved_material"
				and migrated.fuselage.material != ui.preview.DEFAULT_VARIANT.fuselage.material,
				"Only missing manufacturing selections use isolated defaults")
		_check(ui.status.text == "ui.designer.loaded" and migrated.wing.wall_mounted
				and is_equal_approx(migrated.wing_span_m, data[1]) and is_equal_approx(ui.span_input.value, data[1]),
				"Preserve legacy total span %s" % data[1])
		_check(not digest.is_empty() and digest == FileAccess.get_sha256(ui.save_path), "Migration is memory-only")
		_check(is_equal_approx(migrated.wing.root_chord_m, 5.344)
				and is_equal_approx(migrated.wing.right_engine_mount_m.x, 2.2)
				and migrated.performance.measured.get(&"sample") == 15 and ui.flow.text != "—", "Legacy inputs restored")
		_press("ui.designer.save")
		_check(ui.status.text == "ui.designer.saved", "Explicit save migrated draft")
		_press("ui.designer.load")
		_check(ui.config != migrated and is_equal_approx(ui.config.wing_span_m, data[1])
				and ui.config.wing.root_half_span_m == 2.4, "No repeat migration")
		ui.span_input.value = 25
		_check(ui.config.wing.legacy_exposed_limit_m == 0, "Manual span edit restores regular limits")
	return true


func _press(caption: String) -> void:
	for button in main.find_children("*", "Button", true, false):
		if button.text == caption and button.is_visible_in_tree():
			button.pressed.emit()
			return
	_check(false, "Button missing " + caption)


func _check(ok: bool, label: String) -> void:
	if ok:
		print("PASS: " + label)
	else:
		failures += 1
		push_error("FAIL: " + label)
