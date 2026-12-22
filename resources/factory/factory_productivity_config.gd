class_name FactoryProductivityConfig
extends Resource
## Global standard hours completed per production hour. Independent of aircraft drafts.

@export_range(0.000001, 10.0, 0.000001, "or_greater") var factory_productivity := 1.0
