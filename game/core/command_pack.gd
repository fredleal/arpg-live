class_name CommandPack
extends RefCounted
## The commands of a long run as one text: their JSON, compressed with gzip, in base64. It keeps a
## copied situation small. `RunData` reads it wherever it reads a list of commands.

## Bytes. More than any run of one hour, and small enough not to fill the memory.
const MAX_BYTES := 32_000_000


static func pack(commands: Array) -> String:
	var bytes := JSON.stringify(commands).to_utf8_buffer()
	return Marshalls.raw_to_base64(bytes.compress(FileAccess.COMPRESSION_GZIP))


## Problems go to `check`.
static func unpack(text: String, check: DataCheck) -> Array:
	var json := JSON.new()
	var parsed: Variant = null
	if _is_base64_gzip(text):
		var packed := Marshalls.base64_to_raw(text)
		var bytes := packed.decompress_dynamic(MAX_BYTES, FileAccess.COMPRESSION_GZIP)
		if json.parse(bytes.get_string_from_utf8()) == OK:
			parsed = json.data
	if parsed is Array:
		return parsed
	check.fail("run", "'commands' is broken: it does not unpack into a list")
	return []


## Checked first, so that the engine does not print errors about a text that is something else.
static func _is_base64_gzip(text: String) -> bool:
	var base64 := RegEx.create_from_string("^H4sI[A-Za-z0-9+/]*={0,2}$")
	return text.length() % 4 == 0 and base64.search(text) != null
