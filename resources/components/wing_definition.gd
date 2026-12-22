class_name WingDefinition
extends Resource
## Fictional game-balance dimensions in metres, measured from the fuselage side.

const MIN_EXPOSED_M := 18.8
const MAX_EXPOSED_M := 26.8
const SPAN_EPSILON_M := 1e-9

# Old .tres drafts stored centreline-based roots and engine mount X.
@export_storage var wall_mounted := false
@export_storage var legacy_exposed_limit_m := 0.0

@export var component_id: StringName
@export var display_name: String
@export var root_half_span_m: float
@export var extension_half_span_m: float
@export var tip_half_span_m: float
@export var engine_interface_standard: StringName
## X is the positive offset from the right wall. Y and Z remain fuselage-relative.
## This anchor is independent of wing extension and total span.
@export var right_engine_mount_m: Vector3

@export_group("Manufacturing")
## Null selections are valid for legacy drafts and unconfigured presets.
@export var material: AircraftMaterialDefinition
@export var technology: ComponentTechnologyDefinition

@export_group("Planform")
## Positive chord at the side of the fuselage. Sets the exposed root panel area.
@export_range(0.001, 20, 0.001, "or_greater", "suffix:m") var root_chord_m: float
## Positive chord at the root/extension joint. Affects both panels' areas.
@export_range(0.001, 20, 0.001, "or_greater", "suffix:m") var root_end_chord_m: float
## Positive chord at the extension/tip joint. Affects both panels' areas.
@export_range(0.001, 20, 0.001, "or_greater", "suffix:m") var extension_end_chord_m: float
## Positive outer chord. Increasing it adds tip area and wetted surface.
@export_range(0.001, 20, 0.001, "or_greater", "suffix:m") var tip_chord_m: float

var exposed_span_m: float:
	get:
		return 2.0 * (root_half_span_m + extension_half_span_m + tip_half_span_m)


func total_span_m(diameter_m: float) -> float:
	return exposed_span_m + diameter_m


func has_valid_span() -> bool:
	if not wall_mounted or not is_finite(exposed_span_m):
		return false
	if exposed_span_m >= MIN_EXPOSED_M - SPAN_EPSILON_M and exposed_span_m <= MAX_EXPOSED_M + SPAN_EPSILON_M:
		return true
	# Only the exact old boundary stored on migration can exceed the new limits.
	return absf(exposed_span_m - legacy_exposed_limit_m) <= SPAN_EPSILON_M \
			and exposed_span_m >= 18.4 - SPAN_EPSILON_M and exposed_span_m <= 27.0 + SPAN_EPSILON_M


func span_limits_m(diameter_m: float) -> Vector2:
	var limits := Vector2(MIN_EXPOSED_M, MAX_EXPOSED_M)
	if legacy_exposed_limit_m > 0 and has_valid_span():
		limits.x = minf(limits.x, exposed_span_m)
		limits.y = maxf(limits.y, exposed_span_m)
	return limits + Vector2.ONE * diameter_m


func set_total_span_m(value: float, diameter_m: float) -> void:
	if absf(value - total_span_m(diameter_m)) <= SPAN_EPSILON_M:
		return
	legacy_exposed_limit_m = 0.0
	var exposed := clampf(value - diameter_m, MIN_EXPOSED_M, MAX_EXPOSED_M)
	extension_half_span_m = exposed * 0.5 - root_half_span_m - tip_half_span_m


func get_engine_mount_transforms(diameter_m: float) -> Array[Transform3D]:
	var right := right_engine_mount_m
	right.x += diameter_m * 0.5
	var left := right
	left.x = -right.x
	return [Transform3D(Basis.IDENTITY, left), Transform3D(Basis.IDENTITY, right)]


## Call only on an isolated old AW-R draft. Preserve its designed tip-to-tip span.
func migrate_from_centreline(diameter_m: float, standard: WingDefinition) -> bool:
	if wall_mounted:
		return has_valid_span()
	var old_span := exposed_span_m
	if component_id != standard.component_id or not is_finite(old_span) or old_span < 22 or old_span > 30:
		return false
	# The first 1.6 m of the old 4 m root lay inside the baseline body.
	const OLD_RADIUS_M := 1.6
	if root_half_span_m <= OLD_RADIUS_M or extension_half_span_m < 0 or tip_half_span_m <= 0:
		return false
	if root_chord_m == 0 and root_end_chord_m == 0 and extension_end_chord_m == 0 and tip_chord_m == 0:
		root_chord_m = standard.root_chord_m
		root_end_chord_m = standard.root_end_chord_m
		extension_end_chord_m = standard.extension_end_chord_m
		tip_chord_m = standard.tip_chord_m
	else:
		root_chord_m = lerpf(root_chord_m, root_end_chord_m, OLD_RADIUS_M / root_half_span_m)
	root_half_span_m -= OLD_RADIUS_M
	right_engine_mount_m.x -= OLD_RADIUS_M
	extension_half_span_m = (old_span - diameter_m) * 0.5 - root_half_span_m - tip_half_span_m
	wall_mounted = true
	if not has_valid_span():
		legacy_exposed_limit_m = exposed_span_m
	return has_valid_span() and extension_half_span_m >= 0
