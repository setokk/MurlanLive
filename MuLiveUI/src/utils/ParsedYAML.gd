class_name ParsedYAML
extends RefCounted

## Result of a MuLiveYAML parse: either the parsed key/value data, or a
## diagnostic message describing why parsing failed.

var _data: Dictionary
var _error: String

func _init(data: Dictionary, error: String = "") -> void:
	self._data = data
	self._error = error

func has_error() -> bool:
	return not self._error.is_empty()

func get_error() -> String:
	return self._error

## Returns a wrapper over the parsed dictionary that supports both
## dot-notation property access (e.g. "data.protocol_version") and
## Dictionary-style access (e.g. "data.get('protocol_use_tls', false)").
func get_data() -> YAMLData:
	return YAMLData.new(self._data)
