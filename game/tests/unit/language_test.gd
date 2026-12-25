extends GdUnitTestSuite
## The texts a player sees: each one has English and Portuguese, and the address can choose.

const TEXTS := "res://features/language/texts.csv"
## The loading page of the web build, which runs before Godot and reads the same file.
const PAGE := "res://features/phone_app/shell.html"
const LANGUAGES: Array[String] = ["en", "pt_BR"]
## Only developers and testers see what these folders write.
const NOT_FOR_PLAYERS: Array[String] = ["bench", "developer", "scene_browser", "simulate"]

var _locale: String


func before_test() -> void:
	_locale = TranslationServer.get_locale()


func after_test() -> void:
	TranslationServer.set_locale(_locale)


func test_every_text_has_every_language() -> void:
	var rows := _rows()
	assert_dict(rows).is_not_empty()
	for key: String in rows:
		for language in LANGUAGES:
			var text: String = rows[key].get(language, "")
			(
				assert_str(text)
				. override_failure_message("%s has no %s text" % [key, language])
				. is_not_empty()
			)


func test_every_text_of_the_game_is_in_the_file() -> void:
	var used := _keys_used("res://features")
	assert_array(used).contains(["EXIT", "HERO_HEALTH", "TRY_AGAIN"])
	var rows := _rows()
	for key in used:
		assert_bool(rows.has(key)).override_failure_message("no text for " + key).is_true()


func test_the_game_translates_every_text() -> void:
	var rows := _rows()
	for language in LANGUAGES:
		TranslationServer.set_locale(language)
		for key: String in rows:
			assert_str(tr(key)).is_equal(rows[key][language].c_unescape())


func test_the_default_font_has_every_letter() -> void:
	for row: Dictionary in _rows().values():
		for text: String in row.values():
			for letter in text.c_unescape().replace("\n", ""):
				var drawn := ThemeDB.fallback_font.has_char(letter.unicode_at(0))
				assert_bool(drawn).override_failure_message("no letter " + letter).is_true()


func test_the_address_chooses_the_language() -> void:
	Language.choose("?scene=brute&lang=pt")
	assert_str(tr("YOU_WON")).is_equal("Você venceu!")
	Language.choose("?lang=en")
	assert_str(tr("YOU_WON")).is_equal("You won!")


func test_an_address_without_a_known_language_changes_nothing() -> void:
	TranslationServer.set_locale("pt_BR")
	Language.choose("?lang=fr")
	Language.choose("?scene=brute")
	assert_str(TranslationServer.get_locale()).is_equal("pt_BR")


func test_another_language_reads_english() -> void:
	TranslationServer.set_locale("de_DE")
	assert_str(tr("YOU_WON")).is_equal("You won!")


func test_portuguese_of_portugal_reads_portuguese() -> void:
	TranslationServer.set_locale("pt_PT")
	assert_str(tr("YOU_WON")).is_equal("Você venceu!")


func test_the_prototype_is_in_portuguese() -> void:
	TranslationServer.set_locale("pt_BR")
	var runner := scene_runner("res://features/prototype/prototype.tscn")
	await runner.simulate_frames(2)
	var scene := runner.scene()
	assert_str(scene.get_node("Hud/HeroHealth").text).is_equal("Herói 100 / 100")
	assert_str(scene.get_node("Hud/EnemyHealth").text).is_equal("Inimigo 30 / 30")


func test_the_sound_button_is_in_portuguese() -> void:
	TranslationServer.set_locale("pt_BR")
	var sounds: FightSounds = auto_free(
		load("res://features/sound/fight_sounds.tscn").instantiate()
	)
	sounds.choice_path = create_temp_dir("language").path_join("sound.cfg")
	add_child(sounds)
	var button: Button = sounds.get_node("Buttons/Sound")
	assert_str(button.text).is_equal("Som ligado")
	button.pressed.emit()
	assert_str(button.text).is_equal("Som desligado")


func test_the_loading_page_has_no_text_of_its_own() -> void:
	var page := FileAccess.get_file_as_string(PAGE)
	# First what is not text: comments, code and the title, which is the name of the game.
	for pattern: String in [
		"(?s)<!--.*?-->|<(style|script|title)\\b.*?</\\1>", "<[^>]*>|\\$GODOT_\\w+"
	]:
		page = RegEx.create_from_string(pattern).sub(page, "", true)
	assert_str(page.strip_edges()).is_empty()


## Two pull requests that add the same key merge without a conflict and leave both lines.
func test_every_key_is_in_the_file_once() -> void:
	var keys := PackedStringArray()
	for line in FileAccess.get_file_as_string(TEXTS).split("\n", false):
		keys.append(line.get_slice(",", 0))

	for key in keys:
		assert_int(keys.count(key)).override_failure_message(key).is_equal(1)


## The page cuts each line of the file at its commas.
func test_the_texts_of_the_loading_page_have_no_comma() -> void:
	var rows := _rows()
	for key in _keys_in(PAGE):
		for language in LANGUAGES:
			assert_str(rows.get(key, {}).get(language, ",")).not_contains(",")


## `{key: {language: text}}`
func _rows() -> Dictionary:
	var file := FileAccess.open(TEXTS, FileAccess.READ)
	if file == null:
		return {}
	var header := file.get_csv_line()
	var rows := {}
	while not file.eof_reached():
		var cells := file.get_csv_line()
		if cells[0].is_empty():
			continue
		var row := {}
		for column in range(1, mini(cells.size(), header.size())):
			row[header[column]] = cells[column]
		rows[cells[0]] = row
	return rows


## The texts with letters that scenes set, and the keys that scripts and the loading page translate.
func _keys_used(folder: String) -> Array[String]:
	var keys: Array[String] = []
	for path in _files(folder):
		keys.append_array(_keys_in(path))
	return keys


func _keys_in(path: String) -> Array[String]:
	var patterns := {
		"tscn": '(?m)^text = "([^"]*[A-Za-z][^"]*)"',
		"gd": '\\btr\\("([^"]+)"\\)',
		"html": "(?:data-text=\"|\\bsay\\(')([A-Z_]+)",
	}
	var pattern := RegEx.create_from_string(patterns[path.get_extension()])
	var keys: Array[String] = []
	for found in pattern.search_all(FileAccess.get_file_as_string(path)):
		keys.append(found.get_string(1))
	return keys


func _files(folder: String) -> Array[String]:
	var files: Array[String] = []
	for file in DirAccess.get_files_at(folder):
		if file.get_extension() in ["tscn", "gd", "html"]:
			files.append(folder.path_join(file))
	for inner in DirAccess.get_directories_at(folder):
		if inner not in NOT_FOR_PLAYERS:
			files.append_array(_files(folder.path_join(inner)))
	return files
