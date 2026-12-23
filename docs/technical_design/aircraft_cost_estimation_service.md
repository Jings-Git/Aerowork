# Aircraft cost estimation and fixed productivity (through Phase 5)

Edit `data/aircraft/cost/aw_r_cost_model.tres` in the Inspector under Component Models.
The initial fictional balance uses the P2 geometry exponents and neutral selections.
The fuselage costs 4,000,000 credits and takes 1,200 standard hours. Both wings
together cost 3,000,000 and take 800 hours. Each engine adds its preset price
and 50 installation hours. With two AWE-65s this gives 11,800,000 credits and
2,100 standard hours. Only these four items are covered. No wage conversion applies.

Edit `data/factory/default_productivity.tres` to set the fixed global multiplier
(initially 1.0). Pass an isolated FactoryProductivityConfig as the optional third
argument for experiments. Estimated production hours equal standard hours divided
by productivity. To update time alone call `estimate_production_hours(hours, rate)`.
The result is a duration without scheduling or delivery dates.

## Calculate an estimate

Call `AircraftCostEstimationService.calculate(design, model)` with an
`AircraftConfiguration` and an `AircraftCostModelConfig`. Each call returns a new
`AircraftCostResult` without changing the design, predictions or catalogue.
An empty model returns `cost.unconfigured`.

Run the isolated example after Godot import with
`godot --headless --path . --script res://tests/integration/test_aircraft_cost_service.gd`.
It loads `tests/fixtures/aw_r_cost_example.tres` and supplies synthetic material and
technology selections on an editable AW-R90 copy. With neutral factors the expected
test total is 4,801,500 credits and 160 standard hours. These are arithmetic checks
only. The test changes the engine preset, dimensions, factors and quantity bases.

## Calculation rules

The service evaluates `AircraftPerformanceService.Geometry` once per call. All published
geometry metrics are available by their existing IDs. The two dimensional intermediates
`length_m` and `diameter_m` are exposed as `fuselage_length_m` and `fuselage_diameter_m`.
For example, the test uses `exposed_wing_span_m` and `wing_exposed_area_m2` for both
wings together. The aerodynamic reference area `wing_area_m2` includes a virtual portion.
No cruise calculation or stored performance prediction is needed.

For each unique positive metric, form the ratio of its current and reference values.
Multiply the ratios raised to their respective cost exponents to obtain the geometry
cost factor. Repeat with the work exponents for the geometry work factor. An empty
parameter list gives two unit factors.

| Item type | Credits | Standard hours |
| --- | --- | --- |
| Manufactured | quantity × base credits × geometry, technology and material cost factors | quantity × base hours × corresponding work factors |
| Purchased | installed count × selected engine unit price | zero |
| Assembly | quantity × base credits × geometry cost factor | quantity × base hours × geometry work factor |

The current component families are `fuselage`, `wing` and `engine`. A set counts once.
Per-unit quantities are one fuselage, two wing sides or the number of engine mounts.
Only the engine has a purchase price. Procurement requires a per-unit basis, no
scaling parameters and zero baseline credits and hours. Put local installation
work on a distinct assembly item. Assembly never inherits manufacturing modifiers.
Manufacturing requires a material and matching technology. No wages are inferred.

Totals sum unrounded line values. `is_complete` covers the supplied list only.
Empty lists, platform mismatches, invalid geometry, invalid lines and numerical
overflow leave both totals unavailable. Inspect `errors` and each line's
`item_id` and `errors` for diagnostics. Valid lines survive other line failures.
Missing, nonpositive or nonfinite productivity leaves valid costs and standard hours
intact but sets is_time_valid to false and reports cost.invalid_productivity.

## Editing in the Inspector

1. Open a working copy of the catalogue. Add a `ComponentCostModel` to Component Models.
2. Assign a unique item ID, component family, production category, cost type and quantity basis.
   Procurement and installation may share a component family. Give each a separate item ID.
   Both enum fields start at UNSET. Document the covered inputs in Data Note.
3. For manufactured items, enter direct credits and standard hours per unit or set.
   Add a `CostScalingParameter` per metric. Use a positive reference in the metric's own
   units and independent finite exponents. Current dimensions belong to the design.
   Purchased unit prices stay on the selected preset. Supplier hours are excluded.
4. Assign material and technology independently on the fuselage or wing. Positive
   dimensionless factors start at the multiplicative identity. A technology's
   component ID identifies a family, independent of the specific geometry preset.
   All technology alternatives use the same family baseline.
5. Keep experimental resources outside the production catalogue. In code use
   `create_working_copy()` for calibration and `create_configuration()` for aircraft.
   Both include external nested resources. Duplicate a new catalogue selection before
   assigning it to an editable aircraft.

## Compatibility and scope

