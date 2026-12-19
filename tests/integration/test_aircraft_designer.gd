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
	sliders[0].value = 99
	ui.diameter_input.value = 0
	ui.span_input.value = 99
	_check(original.fuselage.length_m == 36 and original.fuselage.diameter_m == 3, "Fuselage limits")
	_check(original.wing.span_m == 30, "Wing limit")
	_check(plane.get_node("CentralFuselage").mesh.height == 23 and plane.get_node("CentralFuselage").mesh.top_radius == 1.5, "Geometry follows controls")
	_check(plane.get_node("RightWing/Wingtip").position.x == 13.5, "Wingtip moves")
	_check(ui.mass.text != mass, "Predicted mass changes")
	ui.engine.select(1)
	ui.engine.item_selected.emit(1)
	_check(ui.thrust.text == "144 kN" and ui.flow.text == "1540 kg/h", "Preset updates predictions")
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
	return _exercise_limits(ui, sliders)


func _exercise_limits(ui: Control, sliders: Array[Node]) -> bool:
	for length_m in [29.0, 36.0]:
		for diameter_m in [3.0, 3.6]:
			for span_m in [22.0, 30.0]:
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
						and draft.wing.span_m == span_m and ui.diameter_input.value == diameter_m,
						"Round-trip boundary %.1f / %.1f / %.1f" % [length_m, diameter_m, span_m])

	var active: AircraftConfiguration = ui.config
	var invalid := active.duplicate(true) as AircraftConfiguration
	invalid.fuselage.diameter_m = 3.61
	_check(ResourceSaver.save(invalid, ui.save_path) == OK, "Write invalid test draft")
	_press("ui.designer.load")
	_check(ui.status.text == "ui.designer.invalid" and ui.config == active, "Reject diameter out of range without replacing draft")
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
