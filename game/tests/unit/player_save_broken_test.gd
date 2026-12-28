extends GdUnitTestSuite
## Whatever is in the save, the game opens: saves changed at random either open, start a dungeon and
## can be saved again, or are refused with a message. A failure names its seed.

const WORN := '[{"name": "Rusty sword", "kind": "weapon", "damage": 4}]'
const COAT := '{"name": "Coat", "kind": "armor", "max_health": 20, "bonuses": {"armor": 2}}'
const PLAYED := '"options": {"volume": 50, "language": "pt", "hints_done": 3}, "last_seed": 7'
## One save of each format the game ever wrote, by its version.
const OLD_SAVES: Array[String] = [
	'{"version": 1, %s, "dungeons_won": 2}' % PLAYED,
	'{"version": 2, %s, "dungeons_won": 2, "worn": %s}' % [PLAYED, WORN],
	'{"version": 3, %s, "dungeons_won": 2, "worn": %s, "best_times": {"6": 900}}' % [PLAYED, WORN],
	(
		'{"version": 4, %s, "dungeons_won": 2, "worn": [%s], "best_times": {"6": 900}}'
		% [PLAYED, COAT]
	),
	(
		'{"version": 5, %s, "dungeons_won": 2, "best_times": {"6": 900}, "run_times": {"6": 2700}}'
		% PLAYED
	),
	'{"version": 6, %s, "dungeons_won": 2, "best_times": {}, "run_times": {"6": 2700}}' % PLAYED,
]
const CASES_PER_SAVE := 400
## In yardsticks, as in `broken_data_test`.
const MAX_CASE := 40.0
const MAX_PROBLEMS := 10

var _printed := Printed.new()
var _path: String
var _problems := PackedStringArray()
var _opened := 0
var _yardstick := 0


func before_test() -> void:
	_path = create_temp_dir("broken_save").path_join("player.json")


func test_saves_of_every_older_format_open() -> void:
	for text in OLD_SAVES:
		_write(text)

		var save := PlayerSave.load_file(_path)

		assert_str(save.set_aside).is_empty()
		assert_int(save.last_seed).is_equal(7)
		assert_int(save.dungeons_won).is_equal(2)


func test_broken_saves_open_or_are_refused() -> void:
	var cases := BrokenDataCases.of(PackedStringArray(OLD_SAVES), CASES_PER_SAVE)
	var history := RunLog.new()
	var capture := ErrorCapture.new(history)
	_yardstick = Yardstick.usec()
	OS.add_logger(capture)
	OS.add_logger(_printed)
	for case: Array in cases:
		_run_case(case, history)
		history.clear()
	OS.remove_logger(capture)
	OS.remove_logger(_printed)

	print("broken saves: %d read, %d opened" % [cases.size(), _opened])
	assert_int(cases.size()).is_equal(OLD_SAVES.size() * CASES_PER_SAVE)
	assert_str("\n".join(_problems)).is_empty()
	assert_int(_opened).is_between(cases.size() / 20, cases.size() - cases.size() / 20)


func _run_case(case: Array, history: RunLog) -> void:
	_remove_saves()
	_write_broken(case[0], case[1])
	_printed.lines.clear()
	var start := Time.get_ticks_usec()
	var problem := _try()
	var usec := Time.get_ticks_usec() - start
	if problem.is_empty() and history.error_count() > 0:
		problem = "printed " + " | ".join(history.errors().slice(0, 2))
	if problem.is_empty() and not _printed.lines.is_empty():
		problem = "printed " + _printed.lines[0]
	if problem.is_empty():
		problem = _slow(usec)
	if problem and _problems.size() < MAX_PROBLEMS:
		_problems.append("seed %d of %s: %s" % [case[1], case[0].left(15), problem])


## Only a case that looks slow is worth another yardstick: the computer may be busy now.
func _slow(usec: int) -> String:
	if usec <= MAX_CASE * _yardstick:
		return ""
	_yardstick = Yardstick.usec()
	return "" if usec <= MAX_CASE * _yardstick else "took %d ms" % (usec / 1000)


## Opens the save as the game does. Returns what went wrong, or "".
func _try() -> String:
	var save := PlayerSave.load_file(_path)
	if not save.set_aside.is_empty():
		return "" if FileAccess.file_exists(save.set_aside) else "the refused save is gone"
	_opened += 1
	_play(save)
	if save.save_file(_path) != OK:
		return "cannot be saved again"
	var again := PlayerSave.load_file(_path)
	return "" if again.set_aside.is_empty() else "is refused after being saved again"


func _play(save: PlayerSave) -> void:
	GameOptions.load_from(_path)
	HintMemory.done(_path)
	var world: World = auto_free(World.new())
	DungeonDescent.new(save.last_seed).enter(world, save.worn)
	for tick in 10:
		world.step()


func _remove_saves() -> void:
	for file in DirAccess.get_files_at(_path.get_base_dir()):
		DirAccess.remove_absolute(_path.get_base_dir().path_join(file))


## Every fourth case breaks bytes instead of the JSON, as a failing disk would: such a file need not
## be a text anymore.
func _write_broken(good: String, seed_value: int) -> void:
	var rng := Rng.new(seed_value)
	if rng.range_int(1, 4) > 1:
		_write(DataMutator.new(seed_value).broken(good))
		return
	var bytes := good.to_utf8_buffer()
	for change in rng.range_int(1, 3):
		bytes[rng.range_int(0, bytes.size() - 1)] = rng.range_int(0, 255)
	FileAccess.open(_path, FileAccess.WRITE).store_buffer(bytes)


func _write(text: String) -> void:
	FileAccess.open(_path, FileAccess.WRITE).store_string(text)


## A storage that keeps nothing: the game says so and goes on.
func test_a_save_that_cannot_be_written_is_told_once() -> void:
	SaveNews.forget()
	var nowhere := _path.path_join("no_folder/player.json")

	assert_int(PlayerSave.new().save_file(nowhere)).is_not_equal(OK)
	assert_str(SaveNews.take()).is_equal(SaveNews.NOT_KEPT)
	PlayerSave.new().save_file(nowhere)

	assert_str(SaveNews.take()).is_empty()


func test_a_refused_save_is_told() -> void:
	SaveNews.forget()
	_write("broken")

	PlayerSave.load_file(_path)

	assert_str(SaveNews.take()).is_equal(SaveNews.SET_ASIDE)


func test_a_save_that_is_too_large_is_refused() -> void:
	_write('{"version": 4, "options": {"x": "%s"}}' % "a".repeat(PlayerSave.MAX_BYTES))

	assert_str(PlayerSave.load_file(_path).set_aside).is_not_empty()


## Lines that the engine prints as errors without an error of the logger, such as about bytes
## that are no text.
class Printed:
	extends Logger
	var lines := PackedStringArray()

	func _log_message(message: String, error: bool) -> void:
		if error:
			lines.append(message.strip_edges())
