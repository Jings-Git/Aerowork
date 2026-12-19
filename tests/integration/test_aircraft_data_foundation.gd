extends SceneTree
## Run after editor import: godot --headless --path . --script res://tests/integration/test_aircraft_data_foundation.gd

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# A script error can abort a test before it records a failed assertion.
	var completed := _test_configuration()
	_check(completed, "Integration suite reached the end")
	print("Aircraft Data Foundation: %d failure(s)" % failures)
	quit(0 if completed and failures == 0 else 1)


func _test_configuration() -> bool:
	var paths: PackedStringArray = [
		"res://data/aircraft/platforms/aw_r.tres",
		"res://data/aircraft/variants/aw_r90.tres",
		"res://data/components/fuselages/aw_r90_fuselage.tres",
		"res://data/components/wings/aw_r_standard_wing.tres",
		"res://data/components/engines/awe_65.tres",
	]
	var hashes: Dictionary[String, String] = {}
	for path in paths:
		hashes[path] = FileAccess.get_sha256(path)
		_check(load(path) != null, "Resource loads: " + path)
	if failures > 0:
		return false

	var variant := load(paths[1]) as AircraftVariantDefinition
	_check(variant != null, "AW-R90 has the expected Resource type")
	if variant == null:
		return false
	var first := variant.create_configuration()
	var second := variant.create_configuration()
	var parts := [&"platform", &"fuselage", &"wing", &"engine"]
	for part in parts:
		var source := variant.get(part) as Resource
		var a := first.get(part) as Resource
		var b := second.get(part) as Resource
		_check(source != null and a != null and b != null and a != b and a != source and b != source, "Independent copies: " + part)
	if failures > 0:
		return false
	_check(first.variant_id == &"aw_r90", "AW-R90 identity")
	_check(first.platform.platform_id == &"aw_r", "AW-R platform")
	_check(first.platform.reserved_variant_ids == [&"aw_r110", &"aw_r90lr"], "Only future variant identifiers reserved")
	_check(not first.platform.fixed_tail_id.is_empty() and not first.platform.fixed_landing_gear_id.is_empty(), "Fixed tail and landing gear selected")
	_check(first.engine.interface_standard == first.wing.engine_interface_standard, "Engine interface matches wing")
	_check(is_equal_approx(first.fuselage.length_m, 32.0), "Fuselage total length")
	_check(is_equal_approx(first.wing.span_m, 25.0), "Wing total span")

	var mounts := first.wing.get_engine_mount_transforms()
	first.wing.extension_half_span_m += 2.0
	_check(first.wing.get_engine_mount_transforms() == mounts, "Wing extension preserves fuselage-relative engine mounts")
	_check(is_equal_approx(first.wing.span_m, 29.0), "Extension updates span")
	_check(mounts.size() == 2, "Two engine mounts")
	_check(mounts[0].origin.is_equal_approx(Vector3(-mounts[1].origin.x, mounts[1].origin.y, mounts[1].origin.z)), "Symmetric engine positions")
	for mount in mounts:
		_check(mount.basis == Basis.IDENTITY, "Identical engine orientation and positive unit scale")

	first.fuselage.central_length_m += 2.0
	_check(is_equal_approx(first.fuselage.length_m, 34.0), "Central section updates length")
	_check(first.fuselage.nose_length_m == variant.fuselage.nose_length_m and first.fuselage.tail_length_m == variant.fuselage.tail_length_m, "Nose and tail proportions preserved")
	first.engine.thrust_kn += 1.0
	first.platform.reserved_variant_ids.append(&"test_only")
	_check(second.fuselage.central_length_m == variant.fuselage.central_length_m, "Other configuration fuselage unaffected")
	_check(second.wing.extension_half_span_m == variant.wing.extension_half_span_m, "Other configuration wing unaffected")
	_check(second.engine.thrust_kn == variant.engine.thrust_kn and first.engine.thrust_kn != variant.engine.thrust_kn, "Engine preset unchanged")
	_check(second.platform.reserved_variant_ids.size() == 2 and variant.platform.reserved_variant_ids.size() == 2, "Platform array isolated")

	var metric: StringName = &"test_metric_kg"
	_check(first.performance.measured.is_empty(), "Untested metrics absent from measured data")
	first.performance.predicted[metric] = 100.0
	_check(not first.performance.measured.has(metric), "Prediction does not create a measurement")
	first.performance.measured[metric] = 95.0
	first.performance.declared[metric] = 98.0
	first.performance.declared_estimated_metrics.append(metric)
	_check(first.performance.predicted[metric] == 100.0 and first.performance.measured[metric] == 95.0, "Declaration preserves prediction and measurement")
	_check(second.performance.predicted.is_empty() and second.performance.measured.is_empty() and second.performance.declared.is_empty(), "Performance isolated between configurations")

	# Round-trip an edited design under user://, never overwrite catalogue files.
	var expected := _snapshot(first)
	var save_path := "user://aircraft_data_foundation_test_%d_%d.tres" % [OS.get_process_id(), Time.get_ticks_usec()]
	var save_error := ResourceSaver.save(first, save_path)
	_check(save_error == OK, "Save editable configuration")
	if save_error == OK:
		var restored := ResourceLoader.load(save_path, "", ResourceLoader.CACHE_MODE_IGNORE) as AircraftConfiguration
		_check(restored != null, "Reload configuration with typed subresources")
		if restored != null:
			var actual := _snapshot(restored)
			for field in expected:
				_check(actual.has(field) and actual[field] == expected[field], "Round-trip: " + field)
			for part in parts:
				var saved := restored.get(part) as Resource
				_check(saved != null and saved != first.get(part) and saved != second.get(part) and saved != variant.get(part), "Reloaded copy: " + part)
		_check(DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path)) == OK, "Remove temporary test save")
	for path in paths:
		_check(not hashes[path].is_empty() and hashes[path] == FileAccess.get_sha256(path), "Unchanged file: " + path)
	return true


func _snapshot(resource: Resource) -> Dictionary:
	var fields := {}
	for property in resource.get_property_list():
		if not (property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and property.usage & PROPERTY_USAGE_STORAGE):
			continue
		var value: Variant = resource.get(property.name)
		if value is Resource:
			value = _snapshot(value)
		elif value is Array or value is Dictionary:
			value = value.duplicate(true)
		fields[property.name] = value
	return fields


func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: " + description)
	else:
		failures += 1
		push_error("FAIL: " + description)
