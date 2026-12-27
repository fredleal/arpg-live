class_name SnapshotReader
extends RefCounted
## Builds the objects of a table of `SnapshotWriter` again, and reads values that name them.

var _objects: Array[Object] = []


## All objects are made before any is filled, so that they can name each other.
func _init(table: Array) -> void:
	for entry: Array in table:
		_objects.append(_make(entry))
	for place in table.size():
		if table[place][0] == SnapshotWriter.Entry.FIELDS:
			_fill(_objects[place], table[place][2])


func decode(value: Variant) -> Variant:
	if typeof(value) != TYPE_ARRAY:
		return value
	match value[0]:
		SnapshotWriter.Tag.ARRAY:
			return value[1].map(decode)
		SnapshotWriter.Tag.DICTIONARY:
			var found := {}
			for pair: Array in value[1]:
				found[decode(pair[0])] = decode(pair[1])
			return found
	return _objects[value[1]]


func _fill(object: Object, fields: Dictionary) -> void:
	for field: String in fields:
		var now: Variant = object.get(field)
		var value: Variant = decode(fields[field])
		# A typed list or table takes the values, not the untyped one that holds them.
		if now is Array or now is Dictionary:
			now.assign(value)
		else:
			object.set(field, value)


static func _make(entry: Array) -> Object:
	match entry[0]:
		SnapshotWriter.Entry.FILE:
			return _load(entry[1])
		SnapshotWriter.Entry.RNG:
			var rng := Rng.new()
			rng.restore(entry[1])
			return rng
	return _blank(entry[1])


## An object of the class, to be filled. The arguments it asks for are all overwritten.
static func _blank(title: String) -> Object:
	var made := _blank_with_arguments(title)
	for found: Dictionary in ProjectSettings.get_global_class_list():
		if made == null and found["class"] == title:
			made = load(found["path"]).new()
	return made


## Null for a class whose `new` asks for nothing.
static func _blank_with_arguments(title: String) -> Object:
	var at := Vector2.ZERO
	var made: Object = null
	match title:
		"Simulation":
			made = Simulation.new(0, Rect2())
		"SimActor":
			made = SimActor.new(0, ActorStats.new(), at)
		"Health":
			made = Health.new(0)
		"Modifier":
			made = Modifier.new(Item.Stat.DAMAGE, 0.0)
		"FloorMap":
			made = FloorMap.new(Vector2i.ZERO, PackedStringArray())
		"Arrow":
			made = Arrow.new(0, null, at, at)
		"Chest":
			made = Chest.new(0, at, PackedInt32Array(), null)
		"FloorItem":
			made = FloorItem.new(0, null, at)
		"Arena":
			made = Arena.new(Rect2i(), null)
	return made


## The resource of a file, or the one inside a file that has this path.
static func _load(path: String) -> Resource:
	var file := path.get_slice("::", 0)
	var found: Resource = load(file)
	return found if file == path else _inside(found, path, [])


static func _inside(value: Variant, path: String, seen: Array) -> Resource:
	if value is Resource:
		if value.resource_path == path:
			return value
		if seen.has(value):
			return null
		seen.append(value)
		return _inside(SnapshotFields.of(value).map(value.get), path, seen)
	var parts: Array = []
	if value is Array:
		parts = value
	elif value is Dictionary:
		parts = value.keys() + value.values()
	for part: Variant in parts:
		var found := _inside(part, path, seen)
		if found != null:
			return found
	return null
