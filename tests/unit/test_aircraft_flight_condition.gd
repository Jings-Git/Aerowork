extends "res://tests/unit/performance_test_case.gd"

const Atmosphere = preload("res://scripts/aircraft/performance/atmosphere_model.gd")
const Speed = preload("res://scripts/aircraft/performance/flight_speed_model.gd")


func exercise() -> bool:
	var baseline := calculate()
	near(baseline.metrics.altitude_m, 10668, "35,000 ft in metres")
	near(baseline.metrics.air_temperature_k, 218.808, "Reference temperature")
	near(baseline.metrics.air_pressure_pa, 23842.272921, "Reference pressure")
	near(baseline.metrics.air_density_kg_m3, 0.37959682, "Reference density")
	near(baseline.metrics.true_airspeed_m_s, 289, "Mach setting times fixed speed")
	near(baseline.metrics.true_airspeed_km_h, 1040.4, "TAS in km/h")
	near(baseline.metrics.dynamic_pressure_pa, 15852.152986, "Reference dynamic pressure")
	check(baseline.warnings.has(&"speed.fixed_reference_no_compressibility"), "Model limitation recorded")
	near(Speed.m_s_to_knots(Speed.knots_to_m_s(225)), 225, "Knot conversion round trip")
	near(Speed.knots_to_m_s(100), 51.4444444444, "100 kt in m/s")
	condition.cruise_mach = 0.75
	var slower := calculate()
	near(slower.metrics.true_airspeed_m_s, 255, "Mach edit")
	check(slower.metrics.cruise_fuel_flow_kg_h != baseline.metrics.cruise_fuel_flow_kg_h, "Mach affects flow")
	condition.cruise_mach = 0.85
	# Standard atmosphere values at geopotential heights, rounded to table precision.
	for row in [[0.0, 288.15, 101325.0, 1.225], [5000.0, 255.65, 54019.89, 0.736116],
			[11000.0, 216.65, 22632.04, 0.363918], [20000.0, 216.65, 5474.88, 0.088035]]:
		condition.cruise_altitude_ft = Atmosphere.metres_to_feet(row[0])
		var point := calculate()
		check(point.is_valid(), "Valid ISA point %s m" % row[0])
		near(point.metrics.air_temperature_k, row[1], "Temperature")
		check(absf(point.metrics.air_pressure_pa - row[2]) < 0.02, "Pressure within 0.02 Pa")
		check(absf(point.metrics.air_density_kg_m3 - row[3]) < 0.000001, "Density within table tolerance")
		near(point.metrics.true_airspeed_m_s, 289, "Altitude leaves game TAS fixed")
		check(point.metrics.cruise_fuel_flow_kg_h != baseline.metrics.cruise_fuel_flow_kg_h, "Height affects cruise")
	condition.cruise_altitude_ft = Atmosphere.metres_to_feet(10999.999)
	var below := calculate().metrics
	condition.cruise_altitude_ft = Atmosphere.metres_to_feet(11000.001)
	var above := calculate().metrics
	check(below.air_pressure_pa > above.air_pressure_pa and below.air_pressure_pa - above.air_pressure_pa < 0.01,
			"Continuous pressure across 11 km")
	check(absf(above.air_density_kg_m3 - below.air_density_kg_m3) < 0.000001, "Continuous density")
	for invalid in [-1.0, 66000.0, INF, NAN]:
		condition.cruise_altitude_ft = invalid
		var rejected := calculate()
		check(not rejected.is_valid() and not rejected.has_metric(&"cruise_fuel_flow_kg_h"), "Reject height")
	condition.cruise_altitude_ft = 35000
	for invalid in [0.0, -1.0, INF, NAN]:
		condition.cruise_mach = invalid
		check(not calculate().has_metric(&"dynamic_pressure_pa"), "Reject Mach")
	condition.use_explicit_inputs = true
	condition.air_density_kg_m3 = 0.4
	condition.true_airspeed_m_s = 200
	var explicit := calculate()
	near(explicit.metrics.cruise_fuel_flow_kg_h, 914.375453738, "Original direct-input cruise point")
	check(explicit.is_valid() and not explicit.has_metric(&"altitude_m"), "Explicit mode skips ISA and Mach")
	return true
