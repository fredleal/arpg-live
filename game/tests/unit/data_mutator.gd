class_name DataMutator
extends RefCounted
## Breaks the text of good data at random, from a seed: the same seed gives the same broken text.

## A text that starts with this is written into the JSON as it is, without quotes.
const RAW := "@raw:"
const BAD_VALUES: Array = [
	null,
	true,
	false,
	"",
	"x",
	"H4sIAAAA",
	[],
	{},
	[[[[1]]]],
	{"a": 1},
	0,
	-1,
	0.5,
	2147483648,
	-9223372036854775808.0,
	"@raw:1e30",
	"@raw:-1e30",
	"@raw:1e999",
	"@raw:-1e999",
	1000000000,
]
const CHARACTERS := '{}[],:"0123456789.-+eE#= \\xH'
const REPEATS: Array[int] = [2, 3, 50, 2000]
## Characters that repeating one part may add. Repeating a repeated part would fill the memory.
const MAX_GROWTH := 1_000_000

var _rng: Rng


func _init(seed_value: int) -> void:
	_rng = Rng.new(seed_value)


## `good` is a JSON object. One to three of its parts are broken, or its text.
func broken(good: String) -> String:
	var data: Dictionary = JSON.parse_string(good)
	if data.get("commands") is Array and _chance(4):
		data["commands"] = _broken_pack(data["commands"])
	for change in _rng.range_int(0, 3):
		_break_part(data)
	var text := _unquote_raw(JSON.stringify(data))
	return _break_text(text) if _chance(4) else text


func _chance(one_in: int) -> bool:
	return _rng.range_int(1, one_in) == 1


func _pick(from: Array) -> Variant:
	return from[_rng.range_int(0, from.size() - 1)]


## A copy: the parts of a constant cannot be broken further.
func _bad_value() -> Variant:
	return _copy(_pick(BAD_VALUES))


static func _copy(value: Variant) -> Variant:
	return value.duplicate(true) if value is Array or value is Dictionary else value


func _character() -> String:
	return CHARACTERS[_rng.range_int(0, CHARACTERS.length() - 1)]


func _break_part(data: Dictionary) -> void:
	var places: Array = []
	_collect(data, places)
	if places.is_empty():
		return
	var place: Array = _pick(places)
	var holder: Variant = place[0]
	var key: Variant = place[1]
	match _rng.range_int(0, 3):
		0:
			holder[key] = _bad_value()
		1:
			if holder is Array:
				holder.remove_at(key)
			else:
				holder.erase(key)
		2:
			_repeat(holder, key)
		3:
			holder[key] = _nudged(holder[key])


## Every part of the data, each as what holds it and its key or index there.
func _collect(holder: Variant, places: Array) -> void:
	var keys: Array = holder.keys() if holder is Dictionary else range(holder.size())
	for key: Variant in keys:
		places.append([holder, key])
		if holder[key] is Dictionary or holder[key] is Array:
			_collect(holder[key], places)


## Real copies: a change inside a part that all of them share would count once for each.
func _repeat(holder: Variant, key: Variant) -> void:
	if holder is Dictionary:
		holder["%s2" % key] = _copy(holder[key])
		return
	var fits := MAX_GROWTH / JSON.stringify(holder[key]).length()
	for time in mini(_pick(REPEATS), fits):
		holder.append(_copy(holder[key]))


func _nudged(value: Variant) -> Variant:
	if value is float or value is int:
		return value * _pick([-1, 1000, 1000000000000]) + _pick([-1, 0, 0.5, 1])
	if value is String:
		return value.substr(0, _rng.range_int(0, value.length())) + _pick(["", "#", "."])
	return _bad_value()


func _broken_pack(commands: Array) -> String:
	var pack := CommandPack.pack(commands)
	return pack if _chance(4) else _break_text(pack)


func _break_text(text: String) -> String:
	var at := _rng.range_int(0, maxi(text.length() - 1, 0))
	match _rng.range_int(0, 3):
		0:
			return text.substr(0, at)
		1:
			return text.substr(0, at) + _character() + text.substr(at + 1)
		2:
			return text.substr(0, at) + _character() + text.substr(at)
	return text.substr(0, at) + text.substr(at / 2)


static func _unquote_raw(text: String) -> String:
	return RegEx.create_from_string('"%s([^"]*)"' % RAW).sub(text, "$1", true)
