class_name AircraftCostModelConfig
extends Resource
## Read-only catalogue of production items for one platform. Empty means unconfigured.

@export var model_id: StringName
@export var platform_id: StringName
@export var component_models: Array[ComponentCostModel] = []
@export_multiline var data_note: String


## Include external .tres models and scaling parameters in calibration copies.
func create_working_copy() -> AircraftCostModelConfig:
	return duplicate_deep(Resource.DEEP_DUPLICATE_ALL) as AircraftCostModelConfig
