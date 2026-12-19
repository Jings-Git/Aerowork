extends Node
## UI language only. Godot owns translation lookup and change notifications.

const LANGUAGES := {"en": "ui.language.english", "zh_CN": "ui.language.chinese"}
const DEFAULT_LOCALE := "en"

var settings_path := "user://localization.cfg"


func _ready() -> void:
	restore_language()


func restore_language() -> void:
	var settings := ConfigFile.new()
	var locale := DEFAULT_LOCALE
	if settings.load(settings_path) == OK:
		locale = str(settings.get_value("interface", "language", DEFAULT_LOCALE))
	_apply(locale)


func set_language(locale: String) -> Error:
	_apply(locale)
	var settings := ConfigFile.new()
	settings.set_value("interface", "language", TranslationServer.get_locale())
	return settings.save(settings_path)


func _apply(locale: String) -> void:
	TranslationServer.set_locale(locale if LANGUAGES.has(locale) else DEFAULT_LOCALE)
