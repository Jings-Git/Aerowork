extends "res://tests/unit/performance_test_case.gd"


func exercise() -> bool:
	var base := AircraftPerformanceResult.new()
	Service.Geometry.calculate(design.fuselage, design.wing, base)
	near(base.metrics.fuselage_frontal_area_m2, 8.04247719319, "Circular cross section")
	near(base.metrics.fuselage_wetted_area_m2, 258.31531517, "Cylinder and conical ends")
	near(base.metrics.wing_area_m2, 85.712, "Both wings include centreline")
	near(base.metrics.wing_exposed_area_m2, 67.4336, "Exposed trapezoids only")
	near(base.metrics.wing_wetted_area_m2, 134.8672, "Two exposed faces")
	near(base.metrics.aspect_ratio, 7.2918611163, "Aspect ratio")
	near(base.metrics.seat_count, 90, "Usable cabin")
	design.fuselage.length_m = 33
	var longer := calculate()
	check(longer.metrics.fuselage_wetted_area_m2 > base.metrics.fuselage_wetted_area_m2, "Stretch adds surface")
	near(longer.metrics.seat_count, 95, "Seats follow central section")
	design.fuselage.length_m = 32
	design.fuselage.diameter_m = 3.6
	var wider := calculate()
	check(wider.is_valid() and wider.metrics.fuselage_frontal_area_m2 > base.metrics.fuselage_frontal_area_m2, "Decimal upper bound")
	near(wider.metrics.wing_area_m2, 88.1624, "Virtual root extension follows diameter")
	near(wider.metrics.wing_exposed_area_m2, 67.4336, "Fixed exposed planform")
	near(wider.metrics.wing_wetted_area_m2, 134.8672, "Fixed wing surface")
	near(wider.metrics.wing_span_m, 25.4, "Wider body increases total span")
	near(wider.metrics.exposed_wing_span_m, 21.8, "Fixed exposed span")
	near(wider.intermediate_values.wing_mass_kg, 4625, "Fixed wing mass")
	near(wider.metrics.cruise_fuel_flow_kg_h, 1400.509838277, "Wide body cruise")
	design.fuselage.diameter_m = 3.0
	near(calculate().metrics.cruise_fuel_flow_kg_h, 1266.069694108, "Narrow body cruise")
	design.fuselage.diameter_m = 3.60001
	check(not calculate().is_valid(), "Real diameter overflow")
	design.fuselage.diameter_m = 3.2
	var mounts := design.get_engine_mount_transforms()
	design.wing_span_m = 30
	near(calculate().metrics.wing_area_m2, 100.312, "Extension changes area")
	check(design.get_engine_mount_transforms() == mounts, "Fixed mounts")
	design.wing.tip_chord_m = 0
	var old := calculate()
	check(old.has_metric(&"empty_mass_kg") and not old.has_metric(&"total_drag_n"), "Legacy chords unavailable")
	design.wing.tip_chord_m = VARIANT.wing.tip_chord_m
	design.wing.root_chord_m = NAN
	check(not calculate().is_valid(), "Non-finite chord")
	for length_m in [29.0, 36.0]:
		for diameter_m in [3.0, 3.6]:
			for span_m in [18.8 + diameter_m, 26.8 + diameter_m]:
				design = VARIANT.create_configuration()
				design.fuselage.length_m = length_m
				design.fuselage.diameter_m = diameter_m
				design.wing_span_m = span_m
				near(design.wing_span_m, span_m, "Span boundary retained")
				check(calculate().is_valid(), "AW-R limits %.1f / %.1f / %.1f" % [length_m, diameter_m, span_m])
	return true
