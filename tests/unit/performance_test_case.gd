extends SceneTree
## Shared headless runner. Every suite edits its own resources.
const Service = preload("res://scripts/aircraft/performance/aircraft_performance_service.gd")
const VARIANT = preload("res://data/aircraft/variants/aw_r90.tres")
const MODEL = preload("res://data/aircraft/performance/aw_r_performance_model.tres")
const CONDITION = preload("res://data/aircraft/performance/conditions/aw_r_reference_cruise.tres")

var design: AircraftConfiguration = VARIANT.create_configuration()
var model := MODEL.duplicate(true) as AircraftPerformanceModelConfig
var condition := CONDITION.duplicate(true) as AircraftFlightCondition
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var completed := exercise()
	check(completed, "Suite reached the end")
	print("Aircraft performance: %d failure(s)" % failures)
	quit(0 if completed and failures == 0 else 1)


func exercise() -> bool:
	return false


func calculate() -> AircraftPerformanceResult:
	return Service.calculate(design, condition, model)


func check(ok: bool, label: String) -> void:
	if ok:
		print("PASS: " + label)
	else:
		failures += 1
		push_error("FAIL: " + label)


func near(actual: float, expected: float, label: String) -> void:
	check(absf(actual - expected) <= maxf(1e-10, absf(expected) * 1e-8),
			"%s (got %.12f, expected %.12f)" % [label, actual, expected])
