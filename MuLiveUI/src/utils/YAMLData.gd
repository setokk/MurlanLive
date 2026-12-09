class_name YAMLData
var _values: Dictionary

func _init(values: Dictionary) -> void:
	self._values = values

## Enables "data.some_key" dot-notation access. Returns null for a
## key that was not present in the parsed file.
func _get(property: StringName) -> Variant:
	return self._values.get(String(property))

## Dictionary-style access with a default, e.g. data.get("x", false).
func get_val(key: String, default: Variant = null) -> Variant:
	return self._values.get(key, default)

func has(key: String) -> bool:
	return self._values.has(key)

func to_dict() -> Dictionary:
	return self._values.duplicate()
