extends GdUnitTestSuite
## The story of the pact in the square: its lines, what they change with and the line of the demon.

const STORY: TownStory = preload("res://features/town/story.tres")
const TEXTS := "res://features/language/texts.csv"
const MOMENTS: Array[String] = [StoryMemory.FIRST, StoryMemory.DEATH, StoryMemory.WIN]


func test_each_villager_has_other_lines_at_each_moment() -> void:
	var all := {}
	for villager in TownSquare.VILLAGERS.size():
		for moment: String in MOMENTS:
			var lines := STORY.lines_for(moment, villager)
			assert_int(lines.size()).is_greater(0)
			for key: String in lines:
				all[key] = true

	assert_int(all.size()).is_greater_equal(8)


func test_each_line_is_short_and_in_both_languages() -> void:
	var texts := _texts()
	var keys: Array[String] = [STORY.demon_line]
	for moment: String in MOMENTS:
		for villager in TownSquare.VILLAGERS.size():
			keys.append_array(Array(STORY.lines_for(moment, villager)))

	for key: String in keys:
		assert_array(texts.keys()).contains([key])
		for text: String in texts.get(key, []):
			assert_str(text).is_not_empty()
			assert_int(_sentences(text)).override_failure_message(key).is_between(1, 2)


func test_the_line_of_an_event_is_said_before_the_story() -> void:
	var lines := STORY.lines_for(StoryMemory.FIRST, 1, "EVENT_BELL")

	assert_str(lines[0]).is_equal("EVENT_BELL")
	assert_array(Array(lines).slice(1)).is_equal(Array(STORY.lines_for(StoryMemory.FIRST, 1)))


func test_the_last_death_or_win_is_remembered() -> void:
	var path := _path()
	assert_str(StoryMemory.moment(path)).is_equal(StoryMemory.FIRST)

	StoryMemory.end_run(path, Outcome.Result.LOST)
	assert_str(StoryMemory.moment(path)).is_equal(StoryMemory.DEATH)

	StoryMemory.end_run(path, Outcome.Result.WON)
	assert_str(StoryMemory.moment(path)).is_equal(StoryMemory.WIN)


func test_the_demon_speaks_once_after_the_first_death() -> void:
	var path := _path()
	assert_bool(StoryMemory.take_demon_line(path)).is_false()
	StoryMemory.end_run(path, Outcome.Result.LOST)

	assert_bool(StoryMemory.take_demon_line(path)).is_true()
	assert_bool(StoryMemory.take_demon_line(path)).is_false()


func test_without_a_file_nothing_is_remembered() -> void:
	StoryMemory.end_run("", Outcome.Result.LOST)

	assert_str(StoryMemory.moment("")).is_equal(StoryMemory.FIRST)
	assert_bool(StoryMemory.take_demon_line("")).is_false()


func _path() -> String:
	var path := create_temp_dir("story").path_join("player.json")
	DirAccess.remove_absolute(path)
	return path


## The texts of each key, one for each language.
static func _texts() -> Dictionary:
	var file := FileAccess.open(TEXTS, FileAccess.READ)
	var texts := {}
	while not file.eof_reached():
		var row := file.get_csv_line()
		if row.size() == 3:
			texts[row[0]] = [row[1], row[2]]
	return texts


static func _sentences(text: String) -> int:
	var ends := RegEx.create_from_string("[.!?]+")
	return ends.search_all(text).size()
