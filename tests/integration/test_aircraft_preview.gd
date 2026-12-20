extends SceneTree

const PREVIEW = preload("res://scenes/aircraft/aircraft_preview/aircraft_preview.tscn")
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var completed := _test_preview()
	quit(0 if completed and failures == 0 else 1)


func _test_preview() -> bool:
	var preview = PREVIEW.instantiate()
	root.add_child(preview)
	var plane: Node3D = preview.aircraft
	var config: AircraftConfiguration = preview.configuration
	var mounts := config.get_engine_mount_transforms()
	var nose: float = plane.get_node("NoseCockpit/Tip").position.z
	var tail: float = plane.get_node("Tail/Cone").mesh.height
	var wing_root: AABB = plane.get_node("RightWing/Root").get_aabb()
	var tip: Vector3 = plane.get_node("RightWing/Wingtip").position
	for iteration in 2:
		var left := plane.get_node("LeftEngine") as Node3D
		var right := plane.get_node("RightEngine") as Node3D
		_check(left.transform == mounts[0] and right.transform == mounts[1], "Fixed engine mounts")
		_check(left.basis == Basis.IDENTITY and right.basis == left.basis, "Same orientation")
		for part in left.get_children():
			var peer = right.get_node(NodePath(part.name))
			_check(part.mesh == peer.mesh and part.transform == peer.transform, "Shared geometry " + part.name)
		var unit_scale := true
		for node in plane.find_children("*", "Node3D", true, false):
			if not node.scale.is_equal_approx(Vector3.ONE):
				unit_scale = false
		_check(unit_scale, "All nodes use unit scale")
		for section in ["Root", "Extension", "Wingtip"]:
			var a := plane.get_node("LeftWing/" + section) as MeshInstance3D
			var b := plane.get_node("RightWing/" + section) as MeshInstance3D
			var bounds_a := a.global_transform * a.get_aabb()
			var bounds_b := b.global_transform * b.get_aabb()
			_check(bounds_a.size.is_equal_approx(bounds_b.size) and bounds_a.get_center().is_equal_approx(bounds_b.get_center().bounce(Vector3.RIGHT)), "Symmetric " + section)
		var front := plane.get_node("NoseCockpit/Tip") as MeshInstance3D
		var rear := plane.get_node("Tail/Cone") as MeshInstance3D
		var length := (rear.global_transform * rear.get_aabb()).end.z - (front.global_transform * front.get_aabb()).position.z
		_check(is_equal_approx(length, config.fuselage.length_m), "Configured total length")
		var end := plane.get_node("RightWing/Wingtip") as MeshInstance3D
		_check(is_equal_approx((end.global_transform * end.get_aabb()).end.x * 2, config.wing_span_m), "Configured span")
		if iteration == 0:
			config.fuselage.central_length_m += 4.0
			config.wing.extension_half_span_m += 2.0
			preview.refresh()
	_check(plane.get_node("NoseCockpit/Tip").position.z == nose and plane.get_node("Tail/Cone").mesh.height == tail, "Fixed end sections")
	_check(plane.get_node("RightWing/Root").get_aabb() == wing_root, "Fixed wing root")
	_check(is_equal_approx(plane.get_node("RightWing/Wingtip").position.x, tip.x + 2.0), "Tip moves outward")
	var gear_x: float = plane.get_node("RightGear").position.x
	config.fuselage.diameter_m = 3.6
	preview.refresh()
	var wall: Node3D = plane.get_node("RightWing")
	_check(is_equal_approx(wall.position.x, 1.8), "Wing starts on right fuselage wall")
	_check(is_equal_approx(plane.get_node("LeftWing").position.x, -1.8), "Left wing mirrors wall")
	_check(plane.get_node("RightWing/Root").get_aabb() == wing_root, "Diameter leaves root shape intact")
	var root_panel := plane.get_node("RightWing/Root") as MeshInstance3D
	var vertices: PackedVector3Array = root_panel.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var max_z := -INF
	var min_z := INF
	for vertex in vertices:
		if is_zero_approx(vertex.x):
			max_z = maxf(max_z, vertex.z)
			min_z = minf(min_z, vertex.z)
	_check(is_equal_approx(max_z - min_z, config.wing.root_chord_m), "Rendered root chord from planform")
	_check(is_equal_approx(plane.get_node("RightEngine").position.x, 4.0)
			and is_equal_approx(plane.get_node("LeftEngine").position.x, -4.0), "Both engines translate with roots")
	_check(is_equal_approx(plane.get_node("RightPylon").position.x, 4.0), "Pylon follows engine")
	_check(plane.get_node("RightGear").position.x == gear_x, "Gear track independent of mount")
	var camera: Camera3D = preview.camera
	var initial := camera.transform
	var size := camera.size
	var drag := InputEventMouseMotion.new()
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	drag.relative = Vector2(60, 25)
	preview._gui_input(drag)
	_check(camera.transform != initial, "Orbit")
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	preview._gui_input(wheel)
	_check(camera.size < size, "Zoom")
	wheel.button_index = MOUSE_BUTTON_RIGHT
	preview._gui_input(wheel)
	_check(camera.transform == initial and camera.size == size, "Reset")
	preview.free()
	return true


func _check(ok: bool, label: String) -> void:
	if ok:
		print("PASS: " + label)
	else:
		failures += 1
		push_error("FAIL: " + label)
