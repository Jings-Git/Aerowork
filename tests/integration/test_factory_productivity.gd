extends SceneTree

const Service = preload("res://scripts/aircraft/cost/aircraft_cost_estimation_service.gd")
const MODEL = preload("res://data/aircraft/cost/aw_r_cost_model.tres")
const VARIANT = preload("res://data/aircraft/variants/aw_r90.tres")

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var complete := _exercise()
	print("Factory checks completed=%s failures=%d" % [complete, failures])
	quit(0 if complete and failures == 0 else 1)


func _exercise() -> bool:
	var design := VARIANT.create_configuration()
	var baseline := Service.calculate(design, MODEL)
	_check(baseline.is_cost_valid and baseline.is_time_valid and baseline.errors.is_empty())
	print("AW-R90 credits=%f standard=%f productivity=%f estimated=%f" % [
			baseline.total_estimated_cost_credits, baseline.standard_work_hours,
			baseline.factory_productivity, baseline.estimated_production_hours])
	var factory := FactoryProductivityConfig.new()
	for rate in [0.5, 1.0, 2.0]:
		factory.factory_productivity = rate
		var result := Service.calculate(design, MODEL, factory)
		_check(result.is_time_valid and result.factory_productivity == rate)
		_check(result.standard_work_hours == baseline.standard_work_hours)
		_check(result.total_estimated_cost_credits == baseline.total_estimated_cost_credits)
		_check(is_equal_approx(result.estimated_production_hours * rate, baseline.standard_work_hours))
	_check(Service.estimate_production_hours(1000, 0.5) == 2000)
	_check(Service.estimate_production_hours(1000, 1.0) == 1000)
	_check(Service.estimate_production_hours(1000, 2.0) == 500)
	_check(Service.estimate_production_hours(0, 2.0) == 0)
	_check(is_nan(Service.estimate_production_hours(-1, 1.0)))
	_check(is_nan(Service.estimate_production_hours(1e308, 0.01)))
	for rate in [0.0, -1.0, NAN, INF]:
		factory.factory_productivity = rate
		var invalid := Service.calculate(design, MODEL, factory)
		_check(invalid.errors.has(&"cost.invalid_productivity") and invalid.is_cost_valid)
		_check(not invalid.is_time_valid and is_nan(invalid.estimated_production_hours))
		_check(invalid.total_estimated_cost_credits == baseline.total_estimated_cost_credits)
		_check(invalid.standard_work_hours == baseline.standard_work_hours)
	_check(not Service.calculate(design, MODEL, null).is_time_valid)
	_check(Service.calculate(design, MODEL).factory_productivity == baseline.factory_productivity)
	for length_m in [29.0, 36.0]:
		for diameter_m in [3.0, 3.6]:
			for exposed in [18.8, 26.8]:
				design.fuselage.length_m = length_m
				design.fuselage.diameter_m = diameter_m
				design.wing_span_m = exposed + diameter_m
				var edge := Service.calculate(design, MODEL)
				_check(edge.is_time_valid and edge.is_cost_valid)
				print("AW-R edge ", length_m, " ", diameter_m, " ", exposed, " ",
						edge.total_estimated_cost_credits, " ", edge.standard_work_hours)
	return true


func _check(ok: bool) -> void:
	if not ok:
		failures += 1
		push_error("Factory check failed at line %s" % get_stack()[1].line)
