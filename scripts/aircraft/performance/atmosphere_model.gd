extends RefCounted
## Dry ISA, geopotential metres. Pressure follows hydrostatic balance and the ideal gas law.

const METRES_PER_FOOT := 0.3048
const SEA_LEVEL_K := 288.15
const SEA_LEVEL_PA := 101325.0
const LAPSE_K_M := 0.0065
const TROPOPAUSE_M := 11000.0
const MAX_ALTITUDE_M := 20000.0
const GAS_CONSTANT_J_KG_K := 287.05287
const GRAVITY := preload("mass_model.gd").STANDARD_GRAVITY_M_S2


static func feet_to_metres(feet: float) -> float:
	return feet * METRES_PER_FOOT


static func metres_to_feet(metres: float) -> float:
	return metres / METRES_PER_FOOT


static func calculate(condition: AircraftFlightCondition, result: AircraftPerformanceResult) -> void:
	if condition.use_explicit_inputs:
		var density := condition.air_density_kg_m3
		if not is_finite(density) or density <= 0:
			result.fail(&"aero.invalid_air_density")
			return
		result.publish(&"atmosphere.density", {&"air_density_kg_m3": density})
		for key in [&"altitude_m", &"air_temperature_k", &"air_pressure_pa"]:
			result.unavailable_metrics[key] = &"atmosphere.explicit_density"
		return
	var height := feet_to_metres(condition.cruise_altitude_ft)
	if not is_finite(height) or height < 0 or height > MAX_ALTITUDE_M:
		result.fail(&"atmosphere.invalid_altitude")
		return
	# Extend pressure continuously from the tropopause into the isothermal layer.
	var temperature := SEA_LEVEL_K - LAPSE_K_M * minf(height, TROPOPAUSE_M)
	var exponent := GRAVITY / (GAS_CONSTANT_J_KG_K * LAPSE_K_M)
	var pressure := SEA_LEVEL_PA * pow(temperature / SEA_LEVEL_K, exponent)
	if height > TROPOPAUSE_M:
		pressure *= exp(-GRAVITY * (height - TROPOPAUSE_M) / (GAS_CONSTANT_J_KG_K * temperature))
	result.publish(&"atmosphere.isa", {
		&"altitude_m": height, &"air_temperature_k": temperature, &"air_pressure_pa": pressure,
	}, {&"altitude_ft": condition.cruise_altitude_ft})
	result.publish(&"atmosphere.density", {
		&"air_density_kg_m3": pressure / (GAS_CONSTANT_J_KG_K * temperature),
	}, {}, [&"atmosphere.isa"])
