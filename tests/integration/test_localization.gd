extends SceneTree

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var manager := root.get_node_or_null("LocalizationManager")
	if manager == null:
		quit(1)
		return
	var prefix := "user://localization_test_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	manager.settings_path = prefix + ".cfg"
	var complete := _exercise(manager, prefix + ".tres")
	for path in [manager.settings_path, prefix + ".tres"]:
		if FileAccess.file_exists(path):
			_check(DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK, "Temporary file removed")
	print("Localization: %d failure(s)" % failures)
	quit(0 if complete and failures == 0 else 1)


func _exercise(manager: Node, save_path: String) -> bool:
	manager.restore_language()
	var main = preload("res://scenes/ui/main.tscn").instantiate()
	root.add_child(main)
	_check(main.week_label.text == "YEAR 1  |  WEEK 01", "Default English")
	main._advance_week()
	var nav := {}
	for button in main.find_children("*", "Button", true, false):
		nav[button.text] = button
	var settings_button: Button = nav["Settings"]
	for key in ["ui.nav.dashboard", "ui.nav.designer"]:
		_check(settings_button.get_parent() == nav[key].get_parent() and settings_button.custom_minimum_size == nav[key].custom_minimum_size, "Same sidebar and sizing as " + key)
	settings_button.pressed.emit()
	_check(main.language.is_visible_in_tree() and not main.page_text.visible, "Settings in content panel")
	main.language.item_selected.emit(1)
	_check(main.page_title.tr(main.page_title.text) == "设置", "Settings translated")
	nav["ui.nav.dashboard"].pressed.emit()
	_check(not main.settings.visible and main.page_text.visible, "Return to dashboard")
	_check(TranslationServer.get_locale() == "zh_CN" and main.language.selected == 1, "Select Chinese")
	_check(main.week_label.text == "第 1 年  |  第 02 周" and main.cash_label.text == "现金  $49.85M", "Formatted week and cash")
	_check("员工人数：18" in main.page_text.text and "$50,000,000" in main.page_text.text, "Dashboard refreshed")
	TranslationServer.set_locale("en")
	manager.restore_language()
	_check(TranslationServer.get_locale() == "zh_CN", "Preference read from disk")
	for page in main.PAGES:
		main._show_page(page)
		_check(main.page_title.tr(main.page_title.text) != main.page_title.text, "Translated page " + str(page))
	main._show_page(&"designer")
	var ui = main.designer
	ui.save_path = save_path
	_check(ui.tr("ui.designer.fuel_flow") == "巡航燃油流量", "Chinese cruise label")
	ui.length_input.value = 34
	ui._save_design()
	var digest := FileAccess.get_sha256(save_path)
	ui.length_input.value = 35
	var draft: AircraftConfiguration = ui.config
	var model: Node = ui.preview.aircraft.get_node("CentralFuselage")
	draft.performance.measured[&"sample"] = 12.0
	draft.performance.declared[&"sample"] = 13.0
	var before := var_to_bytes_with_objects(draft)
	_check(ui.status.tr(ui.status.text) == "未保存", "Chinese status")
	settings_button.pressed.emit()
	_check(not ui.visible and main.settings.visible, "Settings replaces designer")
	main.language.item_selected.emit(0)
	nav["ui.nav.designer"].pressed.emit()
	_check(ui.tr("ui.designer.fuel_flow") == "Cruise fuel flow", "English cruise label")
	_check(ui.status.tr(ui.status.text) == "Unsaved" and ui.visible, "Open designer refreshed")
	_check(not before.is_empty() and ui.config == draft and before == var_to_bytes_with_objects(draft), "Draft and performance unchanged")
	_check(model == ui.preview.aircraft.get_node("CentralFuselage"), "Preview not rebuilt")
	_check(ui.thrust.text == "130 kN" and draft.variant_id == &"aw_r90" and draft.display_name == "AW-R90", "IDs, model and units")
	_check(not digest.is_empty() and FileAccess.get_sha256(save_path) == digest, "Saved design unchanged")
	ui._load_design()
	_check(ui.config.fuselage.length_m == 34 and ui.status.tr(ui.status.text) == "Loaded", "Cross-language load")
	ui._status("", ERR_CANT_CREATE)
	manager.set_language("zh_CN")
	_check(ui.status.text == "保存失败（错误码 %d）" % ERR_CANT_CREATE, "Error template refreshed")
	manager.set_language("unsupported")
	_check(TranslationServer.get_locale() == "en" and main.week_label.text == "YEAR 1  |  WEEK 02", "Unsupported language fallback")
	var invalid := ConfigFile.new()
	invalid.set_value("interface", "language", "xx_YY")
	_check(invalid.save(manager.settings_path) == OK, "Write unsupported preference")
	TranslationServer.set_locale("zh_CN")
	manager.restore_language()
	_check(TranslationServer.get_locale() == "en", "Unsupported saved preference fallback")
	return true


func _check(ok: bool, description: String) -> void:
	if ok:
		print("PASS: " + description)
	else:
		failures += 1
		push_error("FAIL: " + description)
