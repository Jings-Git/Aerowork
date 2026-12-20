extends RefCounted
## AW-R dimensions are in metres. The reference wing includes the centreline area.


static func calculate(body: FuselageDefinition, wing: WingDefinition, result: AircraftPerformanceResult) -> void:
	if not body or not wing:
		result.fail(&"geometry.missing_component")
		return
	if not _within(body.length_m, body.LENGTH_RANGE_M) or not _within(body.diameter_m, body.DIAMETER_RANGE_M):
		result.fail(&"geometry.invalid_fuselage_dimensions")
		return
	if not wing.has_valid_span():
		result.fail(&"geometry.invalid_span")
		return
	var radius := body.diameter_m * 0.5
	if body.nose_length_m <= 0 or body.central_length_m <= 0 or body.tail_length_m <= 0:
		result.fail(&"geometry.invalid_fuselage_segments")
		return
	if wing.root_half_span_m <= 0 or wing.extension_half_span_m < 0 or wing.tip_half_span_m <= 0:
		result.fail(&"geometry.invalid_wing_segments")
		return
	# Cylindrical middle plus two cone lateral areas. No internal end caps.
	var nose := sqrt(body.nose_length_m ** 2 + radius ** 2)
	var tail := sqrt(body.tail_length_m ** 2 + radius ** 2)
	result.publish(&"geometry.dimensions", {
		&"wing_span_m": wing.total_span_m(body.diameter_m), &"exposed_wing_span_m": wing.exposed_span_m,
		&"fuselage_frontal_area_m2": PI * radius ** 2,
		&"fuselage_wetted_area_m2": PI * radius * (2 * body.central_length_m + nose + tail),
	}, {
		&"length_m": body.length_m, &"diameter_m": body.diameter_m,
	})
	_seats(body, result)
	_planform(wing, radius, result)


static func _within(value: float, limits: Vector2) -> bool:
	# Match the designer's decimal bounds despite float32 Vector2 storage.
	return is_finite(value) and value >= snappedf(limits.x, 0.1) and value <= snappedf(limits.y, 0.1)


static func _seats(body: FuselageDefinition, result: AircraftPerformanceResult) -> void:
	var front := body.cabin_front_clearance_m
	var rear := body.cabin_rear_clearance_m
	var pitch := body.seat_pitch_m
	var usable := body.central_length_m - front - rear
	if not is_finite(usable) or front < 0 or rear < 0 or usable < 0 or not is_finite(pitch) \
			or pitch <= 0 or body.seats_per_row < 0:
		result.warnings.append(&"geometry.invalid_cabin")
		result.unavailable_metrics[&"seat_count"] = &"geometry.invalid_cabin"
		return
	# Allow only a few double-precision rounding units at an exact row boundary.
	var ratio := usable / pitch
	var rows := floorf(ratio + ratio * 4.0 * 2.220446049250313e-16)
	result.publish(&"geometry.seats", {&"seat_count": rows * body.seats_per_row},
			{&"seat_rows": rows, &"usable_cabin_length_m": usable}, [&"geometry.dimensions"])


static func _planform(wing: WingDefinition, radius: float, result: AircraftPerformanceResult) -> void:
	var a := wing.root_chord_m
	var b := wing.root_end_chord_m
	var c := wing.extension_end_chord_m
	var d := wing.tip_chord_m
	for chord in [a, b, c, d]:
		if not is_finite(chord) or chord <= 0:
			result.fail(&"geometry.missing_or_invalid_chord")
			return
	# Both halves together cancel the 1/2 in each trapezoid.
	var root := (a + b) * wing.root_half_span_m
	var extension := (b + c) * wing.extension_half_span_m
	var tip := (c + d) * wing.tip_half_span_m
	var exposed := root + extension + tip
	# Extend the linear root taper to the centreline for reference coefficients only.
	var centre_chord := a + (a - b) * radius / wing.root_half_span_m
	var virtual_area := radius * (a + centre_chord)
	if centre_chord <= 0:
		result.fail(&"geometry.invalid_centre_chord")
		return
	var area := exposed + virtual_area
	if not is_finite(area) or not is_finite(exposed) or area <= 0 or exposed <= 0:
		result.fail(&"geometry.invalid_wing_area")
		return
	result.publish(&"geometry.planform", {
		&"wing_area_m2": area, &"wing_exposed_area_m2": exposed,
		&"wing_wetted_area_m2": 2 * exposed, &"aspect_ratio": result.metrics[&"wing_span_m"] ** 2 / area,
	}, {
		&"virtual_wing_area_m2": virtual_area,
		&"root_area_m2": root, &"extension_area_m2": extension, &"tip_area_m2": tip,
	}, [&"geometry.dimensions"])
