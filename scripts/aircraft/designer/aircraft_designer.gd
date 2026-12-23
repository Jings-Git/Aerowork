extends VBoxContainer

const Estimates = preload("res://scripts/aircraft/performance/design_estimates.gd")
const ENGINES = [
	preload("res://data/components/engines/awe_65.tres"),
	preload("res://data/components/engines/awe_72.tres"),
]
const ACCENT := Color("62d5df")
const MUTED := Color("a2b7c9")

var save_path := "user://aw_r90_design.tres"
var config: AircraftConfiguration
var length_input: SpinBox
var diameter_input: SpinBox
var span_input: SpinBox
var span_slider: HSlider
var syncing_span := false
var engine := OptionButton.new()
var status: Label
var save_error := OK
var mass: Label
var thrust: Label
var flow: Label

@onready var preview = $Workspace/View/AircraftPreview
@onready var inputs := $Workspace/Panel/Scroll/Inputs
@onready var toolbar := $Toolbar
@onready var manufacturing := $Manufacturing


func _ready() -> void:
	config = preview.configuration
	preview.framing_extent_m = config.fuselage.length_m
	$Workspace/Panel.add_theme_stylebox_override("panel", _style("192938", 8))
	$Summary.add_theme_stylebox_override("panel", _style("192938", 8))
	manufacturing.add_theme_stylebox_override("panel", _style("192938", 10))
	manufacturing.selection_changed.connect(_manufacturing_changed)
	_label(toolbar, "ui.nav.designer", 21, Color.WHITE)
	_label(toolbar, config.display_name, 16, ACCENT)
	status = _label(toolbar, "", 13, MUTED)
	status.size_flags_horizontal = SIZE_EXPAND_FILL
	status.clip_text = true
	_button("ui.designer.load", _load_design)
	var save := _button("ui.designer.save", _save_design)
	save.add_theme_stylebox_override("normal", _style("106985", 8))
	save.add_theme_stylebox_override("hover", _style("137f99", 8))

	_label(inputs, "ui.designer.fuselage", 13, ACCENT)
	length_input = _dimension("ui.designer.length", FuselageDefinition.LENGTH_RANGE_M)
	diameter_input = _dimension("ui.designer.diameter", FuselageDefinition.DIAMETER_RANGE_M)
	inputs.add_child(HSeparator.new())
	_label(inputs, "ui.designer.wing", 13, ACCENT)
	span_input = _dimension("ui.designer.span", config.wing.span_limits_m(config.fuselage.diameter_m))
	inputs.add_child(HSeparator.new())
	var engine_row := HBoxContainer.new()
	inputs.add_child(engine_row)
	_label(engine_row, "ui.designer.engine", 13, ACCENT).custom_minimum_size.x = 72
	for preset in ENGINES:
		engine.add_item("%s   /   %.0f kN" % [preset.component_id.to_upper().replace("_", "-"), preset.thrust_kn])
	engine.size_flags_horizontal = SIZE_EXPAND_FILL
	engine_row.add_child(engine)
	engine.item_selected.connect(_select_engine)

	_label($Summary/Metrics, "ui.designer.predicted", 12, ACCENT)
	mass = _metric("ui.designer.empty_mass")
	thrust = _metric("ui.designer.total_thrust")
	flow = _metric("ui.designer.fuel_flow")
	_sync("ui.designer.new_draft")


func _dimension(title: String, limits: Vector2) -> SpinBox:
	var row := HBoxContainer.new()
	inputs.add_child(row)
	_label(row, title, 14, Color.WHITE).custom_minimum_size.x = 72
	var slider := HSlider.new()
	slider.size_flags_horizontal = SIZE_EXPAND_FILL
	slider.size_flags_vertical = SIZE_SHRINK_CENTER
	slider.tooltip_text = "%.1f – %.1f m" % [limits.x, limits.y]
	row.add_child(slider)
	var field := SpinBox.new()
	field.step = 0.1
	# Vector2 stores 3.6 as 3.5999999. Align the bounds, never round the loaded draft.
	field.min_value = snappedf(limits.x, field.step)
	field.max_value = snappedf(limits.y, field.step)
	field.suffix = "m"
	field.custom_minimum_size.x = 106
	row.add_child(field)
	field.share(slider)
	if title == "ui.designer.span":
		span_slider = slider
	field.value_changed.connect(_edit.bind(field))
	return field


func _sync_span() -> void:
	# Changing a shared Range boundary may synchronously emit value_changed.
	syncing_span = true
	var limits := config.wing.span_limits_m(config.fuselage.diameter_m)
	span_input.min_value = snappedf(limits.x, span_input.step)
	span_input.max_value = snappedf(limits.y, span_input.step)
	span_input.set_value_no_signal(config.wing_span_m)
	span_slider.tooltip_text = "%.1f – %.1f m" % [limits.x, limits.y]
	syncing_span = false


func _edit(value: float, field: SpinBox) -> void:
	if syncing_span:
		return
	if field == length_input:
		config.fuselage.length_m = value
	elif field == diameter_input:
		config.fuselage.diameter_m = value
		_sync_span()
	elif field == span_input:
		config.wing_span_m = value
		_sync_span()
	_update("ui.designer.unsaved")


func _select_engine(index: int) -> void:
	config.engine = ENGINES[index].duplicate(true)
	_update("ui.designer.unsaved")


