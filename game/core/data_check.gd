class_name DataCheck
extends RefCounted
## Reads values from parsed data, such as JSON, and keeps a message for each thing that is
## missing, unknown or of the wrong kind. Only `object` reports missing keys: getters stay quiet.

## More would fill the memory: a text can have millions of broken parts.
const MAX_ERRORS := 100

var errors := PackedStringArray()


## The value of a JSON text, or null when it is not one. It prints nothing: the engine would, about
## numbers or characters that it cannot hold.
static func parse_json(text: String) -> Variant:
	var printing := Engine.print_error_messages
	Engine.print_error_messages = false
	var json := JSON.new()
	var parsed: Variant = json.data if json.parse(text) == OK else null
	Engine.print_error_messages = printing
	return parsed


func fail(where: String, message: String) -> void:
	if errors.size() < MAX_ERRORS:
		errors.append("%s: %s" % [where, message])


## Refuses a number below `minimum`. Missing keys and other kinds are for the getters.
func at_least(data: Dictionary, key: String, minimum: int, where: String) -> void:
	var value: Variant = data.get(key)
	if (value is float or value is int) and value < minimum:
		fail(where, "'%s' must be at least %d" % [key, minimum])


## Returns an empty dictionary when `value` is not one.
func object(value: Variant, where: String, required: Array, optional: Array = []) -> Dictionary:
	if not value is Dictionary:
		fail(where, "must be an object")
		return {}
	for key: String in required:
		if not value.has(key):
			fail(where, "missing '%s'" % key)
	for key: String in value:
		if not (key in required or key in optional):
			fail(where, "unknown key '%s'" % key)
	return value


func list(data: Dictionary, key: String, where: String) -> Array:
	var value: Variant = data.get(key, [])
	if value is Array:
		return value
	fail(where, "'%s' must be a list" % key)
	return []


func number(data: Dictionary, key: String, where: String) -> float:
	var value: Variant = data.get(key, 0)
	if value is float or value is int:
		return value
	fail(where, "'%s' must be a number" % key)
	return 0.0


func integer(data: Dictionary, key: String, where: String) -> int:
	var value: Variant = data.get(key, 0)
	if (value is float or value is int) and value == int(value):
		return int(value)
	fail(where, "'%s' must be a whole number" % key)
	return 0


func boolean(data: Dictionary, key: String, where: String) -> bool:
	var value: Variant = data.get(key, false)
	if value is bool:
		return value
	fail(where, "'%s' must be true or false" % key)
	return false


## A text, or "" when there is none.
func text(data: Dictionary, key: String, where: String) -> String:
	var value: Variant = data.get(key, "")
	if value is String:
		return value
	fail(where, "'%s' must be a text" % key)
	return ""


## A list of exactly `size` numbers.
func numbers(data: Dictionary, key: String, where: String, size: int) -> Array:
	var zeros := []
	zeros.resize(size)
	zeros.fill(0.0)
	var value: Variant = data.get(key, zeros)
	var is_number := func(each: Variant) -> bool: return each is float or each is int
	if value is Array and value.size() == size and value.all(is_number):
		return value
	fail(where, "'%s' must be a list of %d numbers" % [key, size])
	return zeros


func point(data: Dictionary, key: String, where: String) -> Vector2:
	var values := numbers(data, key, where, 2)
	return Vector2(values[0], values[1])
