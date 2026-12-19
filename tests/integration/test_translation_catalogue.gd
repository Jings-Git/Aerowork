extends SceneTree
## Run from the source checkout after Godot import.

const CSV := "res://data/localization/ui.csv"
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var complete := _validate()
	print("Translation catalogue: %d failure(s)" % failures)
	quit(0 if complete and failures == 0 else 1)


func _validate() -> bool:
	var csv := FileAccess.open(CSV, FileAccess.READ)
	if csv == null:
		push_error("Missing " + CSV)
		return false
	var header := csv.get_csv_line()
	var expected := PackedStringArray(["keys"])
	expected.append_array(PackedStringArray(root.get_node("LocalizationManager").LANGUAGES.keys()))
	if header != expected:
		push_error("Unexpected translation columns: " + str(header))
		return false
	var keys := {}
	var valid := RegEx.create_from_string(r"^ui\.[a-z][a-z0-9_]*\.[a-z][a-z0-9_]*$")
	var placeholder := RegEx.create_from_string(r"\{[a-z][a-z0-9_]*\}")
	while csv.get_position() < csv.get_length():
		var row := csv.get_csv_line()
		if row.size() == 1 and row[0].is_empty():
			continue
		var key := row[0]
		var english_key := row.size() > 1 and key == row[1] and not key.begins_with("ui.") and not "{" in key
		_require(english_key or valid.search(key) != null, "Invalid key: " + key)
		_require(not keys.has(key), "Duplicate key: " + key)
		if row.size() != header.size():
			_require(false, "Missing or extra translation column: " + key)
			continue
		keys[key] = true
		var parameters: Array[String] = []
		for column in range(1, row.size()):
			var value := row[column]
			var locale := header[column]
			var context := key + " / " + locale
			_require(not value.strip_edges().is_empty(), "Empty translation: " + context)
			var tokens: Array[String] = []
			for token in placeholder.search_all(value):
				tokens.append(token.get_string())
			tokens.sort()
			if column == 1:
				parameters = tokens
			var rest := placeholder.sub(value, "", true)
			_require(tokens == parameters and not ("{" in rest or "}" in rest), "Bad template: " + context)
			var translation := TranslationServer.get_translation_object(locale)
			_require(translation != null and translation.get_message(key) == value, "Missing or stale import: " + context)

	var references := {}
	var pattern := RegEx.create_from_string("[\"']([^\"'\\n]*)[\"']")
	for folder in ["res://scripts", "res://scenes", "res://resources", "res://data"]:
		if not _scan(folder, pattern, references, keys):
			return false
	for key in references:
		_require(keys.has(key), "Unknown key %s in %s" % [key, references[key]])
	for key in keys:
		_require(references.has(key), "Unused key: " + key)
	print("CSV keys: %d, referenced keys: %d" % [keys.size(), references.size()])
	return not keys.is_empty()


func _scan(folder: String, pattern: RegEx, references: Dictionary, keys: Dictionary) -> bool:
	for directory in DirAccess.get_directories_at(folder):
		if not _scan(folder.path_join(directory), pattern, references, keys):
			return false
	for file in DirAccess.get_files_at(folder):
		if file.get_extension() in ["gd", "tscn", "tres"]:
			var path := folder.path_join(file)
			for result in pattern.search_all(FileAccess.get_file_as_string(path)):
				var key := result.get_string(1)
				if key.begins_with("ui.") or keys.has(key):
					references[key] = path
	return true


func _require(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