func _manufacturing_changed(family: StringName, field: StringName, preset: Resource) -> void:
	var part := config.get(family) as Resource
	part.set(field, preset.duplicate_deep(Resource.DEEP_DUPLICATE_ALL))
	_refresh_estimates("ui.designer.unsaved")


func _sync(message: String) -> void:
	length_input.set_value_no_signal(config.fuselage.length_m)
	diameter_input.set_value_no_signal(config.fuselage.diameter_m)
	_sync_span()
	for i in ENGINES.size():
		if ENGINES[i].component_id == config.engine.component_id:
			engine.select(i)
	preview.configuration = config
	manufacturing.sync_selections(config)
	_update(message)


func _update(message: String) -> void:
	preview.refresh()
	_refresh_estimates(message)


func _refresh_estimates(message: String) -> void:
	Estimates.update(config)
	manufacturing.refresh(config)
	var values := config.performance.predicted
	mass.text = "%.0f kg" % values[&"empty_mass_kg"] if values.has(&"empty_mass_kg") else "—"
	thrust.text = "%.0f kN" % values[&"total_thrust_kn"] if values.has(&"total_thrust_kn") else "—"
	flow.text = "%.0f kg/h" % values[&"cruise_fuel_flow_kg_h"] if values.has(&"cruise_fuel_flow_kg_h") else "—"
	_status(message)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and save_error != OK and status != null:
		_status("", save_error)


func _status(message: String, error: Error = OK) -> void:
	save_error = error
	if error != OK:
		message = tr("ui.designer.save_failed").format({"code": error})
	status.text = message
	status.tooltip_text = message


func _save_design() -> void:
	var error := ResourceSaver.save(config, save_path)
	_status("ui.designer.saved", error)


func _load_design() -> void:
	if not FileAccess.file_exists(save_path):
		_status("ui.designer.no_save")
		return
	var draft := ResourceLoader.load(save_path, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as AircraftConfiguration
	if not _supported(draft):
		_status("ui.designer.invalid")
		return
	# Backfill missing selections only on the independently loaded draft.
	for family in [&"fuselage", &"wing"]:
		var part := draft.get(family) as Resource
		var preset := preview.DEFAULT_VARIANT.get(family) as Resource
		for field in [&"material", &"technology"]:
			var fallback := preset.get(field) as Resource
			if part.get(field) == null and fallback:
				part.set(field, fallback.duplicate_deep(Resource.DEEP_DUPLICATE_ALL))
	if not draft.has_component_performance:
		_migrate_component_performance(draft)
	config = draft
	_sync("ui.designer.loaded")


func _migrate_component_performance(draft: AircraftConfiguration) -> void:
	# Keep saved production fields and unknown selections intact.
	for part in [draft.fuselage, draft.wing]:
		for material in manufacturing.MATERIALS:
			if material.material_id == part.material.material_id:
				part.material.structural_mass_factor = material.structural_mass_factor
				break
		for tech in manufacturing.TECHNOLOGIES:
			if tech.technology_id == part.technology.technology_id and tech.component_id == part.technology.component_id:
				part.technology.structural_mass_factor = tech.structural_mass_factor
				part.technology.parasite_drag_factor = tech.parasite_drag_factor
				part.technology.wave_drag_onset_mach = tech.wave_drag_onset_mach
				break
	draft.has_component_performance = true


func _supported(draft: AircraftConfiguration) -> bool:
	if not draft or draft.variant_id != config.variant_id or not draft.platform or not draft.performance:
		return false
	if not draft.fuselage or not draft.wing or not draft.engine:
		return false
	for pair in [[length_input, draft.fuselage.length_m], [diameter_input, draft.fuselage.diameter_m]]:
		if not is_finite(pair[1]) or pair[1] < pair[0].min_value or pair[1] > pair[0].max_value:
			return false
	for preset in ENGINES:
		if preset.component_id == draft.engine.component_id:
			# CACHE_MODE_IGNORE_DEEP keeps this migration off disk and out of the catalogue.
			var legacy := not draft.wing.wall_mounted
			if not draft.wing.migrate_from_centreline(draft.fuselage.diameter_m, preview.DEFAULT_VARIANT.wing):
				return false
			if legacy and draft.engine.cruise_tsfc_kg_per_n_s == 0.0:
				draft.engine.cruise_tsfc_kg_per_n_s = preset.cruise_tsfc_kg_per_n_s
			return true
	return false


func _metric(title: String) -> Label:
	var metric := HBoxContainer.new()
	metric.add_theme_constant_override("separation", 8)
	metric.size_flags_horizontal = SIZE_EXPAND_FILL
	$Summary/Metrics.add_child(metric)
	_label(metric, title, 13, MUTED)
	return _label(metric, "", 17, Color.WHITE)


func _label(parent: Control, caption: String, pixels: int, tint: Color) -> Label:
	var label := Label.new()
	label.text = caption
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", tint)
	parent.add_child(label)
	return label


func _button(caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(116, 36)
	button.add_theme_font_size_override("font_size", 14)
	button.pressed.connect(action)
	toolbar.add_child(button)
	return button


func _style(color: String, padding: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(color)
	style.set_content_margin_all(padding)
	style.set_corner_radius_all(4)
	return style
