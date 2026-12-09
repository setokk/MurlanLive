class_name MuLiveYAML
extends RefCounted

## Lightweight, pure-GDScript replacement for the native "godot-yaml"
## GDExtension, used only to load this project's flat protocol
## configuration file (res://config/protocol-config.yml).
##
## The native addon has no wasm32 library, which breaks Web/HTML5
## exports. Since the config file only needs flat "key: value" scalar
## properties, a small parser avoids the need to compile and maintain
## a WebAssembly build of the extension.
##
## Intentionally NOT supported (not needed by this project's config):
## nested mappings, sequences/arrays, anchors, aliases, tags, or
## multiline block scalars.
##
## Usage:
##   var result: ParsedYAML = MuLiveYAML.load_file(path_to_config)
##   if result.has_error():
##       push_error("Could not read config.")
##       return
##   var data = result.get_data()
##   var port: int = data.get("protocol_port", 80)

## Reads a file from disk and parses it. Returns a ParsedYAML whose
## has_error() is true and whose data is empty if the file could not
## be found or opened.
static func load_file(path: String) -> ParsedYAML:
	if not FileAccess.file_exists(path):
		var message: String = "MuLiveYAML: file not found: %s" % path
		push_error(message)
		return ParsedYAML.new({}, message)

	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		var message: String = "MuLiveYAML: failed to open file (error %s): %s" % [
			str(FileAccess.get_open_error()), path
		]
		push_error(message)
		return ParsedYAML.new({}, message)

	var content: String = file.get_as_text()
	file.close()

	return parse_string(content)

## Parses the given text as the project's flat YAML-like format and
## returns a ParsedYAML wrapping the resulting dictionary. Malformed
## lines are skipped with a warning rather than causing an error.
static func parse_string(content: String) -> ParsedYAML:
	var data: Dictionary = {}

	if content.is_empty():
		return ParsedYAML.new(data)

	var lines: PackedStringArray = content.split("\n")

	for i in lines.size():
		var raw_line: String = lines[i]
		var line: String = raw_line.strip_edges()

		if line.is_empty():
			continue
		if line.begins_with("#"):
			continue

		var colon_index: int = _find_key_value_colon(line)
		if colon_index == -1:
			push_warning("MuLiveYAML: malformed line %d (missing ':'): %s" % [i + 1, raw_line])
			continue

		var key: String = line.substr(0, colon_index).strip_edges()
		var value_part: String = line.substr(colon_index + 1).strip_edges()

		if key.is_empty():
			push_warning("MuLiveYAML: malformed line %d (empty key): %s" % [i + 1, raw_line])
			continue

		data[key] = _parse_value(value_part)

	return ParsedYAML.new(data)

## Finds the index of the colon that separates key from value, i.e. the
## first colon that is not inside a quoted value. Returns -1 if none is
## found, so values like "http://localhost:80" are kept intact.
static func _find_key_value_colon(line: String) -> int:
	var in_single_quote: bool = false
	var in_double_quote: bool = false

	for i in line.length():
		var c: String = line[i]
		if c == "'" and not in_double_quote:
			in_single_quote = not in_single_quote
		elif c == "\"" and not in_single_quote:
			in_double_quote = not in_double_quote
		elif c == ":" and not in_single_quote and not in_double_quote:
			return i

	return -1

## Converts a trimmed "value" substring into its final typed value.
static func _parse_value(raw_value: String) -> Variant:
	if raw_value.is_empty():
		return ""

	# Quoted values stay strings verbatim (minus the surrounding quotes)
	# and never have a "#" inside them treated as a comment.
	if raw_value.length() >= 2:
		var first: String = raw_value[0]
		var last: String = raw_value[raw_value.length() - 1]
		if (first == "\"" and last == "\"") or (first == "'" and last == "'"):
			return raw_value.substr(1, raw_value.length() - 2)

	# Unquoted values may carry a trailing inline comment.
	var value: String = _strip_inline_comment(raw_value).strip_edges()

	if value == "true":
		return true
	if value == "false":
		return false
	if value.is_valid_int():
		return value.to_int()
	if value.is_valid_float():
		return value.to_float()

	return value

static func _strip_inline_comment(value: String) -> String:
	var hash_index: int = value.find("#")
	if hash_index == -1:
		return value
	return value.substr(0, hash_index)
