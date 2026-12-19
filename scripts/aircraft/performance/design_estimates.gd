extends RefCounted
## Fictional game estimates only. No measurements or batch declarations are inferred.


static func update(config: AircraftConfiguration) -> void:
	var body := config.fuselage
	var engines := config.wing.get_engine_mount_transforms().size()
	var predicted := config.performance.predicted
	# Prototype mass budget in kg: fixed systems, shell per length × diameter,
	# wing per metre of span, plus installed engines.
	predicted[&"empty_mass_kg"] = 6500.0 + 78.0 * body.length_m * body.diameter_m \
			+ 185.0 * config.wing.span_m + engines * config.engine.mass_kg
	# Catalogue ratings at the reference condition, summed across mounts.
	predicted[&"total_thrust_kn"] = engines * config.engine.thrust_kn
	predicted[&"fuel_flow_kg_h"] = engines * config.engine.base_fuel_consumption_kg_per_hour
