class_name KeptRun
extends RefCounted
## A run of the published game that was left before its end, as text: how it began and the
## player's commands. The format is in `docs/save.md`.

const KEYS: Array[String] = [
	"format", "version", "seed", "chosen", "worn", "ticks", "hash", "commands"
]
const FORMAT := 1
## Characters. The commands are packed, so a run of one hour is far shorter.
const MAX_TEXT := 4_000_000

## Empty when the run can go on. Otherwise the key of `texts.csv` that says why not.
var refusal := ""
var seed_value := 0
## Whether the player chose the seed, so that the run leaves the progress alone.
var chosen := false
## What the hero wore when the run began.
var worn: Array[Item] = []
var ticks := 0
var state_hash := ""
var commands: RunData


## `recording` is what `World.recording` gives, and `end_hash` the hash of its last tick.
static func write(
	recording: Dictionary, end_hash: String, chosen_seed: bool, start_worn: Array[Item]
) -> String:
	var data := {
		"format": FORMAT,
		"version": GameVersion.commit(),
		"seed": recording["seed"],
		"chosen": chosen_seed,
		"worn": LootData.write_worn(start_worn),
		"ticks": recording["ticks"],
		"hash": end_hash,
		"commands": CommandPack.pack(recording["commands"]),
	}
	return JSON.stringify(data)


static func read(text: String) -> KeptRun:
	var run := KeptRun.new()
	var parsed: Variant = null
	if text.length() <= MAX_TEXT:
		parsed = DataCheck.parse_json(text)
	if text.length() > MAX_TEXT:
		run.refusal = "KEPT_TOO_LONG"
	elif not parsed is Dictionary:
		run.refusal = "KEPT_BROKEN"
	else:
		run.refusal = _refusal_of(parsed)
		if run.refusal.is_empty():
			run._read_parts(parsed)
	return run


## Before the parts are read: another version may have other ones.
static func _refusal_of(data: Dictionary) -> String:
	if str(data.get("version")) != GameVersion.commit():
		return "KEPT_OTHER_VERSION"
	var length: Variant = data.get("ticks")
	if length is float and length > RunData.MAX_TICKS:
		return "KEPT_TOO_LONG"
	return ""


func _read_parts(data: Dictionary) -> void:
	var check := DataCheck.new()
	check.object(data, "kept run", KEYS)
	if check.integer(data, "format", "kept run") != FORMAT:
		check.fail("kept run", "unknown format")
	seed_value = check.integer(data, "seed", "kept run")
	chosen = check.boolean(data, "chosen", "kept run")
	worn = LootData.read_worn(check.list(data, "worn", "kept run"), "worn", check)
	ticks = RunData.read_ticks(data, "kept run", check)
	state_hash = str(data.get("hash"))
	# A run without actors: only its commands are wanted.
	var run_part := {"seed": 0, "bounds": [0, 0, 1, 1], "actors": []}
	run_part["commands"] = data.get("commands")
	commands = RunData.read(run_part, check)
	if not check.errors.is_empty():
		refusal = "KEPT_BROKEN"
