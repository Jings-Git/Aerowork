extends PanelContainer
## Manufacturing choices are stored on the aircraft. All figures come from the cost service.

signal selection_changed(family: StringName, field: StringName, preset: Resource)

const MODEL = preload("res://data/aircraft/cost/aw_r_cost_model.tres")
const MATERIALS = [
	preload("res://data/components/materials/aw_r_standard.tres"),
	preload("res://data/components/materials/aw_r_carbon_fiber.tres"),
]
const TECHNOLOGIES = [
	preload("res://data/components/technologies/aw_r_fuselage_modular.tres"),
	preload("res://data/components/technologies/aw_r_wing.tres"),
	preload("res://data/components/technologies/aw_r_wing_supercritical.tres"),
]
const ITEMS := {
	&"body_build": "Fuselage",
	&"wings_build": "Wing pair",
	&"engine_purchase": "Engine purchase",
	&"engine_installation": "Engine installation",
}
const ACCENT := Color("62d5df")
const MUTED := Color("a2b7c9")

var selectors := GridContainer.new()
var details := GridContainer.new()
var productivity: Label
var production_hours: Label
var warning: Label
var estimate: AircraftCostResult


func _ready() -> void:
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	add_child(body)
	var setup := VBoxContainer.new()
	setup.size_flags_horizontal = SIZE_EXPAND_FILL
	setup.alignment = BoxContainer.ALIGNMENT_CENTER
	setup.add_theme_constant_override("separation", 7)
	body.add_child(setup)
	body.add_child(VSeparator.new())
	body.add_child(details)
	setup.add_child(selectors)
	for grid in [selectors, details]:
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 12)
	details.add_theme_constant_override("v_separation", 2)
	_label(selectors, "PRODUCTION", ACCENT)
	_label(selectors, "Material", MUTED)
	_label(selectors, "Technology", MUTED)
	for family in [&"fuselage", &"wing"]:
		_label(selectors, "Fuselage" if family == &"fuselage" else "Wing pair")
		_picker(family, &"material", MATERIALS)
		_picker(family, &"technology", TECHNOLOGIES)

	var timing := HBoxContainer.new()
	timing.add_theme_constant_override("separation", 8)
	setup.add_child(timing)
	_label(timing, "Productivity", MUTED)
	productivity = _label(timing, "", ACCENT)
	productivity.size_flags_horizontal = SIZE_EXPAND_FILL
	_label(timing, "Est. production time", MUTED)
	production_hours = _label(timing, "", ACCENT)
	warning = _label(setup, "", Color("ffcc80"))
	warning.hide()
	_row("Item", MUTED, "Cost (credits)", "Std. hours")


func _picker(family: StringName, field: StringName, presets: Array) -> void:
	var picker := OptionButton.new()
	picker.name = "%s_%s" % [family, field]
	picker.add_theme_font_size_override("font_size", 13)
	picker.size_flags_horizontal = SIZE_EXPAND_FILL
	selectors.add_child(picker)
	for preset in presets:
		if field == &"technology" and preset.component_id != family:
			continue
		picker.add_item(preset.display_name)
		picker.set_item_metadata(picker.item_count - 1, preset)
	picker.item_selected.connect(func(index: int) -> void:
		selection_changed.emit(family, field, picker.get_item_metadata(index))
	)


func sync_selections(design: AircraftConfiguration) -> void:
	for family in [&"fuselage", &"wing"]:
		var part := design.get(family) as Resource
		for field in [&"material", &"technology"]:
			var picker := selectors.get_node("%s_%s" % [family, field]) as OptionButton
			var key := &"material_id" if field == &"material" else &"technology_id"
			_restore(picker, part.get(field), key)


func _restore(picker: OptionButton, saved: Resource, key: StringName) -> void:
	# A draft can carry a selection no longer in the catalogue. Never silently replace it.
	if picker.is_item_disabled(picker.item_count - 1):
		picker.remove_item(picker.item_count - 1)
	for index in picker.item_count:
		var preset := picker.get_item_metadata(index) as Resource
		if saved.get(key) != preset.get(key):
			continue
		if saved.structural_mass_factor != preset.structural_mass_factor:
			continue
		if saved is ComponentTechnologyDefinition:
			if saved.component_id != preset.component_id or saved.parasite_drag_factor != preset.parasite_drag_factor:
				continue
			if saved.component_id == &"wing" and saved.wave_drag_onset_mach != preset.wave_drag_onset_mach:
				continue
		if saved.cost_factor == preset.cost_factor and saved.work_hour_factor == preset.work_hour_factor:
			picker.select(index)
			picker.disabled = picker.item_count == 1
			return
	picker.disabled = false
	picker.add_item("Saved selection")
	var last := picker.item_count - 1
	picker.get_popup().set_item_tooltip(last, str(saved.get(key)))
	picker.select(last)
	picker.set_item_disabled(last, true)


func refresh(design: AircraftConfiguration) -> void:
	show_estimate(AircraftCostEstimationService.calculate(design, MODEL))


func show_estimate(result: AircraftCostResult) -> void:
	estimate = result
	# Keep the header and reuse cells during slider drags.
	if details.get_child_count() != (result.components.size() + 2) * details.columns:
		while details.get_child_count() > details.columns:
			details.get_child(-1).free()
		for line in result.components:
			_row("", Color.WHITE)
		_row("Aircraft total", ACCENT)
	for i in result.components.size():
		var line := result.components[i]
		details.get_child((i + 1) * details.columns).text = ITEMS.get(line.item_id, str(line.item_id))
		_values(i + 1, line.errors.is_empty(), line.estimated_cost_credits, line.standard_work_hours)
	var complete := result.is_cost_valid and result.is_complete
	_values(result.components.size() + 1, complete, result.total_estimated_cost_credits, result.standard_work_hours)
	var rate := result.factory_productivity
	productivity.text = String.num(rate, 6) + "×" if is_finite(rate) and rate > 0.0 else "—"
	var timed := result.is_time_valid and is_finite(result.estimated_production_hours)
	production_hours.text = "%.1f h" % result.estimated_production_hours if timed else "—"
	warning.visible = not complete or not timed
	if not warning.visible:
		return
	if &"cost.invalid_material" in result.errors or &"cost.invalid_technology" in result.errors:
		warning.text = "ui.designer.invalid_selection"
	elif not complete:
		warning.text = "ui.designer.incomplete_cost"
	elif &"cost.invalid_productivity" in result.errors:
		warning.text = "ui.designer.invalid_productivity"
	else:
		warning.text = "ui.designer.unavailable_time"


func _row(title: String, tint: Color, cost := "", hours := "") -> void:
	_label(details, title, tint)
	_label(details, cost, tint).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_label(details, hours, tint).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _values(row: int, valid: bool, cost: float, hours: float) -> void:
	var credits := "—"
	if valid and is_finite(cost):
		credits = "%.0f" % cost
		for index in range(credits.length() - 3, 0, -3):
			credits = credits.insert(index, ",")
	details.get_child(row * details.columns + 1).text = credits
	details.get_child(row * details.columns + 2).text = "%.1f" % hours if valid and is_finite(hours) else "—"


func _label(parent: Control, caption: String, tint := Color.WHITE) -> Label:
	var label := Label.new()
	label.text = caption
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", tint)
	parent.add_child(label)
	return label
