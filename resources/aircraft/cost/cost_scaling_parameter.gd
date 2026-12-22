class_name CostScalingParameter
extends Resource
## One dimensionless scaling ratio. Current values come from the aircraft design.

## Stable design metric ID including its unit, e.g. fuselage_length_m.
@export var parameter_id: StringName
## Positive baseline in the same units as the design metric. Zero means unconfigured.
@export var reference_value: float
## Independent finite exponents. Zero disables the corresponding influence.
@export var cost_exponent: float
@export var work_hour_exponent: float
