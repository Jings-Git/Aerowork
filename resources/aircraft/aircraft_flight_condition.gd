class_name AircraftFlightCondition
extends Resource
## Steady level cruise in still air. ISA uses geopotential height.
@export_group("Flight Environment")
## Geopotential altitude in ft. The ISA model covers 0 to 20,000 m.
@export_range(0, 65616.7979, 0.01, "suffix:ft") var cruise_altitude_ft: float = 35000.0

@export_group("Flight Speed")
## Positive game Mach setting. Multiplies a fixed 340 m/s reference speed.
@export_range(0.01, 1.0, 0.01, "or_greater") var cruise_mach: float = 0.85

@export_group("Aircraft Loading")
## Nonnegative payload including passengers and cargo. Adds to required lift.
@export_range(0, 50000, 0.1, "or_greater", "suffix:kg") var payload_mass_kg: float
## Nonnegative fuel remaining at this instant. Adds mass without specifying tank capacity.
@export_range(0, 50000, 0.1, "or_greater", "suffix:kg") var fuel_mass_kg: float

# Explicit engineering points bypass both automatic inputs. Never persisted by the Inspector.
var use_explicit_inputs := false
var air_density_kg_m3: float
var true_airspeed_m_s: float