The designer fills missing legacy selections from isolated copies of the AW-R presets.
Leave old drafts untouched. Save selected resources with the aircraft, keep estimates
transient and keep factory productivity out of aircraft configuration. Result flags
start false and missing numeric estimates use NaN. Consumers must check availability
before formatting or exporting.

Run `godot --headless --path . --script res://tests/integration/test_aircraft_cost_foundation.gd`
after importing. Test balance data stays separate from the production catalogue.

## Phase 4 verification

Run after import from the project root with Godot 4.8:

```text
godot --headless --path . --script res://tests/integration/test_aw_r_cost_sweep.gd
```

The sweep calls the cost service with isolated aircraft at each 0.1 m step.
It checks 71 lengths (29–36 m), 7 diameters (3–3.6 m), 81 exposed spans
(18.8–26.8 m) and two engines (AWE-65 and AWE-72). It checks line sums,
nonnegative results, the productivity relationship and the installed price
difference. The tolerance is the larger of 1e-8 absolute and 1e-10 relative.

Snapshot with neutral materials and technologies, productivity 1.0, 80,514 designs:

| Quantity | Minimum | Default AW-R90 | Maximum |
| --- | ---: | ---: | ---: |
| Direct credits | 10,490,117.285 | 11,800,000 | 14,744,840.332 |
| Standard hours | 1,877.408257 | 2,100 | 2,433.486239 |

At fixed length and exposed span, increasing diameter raises fuselage cost only.
Diameter has zero work exponent. The wing uses exposed area for cost and exposed
span for work. Switching to AWE-72 adds 600,000 credits with unchanged installation
work. These observations describe the initial fictional balance. Re-run after tuning.

The isolated service fixture checks independent material and technology changes,
fractional and negative exponents, ordering, overflow, underflow and invalid inputs.
The foundation, productivity and designer suites cover resource isolation, time-only
failures and in-memory migration. The sweep does not exercise UI controls or validate
real manufacturing data.

## Phase 5 designer integration

In Aircraft Design, choose materials independently for the fuselage and the wing
pair. Each technology list is filtered by component family. The standard selections
remain neutral. The alternatives below are fictional balance values.

| Selection | Applies to | Cost factor | Standard hours factor |
| --- | --- | ---: | ---: |
| Aluminum alloy | Fuselage or wing pair | 1.00 | 1.00 |
| Carbon fiber | Fuselage or wing pair | 2.00 | 1.50 |
| Modular fuselage | Fuselage (fixed) | 1.00 | 1.00 |
| Standard wing | Wing pair | 1.00 | 1.00 |
| Supercritical wing | Wing pair | 1.60 | 1.00 |

Carbon fiber on both components with the supercritical wing brings the default
AW-R90 to 22,400,000 credits and 3,100 standard hours. Switching wing technology
changes direct cost and leaves standard hours unchanged. Material mass factors
and wing wave drag affect [flight predictions](aircraft_performance_service.md)
independently of the cost and work hour multipliers.

The panel reads the service result after a design edit or load. Manufacturing
changes refresh predictions without rebuilding the 3D preview. Displayed credits are
rounded to whole credits and hours to one decimal place. The total uses the
unrounded service result. A dash indicates an unavailable value. An incomplete
estimate still shows valid lines and allows draft saves.

Drafts retain independent copies of selected presets. When an ID or its factors
no longer match the catalogue, the picker shows “Saved selection” until the player
chooses a replacement. Language changes only affect captions.

Run `godot --headless --path . --script res://tests/integration/test_designer_manufacturing.gd`
after import to verify the controls, default layout, translations, persistence and error states.

## Architecture references

- [Odoo work orders](https://github.com/odoo/odoo/blob/18.0/addons/mrp/models/mrp_workorder.py) scale duration inversely with efficiency. AeroWorks uses one global ratio.

- [ERPNext BOM](https://github.com/frappe/erpnext/blob/develop/erpnext/manufacturing/doctype/bom/bom.py) separates item costing and operations. Its [BOM tests](https://github.com/frappe/erpnext/blob/develop/erpnext/manufacturing/doctype/bom/test_bom.py) verify subtotals and totals.
- [AeroSandbox costs](https://github.com/peterdsharpe/AeroSandbox/blob/master/aerosandbox/library/costs.py) estimates hours separately before labor pricing. AeroWorks stops at standard hours.
- [Expresso Inventory System](https://github.com/expressobits/inventory-system) separates extensible resource definitions from UI.
- [SUAVE cost modules](https://suave.stanford.edu/doxygen/group__Methods-Costs.html) distinguish industrial and operating costs.
- [Godot Resource](https://docs.godotengine.org/en/latest/classes/class_resource.html) describes deep duplication modes.

These are design references only. No third-party code, formulas, prices or packages are included.
