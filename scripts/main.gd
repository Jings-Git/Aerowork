
extends Control

const STARTING_CASH: int = 50_000_000
const WEEKLY_COST: int = 150_000

var cash: int = STARTING_CASH
var week: int = 1

var week_label: Label
var cash_label: Label
var page_title: Label
var page_text: Label
var designer: Control


func _ready() -> void:
	_build_ui()
	_update_header()
	_show_page("Dashboard")
	connection_test()


func _build_ui() -> void:
	# Background
	var background := ColorRect.new()
	background.color = Color("#101923")
	background.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	# Main layout
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override(
			"margin_" + side, 22
		)

	add_child(margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	margin.add_child(layout)

	# Header
	var header := PanelContainer.new()
	layout.add_child(header)

	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 20)
	header.add_child(header_row)

	var brand := Label.new()
	brand.text = "AEROWORKS"
	brand.add_theme_font_size_override("font_size", 25)
	header_row.add_child(brand)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_row.add_child(spacer)

	week_label = Label.new()
	header_row.add_child(week_label)

	cash_label = Label.new()
	header_row.add_child(cash_label)

	# Main body
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	layout.add_child(body)

	# Sidebar
	var sidebar_panel := PanelContainer.new()
	sidebar_panel.custom_minimum_size = Vector2(210, 0)
	body.add_child(sidebar_panel)

	var sidebar_margin := MarginContainer.new()
	sidebar_margin.add_theme_constant_override("margin_left", 12)
	sidebar_margin.add_theme_constant_override("margin_right", 12)
	sidebar_margin.add_theme_constant_override("margin_top", 16)
	sidebar_margin.add_theme_constant_override("margin_bottom", 12)
	sidebar_panel.add_child(sidebar_margin)

	var sidebar := VBoxContainer.new()
	sidebar.add_theme_constant_override("separation", 8)
	sidebar_margin.add_child(sidebar)

	var nav_title := Label.new()
	nav_title.text = "COMPANY"
	sidebar.add_child(nav_title)

	var pages := [
		"Dashboard",
		"Aircraft Design",
		"Factory",
		"Research",
		"Contracts",
		"Finance"
	]

	for page in pages:
		var button := Button.new()
		button.text = page
		button.custom_minimum_size = Vector2(0, 42)
		button.pressed.connect(_show_page.bind(page))
		sidebar.add_child(button)

	# Content panel
	var content_panel := PanelContainer.new()
	content_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(content_panel)

	var content_margin := MarginContainer.new()
	content_margin.add_theme_constant_override("margin_left", 22)
	content_margin.add_theme_constant_override("margin_right", 22)
	content_margin.add_theme_constant_override("margin_top", 20)
	content_margin.add_theme_constant_override("margin_bottom", 20)
	content_panel.add_child(content_margin)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 16)
	content_margin.add_child(content)

	page_title = Label.new()
	page_title.add_theme_font_size_override("font_size", 28)
	content.add_child(page_title)

	page_text = Label.new()
	page_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(page_text)

	# Footer
	var footer := HBoxContainer.new()
	content.add_child(footer)

	var footer_spacer := Control.new()
	footer_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(footer_spacer)

	var advance_button := Button.new()
	advance_button.text = "Advance 1 Week"
	advance_button.custom_minimum_size = Vector2(180, 44)
	advance_button.pressed.connect(_advance_week)
	footer.add_child(advance_button)


func _update_header() -> void:
	week_label.text = "YEAR 1  |  WEEK %02d" % week
	cash_label.text = "CASH  $%.2fM" % (
		float(cash) / 1_000_000.0
	)


func _show_page(page: String) -> void:
	page_title.text = page.to_upper()
	var designing := page == "Aircraft Design"
	page_title.visible = not designing
	page_text.visible = not designing
	if designing and designer == null:
		designer = preload("res://scenes/ui/aircraft_designer/aircraft_designer.tscn").instantiate()
		var content := page_text.get_parent()
		content.add_child(designer)
		content.move_child(designer, page_text.get_index() + 1)
	if designer != null:
		designer.visible = designing

	match page:
		"Dashboard":
			page_text.text = (
				"Welcome to AeroWorks.\n\n"
				+ "Your aircraft manufacturing company is ready.\n\n"
				+ "Starting Capital: $50,000,000\n"
				+ "Employees: 18\n"
				+ "Reputation: 10\n\n"
				+ "Your first objective is to develop a regional jet."
			)

		"Factory":
			page_text.text = (
				"FACTORY MANAGEMENT\n\n"
				+ "Manage four fixed production stations.\n"
				+ "Fuselage Manufacturing\n"
				+ "Wing Manufacturing\n"
				+ "Final Assembly\n"
				+ "Quality Inspection"
			)

		"Research":
			page_text.text = "Research and technology development."

		"Contracts":
			page_text.text = "Airline orders and customer contracts."

		"Finance":
			page_text.text = "Company income, expenses and cash flow."


func _advance_week() -> void:
	week += 1
	cash -= WEEKLY_COST
	_update_header()

func connection_test() -> void:
	print("AeroWorks connection successful!")
