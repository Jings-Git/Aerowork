extends RefCounted
## Instantaneous still-air cruise demand, without mission phases or reserve.

const SECONDS_PER_HOUR := 3600.0
const METRES_PER_KM := 1000.0


static func calculate(result: AircraftPerformanceResult) -> void:
	var inputs := result.intermediate_values
	if not inputs.has(&"cruise_fuel_flow_kg_s"):
		return
	var hourly := inputs[&"cruise_fuel_flow_kg_s"] * SECONDS_PER_HOUR
	var speed := inputs[&"true_airspeed_m_s"] * SECONDS_PER_HOUR / METRES_PER_KM
	if not is_finite(speed) or speed <= 0 or hourly <= 0:
		result.fail(&"fuel.invalid_cruise_rate")
		return
	var per_km := hourly / speed
	if not result.publish(&"fuel.cruise", {
		&"cruise_fuel_flow_kg_h": hourly, &"cruise_fuel_kg_km": per_km,
	}, {&"true_airspeed_km_h": speed}, [&"engine.fuel_rate", &"aero.dynamic_pressure"]):
		return
	if not result.has_metric(&"seat_count") or result.metrics[&"seat_count"] <= 0:
		result.unavailable_metrics[&"cruise_fuel_kg_seat_km"] = &"fuel.no_usable_seats"
		return
	result.publish(&"fuel.per_seat", {
		&"cruise_fuel_kg_seat_km": per_km / result.metrics[&"seat_count"],
	}, {}, [&"fuel.cruise", &"geometry.seats"])
