extends SubViewportContainer
## Assign configuration before adding to the UI, or call refresh() after editing it.
const Geometry = preload("res://scripts/aircraft/geometry/aircraft_geometry.gd")
const DEFAULT_VARIANT = preload("res://data/aircraft/variants/aw_r90.tres")

@export var configuration: AircraftConfiguration
## Optional fixed framing for comparing dimensions during editing.
var framing_extent_m := 0.0
var _yaw: float
var _pitch: float
var _zoom: float

@onready var camera: Camera3D = $Viewport/Camera
@onready var aircraft: Node3D = $Viewport/Aircraft


func _ready() -> void:
	if configuration == null:
		configuration = DEFAULT_VARIANT.create_configuration()
	reset_view()
	refresh()
	resized.connect(_update_camera)


func refresh() -> void:
	for child in aircraft.get_children():
		child.free()
	Geometry.new().build(aircraft, configuration)
	_update_camera()


func reset_view() -> void:
	_yaw = -0.70
	_pitch = 0.56
	_zoom = 1.0
	_update_camera()


func _update_camera() -> void:
	var body := configuration.fuselage
	var extent := maxf(body.length_m, configuration.wing.span_m)
	var target := Vector3.BACK * (body.tail_length_m - body.nose_length_m) * 0.5
	var direction := Vector3(sin(_yaw) * cos(_pitch), sin(_pitch), -cos(_yaw) * cos(_pitch))
	var frame := framing_extent_m if framing_extent_m > 0 else extent * 1.08
	camera.size = frame * maxf(1.0, size.y / maxf(size.x, 1.0)) / _zoom
	camera.look_at_from_position(target + direction * extent * 2.0, target)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_yaw += event.relative.x * 0.01
		_pitch = clampf(_pitch + event.relative.y * 0.01, -1.5, 1.5)
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				_zoom = minf(_zoom * 1.12, 5.0)
			MOUSE_BUTTON_WHEEL_DOWN:
				_zoom = maxf(_zoom / 1.12, 0.4)
			MOUSE_BUTTON_RIGHT:
				reset_view()
			_:
				return
	elif event is InputEventKey and event.pressed and event.keycode == KEY_R:
		refresh()
		reset_view()
	else:
		return
	_update_camera()
	accept_event()
