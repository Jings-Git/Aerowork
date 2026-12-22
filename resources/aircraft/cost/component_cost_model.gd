class_name ComponentCostModel
extends Resource
## Shared manufacturing baseline across materials and technologies.

enum CostType { UNSET, MANUFACTURED, PURCHASED, ASSEMBLY }
enum QuantityBasis { UNSET, PER_UNIT, PER_SET }

## Unique production item, e.g. engine_purchase or engine_installation.
@export var item_id: StringName
## Component family, e.g. engine. Multiple items may refer to one family.
@export var component_id: StringName
@export var display_name: String
@export var production_category: StringName
@export var cost_type := CostType.UNSET
## Applies to both cost and work. Actual quantities come from the design.
@export var quantity_basis := QuantityBasis.UNSET
@export_multiline var data_note: String

@export_group("Baseline")
## Direct inputs in credits. Purchased items use the selected preset's unit price.
@export_range(0, 100000000, 1, "or_greater") var base_cost_credits: int
## Manufacturer work per selected quantity basis. Supplier hours are excluded.
@export_range(0.0, 100000.0, 0.001, "or_greater", "suffix:h") var base_standard_work_hours: float
@export var scaling_parameters: Array[CostScalingParameter] = []
