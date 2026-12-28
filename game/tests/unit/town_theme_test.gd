extends GdUnitTestSuite
## The piece of the town and the church: its files are the ones made from the notes, and they repeat.

const FOLDER := "res://features/sound/town_theme"


func test_both_mixes_last_60_to_90_seconds_and_repeat() -> void:
	for mix: String in ["town", "church"]:
		var piece: AudioStreamOggVorbis = load("res://features/sound/%s_theme.ogg" % mix)

		assert_float(piece.get_length()).is_between(60.0, 90.0)
		assert_bool(piece.loop).is_true()


## So that one can turn into the other at any moment.
func test_the_church_is_as_long_as_the_town() -> void:
	var town: AudioStreamOggVorbis = load(FOLDER + ".ogg")
	var church: AudioStreamOggVorbis = load("res://features/sound/church_theme.ogg")

	assert_float(church.get_length()).is_equal_approx(town.get_length(), 0.001)


## After a change of the notes, `tools/music/render.py` makes the file again (SOURCES.md).
func test_the_file_was_made_from_the_notes_as_they_are() -> void:
	var made_from := FileAccess.get_file_as_string(FOLDER + ".md5").strip_edges()

	assert_str(made_from).is_equal(FileAccess.get_md5(FOLDER + ".json"))
