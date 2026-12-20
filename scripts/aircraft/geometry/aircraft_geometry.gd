extends RefCounted
## Fictional placeholder proportions. All lengths derive from configuration in metres.
var white := _paint("e1edf4")
var silver := _paint("9bafc2")
var blue := _paint("1665b4")
var aqua := _paint("28cdd1")
var dark := _paint("142337")
var radius: float


func build(root: Node3D, config: AircraftConfiguration) -> void:
	var body := config.fuselage
	radius = body.diameter_m * 0.5
	var half := body.central_length_m * 0.5
	_tube(root, "CentralFuselage", radius, radius, body.central_length_m, Vector3.ZERO, white)
	var nose := _group(root, "NoseCockpit", Vector3.FORWARD * half)
	var n := body.nose_length_m
	_tube(nose, "Forebody", radius * 0.92, radius, n * 0.45, Vector3.FORWARD * n * 0.225, white)
	_tube(nose, "Cockpit", radius * 0.56, radius * 0.92, n * 0.3, Vector3.FORWARD * n * 0.6, white)
	_tube(nose, "Radome", radius * 0.32, radius * 0.56, n * 0.18, Vector3.FORWARD * n * 0.84, white)
	_tube(nose, "Tip", radius * 0.12, radius * 0.32, n * 0.07, Vector3.FORWARD * n * 0.965, white)
	var glass := SphereMesh.new()
	glass.radius = radius * 0.69
	glass.height = radius * 0.8
	_mesh(nose, "Windshield", glass, Vector3(0, radius * 0.48, -n * 0.61), dark)
	var tail := _group(root, "Tail", Vector3.BACK * half)
	var t := body.tail_length_m
	_tube(tail, "Cone", radius, 0, t, Vector3.BACK * t * 0.5, white)
	var fin := _panel(tail, "Fin", Vector3.BACK * t * 0.51, Vector3(t * 0.74, 0, t * 0.37), t * 0.68, t * 0.22, blue)
	fin.rotation.z = PI * 0.5
	_gear(root, "NoseGear", Vector3(0, -radius * 0.8, -half - n * 0.24))
	var mounts := config.get_engine_mount_transforms()
	var engine := _engine(root, mounts[0], config.engine.nacelle_radius_m)
	var other := engine.duplicate() as Node3D
	other.name = "RightEngine"
	root.add_child(other)
	other.transform = mounts[1]
	for side in [-1, 1]:
		var label := "Left" if side < 0 else "Right"
		_panel(tail, label + "Stabilizer", Vector3.BACK * t * 0.6, Vector3(side * t * 0.68, t * 0.09, t * 0.28), t * 0.42, t * 0.14, silver)
		_windows(root, label, side, body)
		_wing(root, label, side, config.wing, mounts[1 if side > 0 else 0].origin)


func _windows(root: Node3D, label: String, side: int, body: FuselageDefinition) -> void:
	var cabin := body.central_length_m - body.cabin_front_clearance_m - body.cabin_rear_clearance_m
	if body.window_spacing_m <= 0:
		return
	var count := floori(cabin / body.window_spacing_m)
	var pane := SphereMesh.new()
	pane.radius = body.window_spacing_m * 0.18
	pane.height = pane.radius * 2.6
	pane.radial_segments = 12
	pane.rings = 6
	var row := _group(root, label + "Windows", Vector3(side * radius * 0.96, radius * 0.19, body.cabin_front_clearance_m - body.central_length_m * 0.5))
	for i in count:
		_mesh(row, "Window%d" % i, pane, Vector3.BACK * (i + 0.5) * body.window_spacing_m, dark)


