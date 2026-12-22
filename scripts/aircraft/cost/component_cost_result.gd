class_name ComponentCostResult
extends RefCounted
## Transient production item. Costs and hours include the applicable quantity.

var item_id: StringName
var component_id: StringName
var production_category: StringName
var cost_type := ComponentCostModel.CostType.UNSET
var quantity_basis := ComponentCostModel.QuantityBasis.UNSET
var quantity: int
var estimated_cost_credits := NAN
var standard_work_hours := NAN

## Only record factors actually applied. NAN means unavailable or inapplicable.
var geometry_cost_factor := NAN
var geometry_work_hour_factor := NAN
var technology_cost_factor := NAN
var technology_work_hour_factor := NAN
var material_cost_factor := NAN
var material_work_hour_factor := NAN

var warnings: Array[StringName] = []
var errors: Array[StringName] = []
