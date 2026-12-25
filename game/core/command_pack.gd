class_name CommandPack
extends RefCounted
## The commands of a long run as one text: their JSON, compressed with gzip, in base64. It keeps a
## copied situation small. `RunData` reads it wherever it reads a list of commands.

## Bytes. More than any run of one hour, and small enough not to fill the memory.
const MAX_BYTES := 16_000_000


static func pack(commands: Array) -> String:
	var bytes := JSON.stringify(commands).to_utf8_buffer()
	return Marshalls.raw_to_base64(bytes.compress(FileAccess.COMPRESSION_GZIP))


## Problems go to `check`.
static func unpack(text: String, check: DataCheck) -> Array:
	var parsed: Variant = null
	if _is_base64_gzip(text):
		parsed = DataCheck.parse_json(_unzipped(text))
	if parsed is Array:
		return parsed
	check.fail("run", "'commands' is broken: it does not unpack into a list")
	return []


## Empty when the bytes are damaged or unpack to more than the limit. It prints nothing: the engine
## would, about both. The last four bytes of gzip say how long the result is, so one pass is enough:
## `decompress_dynamic` never returns from some damaged texts.
static func _unzipped(text: String) -> String:
	var printing := Engine.print_error_messages
	Engine.print_error_messages = false
	var packed := Marshalls.base64_to_raw(text)
	var size := packed.decode_u32(packed.size() - 4) if packed.size() >= 4 else 0
	var unzipped := ""
	if size > 0 and size <= MAX_BYTES:
		var bytes := packed.decompress(size, FileAccess.COMPRESSION_GZIP)
		unzipped = bytes.get_string_from_utf8()
	Engine.print_error_messages = printing
	return unzipped


## Checked first, so that the engine does not print errors about a text that is something else.
static func _is_base64_gzip(text: String) -> bool:
	var base64 := RegEx.create_from_string("^H4sI[A-Za-z0-9+/]*={0,2}$")
	return text.length() % 4 == 0 and base64.search(text) != null
