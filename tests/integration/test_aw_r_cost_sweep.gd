extends SceneTree
## Exhaustive AW-R90 designer grid, including both engine presets. No save writes.

const Service = preload("res://scripts/aircraft/cost/aircraft_cost_estimation_service.gd")
const MODEL = preload("res://data/aircraft/cost/aw_r_cost_model.tres")
const VARIANT = preload("res://data/aircraft/variants/aw_r90.tres")
const UPGRADE = preload("res://data/components/engines/awe_72.tres")

var count := 0
var cost_min := INF
var cost_max := -INF
var work_min := INF
var work_max := -INF


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var first := VARIANT.create_configuration()
	var second := VARIANT.create_configuration()
	second.engine = UPGRADE.duplicate(true) as EngineDefinition
	var passed := _sweep(first, second)
	print("AW-R sweep passed=%s samples=%d credits=[%.3f, %.3f] hours=[%.6f, %.6f]" % [
			passed, count, cost_min, cost_max, work_min, work_max])
	quit(0 if passed and count > 0 else 1)


func _sweep(first: AircraftConfiguration, second: AircraftConfiguration) -> bool:
	var price_delta := float(second.engine.purchase_cost_credits - first.engine.purchase_cost_credits)
	price_delta *= first.get_engine_mount_transforms().size()
	var lengths := FuselageDefinition.LENGTH_RANGE_M
	var diameters := FuselageDefinition.DIAMETER_RANGE_M
	for length_tick in range(roundi(lengths.x * 10), roundi(lengths.y * 10) + 1):
		for diameter_tick in range(roundi(diameters.x * 10), roundi(diameters.y * 10) + 1):
			for span_tick in range(roundi(WingDefinition.MIN_EXPOSED_M * 10), roundi(WingDefinition.MAX_EXPOSED_M * 10) + 1):
				for design in [first, second]:
					design.fuselage.length_m = length_tick / 10.0
					design.fuselage.diameter_m = diameter_tick / 10.0
					design.wing_span_m = (span_tick + diameter_tick) / 10.0
				var a := Service.calculate(first, MODEL)
				var b := Service.calculate(second, MODEL)
				if not _consistent(a) or not _consistent(b) or not _near(a.standard_work_hours, b.standard_work_hours) \
						or not _near(b.total_estimated_cost_credits - a.total_estimated_cost_credits, price_delta):
					push_error("Invalid AW-R grid ticks %d %d %d: %s %s" % [
							length_tick, diameter_tick, span_tick, a.errors, b.errors])
					return false
	return true


func _consistent(result: AircraftCostResult) -> bool:
	if not result.is_complete or not result.is_cost_valid or not result.is_time_valid \
			or not result.errors.is_empty() or result.components.size() != MODEL.component_models.size():
		return false
	var credits := 0.0
	var hours := 0.0
	for line in result.components:
		if not line.errors.is_empty() or line.estimated_cost_credits < 0 or line.standard_work_hours < 0:
			return false
		credits += line.estimated_cost_credits
		hours += line.standard_work_hours
	if not _near(credits, result.total_estimated_cost_credits) or not _near(hours, result.standard_work_hours) \
			or not _near(hours, result.estimated_production_hours * result.factory_productivity):
		return false
	count += 1
	cost_min = minf(cost_min, credits)
	cost_max = maxf(cost_max, credits)
	work_min = minf(work_min, hours)
	work_max = maxf(work_max, hours)
	return true


func _near(a: float, b: float) -> bool:
	return is_finite(a) and is_finite(b) and absf(a - b) <= maxf(1e-8, absf(b) * 1e-10)
