class_name AircraftCostResult
extends RefCounted
## Transient estimate. Missing values must never appear as zero-cost production.

var components: Array[ComponentCostResult] = []
var total_estimated_cost_credits := NAN
var standard_work_hours := NAN
var factory_productivity := NAN
var estimated_production_hours := NAN
var is_cost_valid := false
var is_time_valid := false
var is_complete := false
var warnings: Array[StringName] = []
var errors: Array[StringName] = []
