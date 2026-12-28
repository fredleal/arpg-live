extends GdUnitTestSuite
## The piece of the town: its file is the one made from the notes, and it repeats.

const FOLDER := "res://features/sound/town_theme"


func test_it_lasts_60_to_90_seconds_and_repeats() -> void:
	var piece: AudioStreamOggVorbis = load(FOLDER + ".ogg")

	assert_float(piece.get_length()).is_between(60.0, 90.0)
	assert_bool(piece.loop).is_true()


## After a change of the notes, `tools/music/render.py` makes the file again (SOURCES.md).
func test_the_file_was_made_from_the_notes_as_they_are() -> void:
	var made_from := FileAccess.get_file_as_string(FOLDER + ".md5").strip_edges()

	assert_str(made_from).is_equal(FileAccess.get_md5(FOLDER + ".json"))
