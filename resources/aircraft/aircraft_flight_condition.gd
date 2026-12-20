class_name AircraftFlightCondition
extends Resource
## One steady, level, still-air operating point. No atmosphere or mission is inferred.

@export_group("Atmosphere")
## Positive local air density. More density increases dynamic pressure at fixed airspeed.
@export_range(0.0001, 2, 0.0001, "or_greater", "suffix:kg/m³") var air_density_kg_m3: float

@export_group("Flight State")
## Positive true airspeed. Increases dynamic pressure and distance flown per hour.
@export_range(0.01, 300, 0.01, "or_greater", "suffix:m/s") var true_airspeed_m_s: float

@export_group("Aircraft Loading")
## Nonnegative payload including passengers and cargo. Adds to required lift.
@export_range(0, 50000, 0.1, "or_greater", "suffix:kg") var payload_mass_kg: float
## Nonnegative fuel remaining at this instant. Adds mass without specifying tank capacity.
@export_range(0, 50000, 0.1, "or_greater", "suffix:kg") var fuel_mass_kg: float
