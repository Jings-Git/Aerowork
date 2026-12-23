class_name AircraftPerformanceService
extends RefCounted
## Pure entry points. Model and condition resources are supplied by the caller.

const Geometry = preload("geometry_model.gd")
const Mass = preload("mass_model.gd")
const Atmosphere = preload("atmosphere_model.gd")
const FlightSpeed = preload("flight_speed_model.gd")
const Aero = preload("aerodynamic_model.gd")
const EngineModel = preload("engine_performance_model.gd")
const Fuel = preload("fuel_consumption_model.gd")

const DESIGN_METRICS := [
	&"wing_span_m", &"exposed_wing_span_m",
	&"fuselage_frontal_area_m2", &"fuselage_wetted_area_m2", &"wing_area_m2", &"wing_exposed_area_m2",
	&"wing_wetted_area_m2", &"aspect_ratio", &"seat_count", &"estimated_structure_mass_kg",
	&"installed_engine_mass_kg", &"empty_mass_kg", &"total_thrust_kn", &"fuel_flow_kg_h",
]
const CRUISE_METRICS := [
	&"altitude_m", &"air_temperature_k", &"air_pressure_pa", &"air_density_kg_m3",
	&"mach_number", &"true_airspeed_m_s", &"true_airspeed_km_h",
	&"payload_mass_kg", &"fuel_mass_kg", &"total_mass_kg", &"weight_n", &"dynamic_pressure_pa",
	&"lift_coefficient", &"parasite_drag_coefficient", &"induced_drag_coefficient",
	&"wave_drag_coefficient", &"wave_drag_n",
	&"total_drag_coefficient", &"parasite_drag_n", &"induced_drag_n", &"total_drag_n",
	&"lift_to_drag_ratio", &"required_cruise_thrust_n", &"required_thrust_per_engine_n",
	&"cruise_fuel_flow_kg_h", &"cruise_fuel_kg_km", &"cruise_fuel_kg_seat_km",
]


static func calculate_design(configuration: AircraftConfiguration, model: AircraftPerformanceModelConfig,
		capture_steps := false) -> AircraftPerformanceResult:
	var result := _design(configuration, model, capture_steps)
	_mark_missing(result, CRUISE_METRICS, &"performance.no_flight_condition")
	return result


static func calculate(configuration: AircraftConfiguration, condition: AircraftFlightCondition,
		model: AircraftPerformanceModelConfig, capture_steps := false) -> AircraftPerformanceResult:
	var result := _design(configuration, model, capture_steps)
	if not condition:
		result.fail(&"performance.no_flight_condition")
	elif configuration and model:
		Mass.loaded(condition, result)
		Atmosphere.calculate(condition, result)
		FlightSpeed.calculate(condition, result)
		Aero.calculate(configuration, model, result)
		EngineModel.cruise(configuration.engine, result)
		Fuel.calculate(result)
	_mark_missing(result, CRUISE_METRICS)
	return result


static func _design(configuration: AircraftConfiguration, model: AircraftPerformanceModelConfig,
		capture_steps: bool) -> AircraftPerformanceResult:
	var result := AircraftPerformanceResult.new()
	result.capture_steps = capture_steps
	if not configuration or not model or not configuration.platform:
		result.fail(&"performance.missing_design_or_model")
	else:
		Geometry.calculate(configuration.fuselage, configuration.wing, result)
		EngineModel.installation(configuration.wing, configuration.engine, result)
		Mass.empty(configuration, model, result)
	_mark_missing(result, DESIGN_METRICS)
	return result


static func _mark_missing(result: AircraftPerformanceResult, keys: Array,
		reason: StringName = &"performance.invalid_dependency") -> void:
	for key in keys:
		if not result.has_metric(key) and not result.unavailable_metrics.has(key):
			result.unavailable_metrics[key] = reason
