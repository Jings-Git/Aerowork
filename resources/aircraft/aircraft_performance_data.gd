class_name AircraftPerformanceData
extends Resource
## Independent records keyed by metric + unit, e.g. &"operating_empty_mass_kg".
## Missing keys mean unknown, never zero. Only tested metrics belong in measured.
## No comparison is valid unless the key exists in both predicted and measured.
## This is mutable design data, NOT a delivered batch specification snapshot.

@export var predicted: Dictionary[StringName, float] = {}
@export var measured: Dictionary[StringName, float] = {}
@export var declared: Dictionary[StringName, float] = {}
## Declared metrics still based on estimates; independent from the stored values.
@export var declared_estimated_metrics: Array[StringName] = []
