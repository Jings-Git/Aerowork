extends RefCounted
## Game convention. The Mach setting is independent of ambient temperature.
const REFERENCE_SPEED_M_S := 340.0
const KM_H_PER_M_S := 3.6
const METRES_PER_NAUTICAL_MILE := 1852.0
const SECONDS_PER_HOUR := 3600.0


static func knots_to_m_s(knots: float) -> float:
	return knots * METRES_PER_NAUTICAL_MILE / SECONDS_PER_HOUR


static func m_s_to_knots(speed: float) -> float:
	return speed * SECONDS_PER_HOUR / METRES_PER_NAUTICAL_MILE


static func calculate(condition: AircraftFlightCondition, result: AircraftPerformanceResult) -> void:
	var speed := condition.true_airspeed_m_s
	if not condition.use_explicit_inputs:
		if not is_finite(condition.cruise_mach) or condition.cruise_mach <= 0:
			result.fail(&"speed.invalid_mach")
			return
		speed = condition.cruise_mach * REFERENCE_SPEED_M_S
	if not is_finite(speed) or speed <= 0:
		result.fail(&"aero.invalid_airspeed")
		return
	result.publish(&"speed.true_airspeed", {
		&"mach_number": speed / REFERENCE_SPEED_M_S,
		&"true_airspeed_m_s": speed, &"true_airspeed_km_h": speed * KM_H_PER_M_S,
	}, {&"reference_speed_m_s": REFERENCE_SPEED_M_S})
	result.warnings.append(&"speed.fixed_reference_no_compressibility")