func _wing(root: Node3D, label: String, side: int, wing: WingDefinition, mount: Vector3) -> void:
	# Begin at the wall, retaining the original baseline sweep station.
	var wing_root := _group(root, label + "Wing", Vector3(side * radius, 0, 0.448))
	var start := Vector3.ZERO
	var inner := Vector3(side * wing.root_half_span_m, 0, wing.root_half_span_m * 0.28)
	var outer := inner + Vector3(side, 0.09, 0.43) * wing.extension_half_span_m
	var tip := outer + Vector3(side, 0.32, 0.55) * wing.tip_half_span_m
	_panel(wing_root, "Root", start, inner, wing.root_chord_m, wing.root_end_chord_m, silver, 0.104)
	_panel(wing_root, "Extension", inner, outer - inner, wing.root_end_chord_m, wing.extension_end_chord_m, white, 0.104)
	_panel(wing_root, "Wingtip", outer, tip - outer, wing.extension_end_chord_m, wing.tip_chord_m, aqua, 0.104)
	var pylon := BoxMesh.new()
	pylon.size = Vector3(0.256, wing_root.position.y - mount.y, 2.048)
	_mesh(root, label + "Pylon", pylon, mount + Vector3(0, pylon.size.y * 0.5, 0.72), silver)
	# Fixed gear track at the original AW-R station, independent of engine position.
	_gear(root, label + "Gear", Vector3(side * 2.394, -radius * 0.28, radius))


func _engine(root: Node3D, mount: Transform3D, r: float) -> Node3D:
	var engine := _group(root, "LeftEngine", mount.origin)
	engine.transform = mount
	_tube(engine, "Nacelle", r, r * 0.82, r * 3.4, Vector3.ZERO, blue)
	_tube(engine, "Lip", r, r, r * 0.18, Vector3.FORWARD * r * 1.79, silver)
	_tube(engine, "Intake", r * 0.88, r * 0.88, r * 0.05, Vector3.FORWARD * r * 1.89, dark)
	_tube(engine, "Hub", 0, r * 0.22, r * 0.36, Vector3.FORWARD * r * 2.08, silver)
	_tube(engine, "Exhaust", r * 0.68, r * 0.52, r * 0.6, Vector3.BACK * r * 2, dark)
	return engine


func _gear(root: Node3D, label: String, anchor: Vector3) -> void:
	var gear := _group(root, label, anchor)
	var drop := radius * 1.65 + anchor.y
	var strut := CylinderMesh.new()
	strut.top_radius = radius * 0.065
	strut.bottom_radius = strut.top_radius
	strut.height = drop
	_mesh(gear, "Strut", strut, Vector3.DOWN * drop * 0.5, silver)
	for side in [-1, 1]:
		var wheel := CylinderMesh.new()
		wheel.top_radius = radius * 0.24
		wheel.bottom_radius = wheel.top_radius
		wheel.height = radius * 0.16
		_mesh(gear, "Wheel%d" % side, wheel, Vector3(side * wheel.height, -drop, 0), dark).rotation.z = PI * 0.5


func _tube(parent: Node3D, label: String, front: float, rear: float, length: float, center: Vector3, paint: Material) -> void:
	var tube := CylinderMesh.new()
	tube.top_radius = front
	tube.bottom_radius = rear
	tube.height = length
	_mesh(parent, label, tube, center, paint).rotation.x = -PI * 0.5


# Join two rectangular chord sections. Reverse triangle winding on the left.
func _panel(parent: Node3D, label: String, start: Vector3, delta: Vector3, inner: float, outer: float, paint: Material, half_thickness := 0.0) -> Node3D:
	if half_thickness == 0:
		half_thickness = radius * 0.065
	var points: Array[Vector3] = []
	for end in 2:
		var chord := inner if end == 0 else outer
		for corner in [Vector2(-1,-1), Vector2(1,-1), Vector2(1,1), Vector2(-1,1)]:
			points.append(delta * end + Vector3(0, corner.x * half_thickness, corner.y * chord * 0.5))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for face in [[0,1,2,3], [7,6,5,4], [0,4,5,1], [1,5,6,2], [2,6,7,3], [3,7,4,0]]:
		if delta.x < 0:
			face.reverse()
		for index in [0,1,2,0,2,3]:
			surface.add_vertex(points[face[index]])
	surface.generate_normals()
	return _mesh(parent, label, surface.commit(), start, paint)


func _group(parent: Node3D, label: String, pos: Vector3) -> Node3D:
	var node := Node3D.new()
	node.name = label
	node.position = pos
	parent.add_child(node)
	return node


func _mesh(parent: Node3D, label: String, shape: Mesh, pos: Vector3, paint: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = shape
	node.material_override = paint
	node.position = pos
	parent.add_child(node)
	return node


func _paint(color: String) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(color)
	return material
