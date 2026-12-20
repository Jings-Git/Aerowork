class_name WingDefinition
extends Resource
## Fictional game-balance dimensions in metres, measured from the fuselage centreline.

const SPAN_RANGE_M := Vector2(22, 30)

@export var component_id: StringName
@export var display_name: String
@export var root_half_span_m: float
@export var extension_half_span_m: float
@export var tip_half_span_m: float
@export var engine_interface_standard: StringName
## Right mount in fuselage coordinates: +X right, +Y up, -Z forward.
## This anchor is independent of wing extension and total span.
@export var right_engine_mount_m: Vector3

@export_group("Planform")
## Positive centreline chord. Increases reference area and partly overlaps the fuselage.
@export_range(0.001, 20, 0.001, "or_greater", "suffix:m") var root_chord_m: float
## Positive chord at the root/extension joint. Affects both panels' areas.
@export_range(0.001, 20, 0.001, "or_greater", "suffix:m") var root_end_chord_m: float
## Positive chord at the extension/tip joint. Affects both panels' areas.
@export_range(0.001, 20, 0.001, "or_greater", "suffix:m") var extension_end_chord_m: float
## Positive outer chord. Increasing it adds tip area and wetted surface.
@export_range(0.001, 20, 0.001, "or_greater", "suffix:m") var tip_chord_m: float

var span_m: float:
	get:
		return 2.0 * (root_half_span_m + extension_half_span_m + tip_half_span_m)
	set(value):
		extension_half_span_m = clampf(value, SPAN_RANGE_M.x, SPAN_RANGE_M.y) * 0.5 - root_half_span_m - tip_half_span_m


func get_engine_mount_transforms() -> Array[Transform3D]:
	var left_mount := right_engine_mount_m
	left_mount.x = -left_mount.x
	# Identical basis on both sides: same orientation and positive unit scale.
	return [Transform3D(Basis.IDENTITY, left_mount), Transform3D(Basis.IDENTITY, right_engine_mount_m)]
