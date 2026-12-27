class_name Snapshot
extends RefCounted
## The whole state of a simulation as bytes and back, so that a run can go on without being run
## again (ADR 0052). `SnapshotFields` says what is saved.

## A larger snapshot, unpacked, is taken for a broken one.
const MAX_SIZE := 16_000_000
const HASH_SIZE := 32


static func take(simulation: Simulation) -> PackedByteArray:
	var writer := SnapshotWriter.new()
	var living := simulation.near.living.map(func(each: SimActor) -> int: return each.id)
	var data := [writer.encode(simulation), living, writer.table]
	var packed := var_to_bytes(data).compress(FileAccess.COMPRESSION_GZIP)
	return _sha256(packed) + packed


## Null when the bytes are not as `take` made them. They must be of this build of the game.
static func restore(bytes: PackedByteArray) -> Simulation:
	var packed := bytes.slice(HASH_SIZE)
	if bytes.size() <= HASH_SIZE or bytes.slice(0, HASH_SIZE) != _sha256(packed):
		return null
	var raw := packed.decompress_dynamic(MAX_SIZE, FileAccess.COMPRESSION_GZIP)
	var data: Array = bytes_to_var(raw)
	var reader := SnapshotReader.new(data[2])
	var simulation: Simulation = reader.decode(data[0])
	_find_bodies(simulation, data[1])
	return simulation


## Who is near a point follows from the actors and from who of them is still in the fight.
static func _find_bodies(simulation: Simulation, living: Array) -> void:
	for each: SimActor in simulation.actors():
		simulation.near.add(each)
	for each: SimActor in simulation.actors():
		if not living.has(each.id):
			simulation.near.remove(each)
	simulation.routes()


static func _sha256(bytes: PackedByteArray) -> PackedByteArray:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	if not bytes.is_empty():
		context.update(bytes)
	return context.finish()
