class_name SnapshotWriter
extends RefCounted
## Turns a value of a simulation into plain values. An object goes into `table` once and is named
## by its place there, so that two names for one object stay one object.

enum Tag { ARRAY, DICTIONARY, OBJECT }
enum Entry { FILE, FIELDS, RNG }

## One entry for each object: its `Entry` and what that one needs.
var table: Array = []
var _places: Dictionary[Object, int] = {}


func encode(value: Variant) -> Variant:
	match typeof(value):
		TYPE_ARRAY:
			return [Tag.ARRAY, value.map(encode)]
		TYPE_DICTIONARY:
			var pairs: Array = []
			for key: Variant in value:
				pairs.append([encode(key), encode(value[key])])
			return [Tag.DICTIONARY, pairs]
		TYPE_OBJECT:
			return null if value == null else [Tag.OBJECT, _place(value)]
	return value


func _place(object: Object) -> int:
	if _places.has(object):
		return _places[object]
	var place := table.size()
	_places[object] = place
	table.append(null)
	table[place] = _entry(object)
	return place


## A resource of a file is named by its path, so that it stays the very one of the game.
func _entry(object: Object) -> Array:
	if object is Resource and not object.resource_path.is_empty():
		return [Entry.FILE, object.resource_path]
	if object is Rng:
		return [Entry.RNG, object.saved()]
	var fields := {}
	for field: String in SnapshotFields.of(object):
		fields[field] = encode(object.get(field))
	var title := String((object.get_script() as Script).get_global_name())
	return [Entry.FIELDS, title, fields]
