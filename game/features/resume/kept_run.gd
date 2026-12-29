class_name KeptRun
extends RefCounted
## A run of the published game that was left before its end, as text. The format is in
## `docs/save.md`.

const KEYS: Array[String] = [
	"format", "version", "seed", "chosen", "worn", "floor", "tally", "places", "hash", "state"
]
const FORMAT := 1
## Characters. A state is some tens of thousands.
const MAX_TEXT := 4_000_000

## Empty when the run can go on. Otherwise the key of `texts.csv` that says why not.
var refusal := ""
var seed_value := 0
## Whether the player chose the seed, so that the run leaves the progress alone.
var chosen := false
## What the hero wore when the run began.
var worn: Array[Item] = []
var floor_number := 1
var tally := RunTally.new(Outcome.HERO)
## The tiles of the floor the hero has been on, for the minimap.
var places: Array[Vector2] = []
## The state of the floor that was left.
var simulation: Simulation


## The text of this run, with the state that `simulation` has now.
func write() -> String:
	var tiles: Array[float] = []
	for place in places:
		tiles.append_array([place.x, place.y])
	var data := {
		"format": FORMAT,
		"version": BuildVersion.commit(),
		"seed": seed_value,
		"chosen": chosen,
		"worn": LootData.write_worn(worn),
		"floor": floor_number,
		"tally": tally.write(),
		"places": tiles,
		"hash": StateHash.of(simulation),
		"state": Marshalls.raw_to_base64(Snapshot.take(simulation)),
	}
	return JSON.stringify(data)


## What the kept run of `text` leaves in the save at `save_path`, before it is thrown away: its
## gold, and a roll of the dice when the hero was hunted. A run that cannot be read leaves nothing,
## and nor does one of a chosen seed.
static func pay_leaving(text: String, save_path: String) -> void:
	if text.is_empty():
		return
	var run := read(text)
	if not run.refusal.is_empty() or run.chosen:
		return
	var hunted := DeathDice.is_hunted(run.simulation)
	if run.simulation.gold.held == 0 and not hunted:
		return
	var save := PlayerSave.load_file(save_path)
	save.purse.gold += run.simulation.gold.held
	if hunted:
		DeathDice.die(save, run.seed_value)
	save.save_file(save_path)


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
	if str(data.get("version")) != BuildVersion.commit():
		return "KEPT_OTHER_VERSION"
	var counted: Variant = data.get("tally")
	var ticks: Variant = counted.get("ticks") if counted is Dictionary else null
	if ticks is float and ticks > RunData.MAX_TICKS:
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
	floor_number = check.integer(data, "floor", "kept run")
	if floor_number < 1 or floor_number > DungeonDescent.FLOORS.count():
		check.fail("kept run", "no such floor")
	_read_counted(data, check)
	if check.errors.is_empty():
		simulation = Snapshot.restore(Marshalls.base64_to_raw(str(data["state"])))
	if simulation == null or StateHash.of(simulation) != str(data["hash"]):
		refusal = "KEPT_BROKEN"


func _read_counted(data: Dictionary, check: DataCheck) -> void:
	var counted: Variant = data.get("tally")
	if counted is Dictionary:
		tally.read(counted)
	else:
		check.fail("kept run", "'tally' must be an object")
	var tiles := check.list(data, "places", "kept run")
	for index in range(0, tiles.size() - 1, 2):
		if tiles[index] is float and tiles[index + 1] is float:
			places.append(Vector2(tiles[index], tiles[index + 1]))
