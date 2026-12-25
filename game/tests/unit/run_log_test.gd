extends GdUnitTestSuite


func test_keeps_the_last_50_events_with_their_tick() -> void:
	var history := RunLog.new()
	for tick in range(1, 61):
		history.add_tick(tick, [SimEvent.new(SimEvent.Kind.DEATH, 2)], [])

	assert_int(history.events().size()).is_equal(RunLog.MAX_EVENTS)
	assert_str(history.events()[0]).is_equal("tick 11: actor 2 died")
	assert_str(history.events()[-1]).is_equal("tick 60: actor 2 died")


func test_tells_hits_and_ignored_commands() -> void:
	var history := RunLog.new()
	var hit := SimEvent.new(SimEvent.Kind.HIT, 1, 2, 10)
	var order := {"command": SimCommand.attack(1, 2), "reason": "dead target"}
	var god := {"command": SimCommand.heal(1), "reason": "developer commands off"}

	history.add_tick(7, [hit], [order, god])

	(
		assert_array(history.events())
		. contains_exactly(
			[
				"tick 7: actor 1 hit actor 2 for 10",
				"tick 7: ignored attack of actor 1: dead target",
				"tick 7: ignored heal of actor 1: developer commands off",
			]
		)
	)


func test_tells_a_heal() -> void:
	var history := RunLog.new()

	history.add_tick(3, [SimEvent.new(SimEvent.Kind.HEAL, 3, 2, 8)], [])

	assert_array(history.events()).contains_exactly(["tick 3: actor 3 healed actor 2 by 8"])


func test_keeps_the_last_20_errors() -> void:
	var history := RunLog.new()
	for number in 25:
		history.tick = number
		history.add_error("error", "broke %d" % number)

	assert_int(history.errors().size()).is_equal(RunLog.MAX_ERRORS)
	assert_str(history.errors()[0]).is_equal("tick 5: error: broke 5")
	assert_int(history.error_count()).is_equal(25)


func test_equal_errors_in_a_row_become_one_line() -> void:
	var history := RunLog.new()
	for number in 3:
		history.tick = number + 1
		history.add_error("error", "broke")
	history.add_error("warning", "careful")
	history.add_error("error", "broke")

	assert_array(history.errors()).contains_exactly(
		["tick 3: error: broke (x3)", "tick 3: warning: careful", "tick 3: error: broke"]
	)
	# Warnings are listed, but are not errors.
	assert_int(history.error_count()).is_equal(4)


func test_clear_empties_everything() -> void:
	var history := RunLog.new()
	history.add_tick(1, [SimEvent.new(SimEvent.Kind.DEATH, 2)], [])
	history.add_error("error", "broke")

	history.clear()

	assert_array(history.events()).is_empty()
	assert_array(history.errors()).is_empty()
	assert_int(history.error_count()).is_equal(0)


func test_nothing_about_the_person_stays_in_a_line() -> void:
	var secrets := {
		"Cannot open '/home/john smith/save.json'.": "Cannot open '<path>",
		"No file C:\\Users\\John\\a.txt here": "No file <path>",
		"No share \\\\john-pc\\games": "No share <path>",
		"at file:///Users/john/a": "at <address>",
		"GET https://example.com/u/john?token=abc failed": "GET <address> failed",
		"mail john.smith@example.com now": "mail <address> now",
		"host 192.168.0.12:80 is down": "host <address> is down",
		"host fe80:0:0:0:1:2:3:4 is down": "host <address> is down",
		"~/games/a is gone": "<path>",
		"two\n/home/john": "two <path>",
	}
	for raw: String in secrets:
		assert_str(PrivateText.hide(raw)).is_equal(secrets[raw])


func test_a_path_after_a_colon_and_a_short_ipv6_address_are_hidden() -> void:
	var secrets := {
		"file:/home/john/a": "file:<path>",
		"at:/home/john": "at:<path>",
		"host fe80::1 is down": "host <address> is down",
		"listen on ::1.": "listen on <address>.",
		"route 2001:db8:: is gone": "route <address> is gone",
		"GET [fe80::a:1]:80": "GET [<address>]:80",
	}
	for raw: String in secrets:
		assert_str(PrivateText.hide(raw)).is_equal(secrets[raw])


func test_ordinary_messages_stay_as_they_are() -> void:
	var texts := [
		"Index 1/2 is out of bounds (size() = 0).",
		"Cannot load res://features/hero/hero.tres and user://a.json",
		'Condition "!is_inside_tree()" is true. Returning: Transform3D()',
		"a / b, Node::get at 12:30",
		"Face::add failed at 12:30:45 in res://a.gd and user://b",
	]
	for text: String in texts:
		assert_str(PrivateText.hide(text)).is_equal(text)


func test_a_world_logs_its_ticks_and_each_run_starts_again() -> void:
	var world: World = auto_free(World.new())
	world.start(Rect2(-8, -8, 16, 16))
	world.send(SimCommand.move(9, Vector2.ZERO))

	world.step()

	assert_array(world.history.events()).contains_exactly(
		["tick 1: ignored move of actor 9: unknown actor"]
	)
	world.start(Rect2(-8, -8, 16, 16))
	assert_array(world.history.events()).is_empty()


func test_the_engine_hands_its_errors_and_warnings_to_the_log() -> void:
	var history := RunLog.new()
	var capture := ErrorCapture.new(history)
	OS.add_logger(capture)

	push_warning("on purpose")
	OS.remove_logger(capture)
	push_warning("too late")

	assert_array(history.errors()).contains_exactly(["tick 0: warning: on purpose"])


func test_an_error_names_its_script_but_no_other_file() -> void:
	var history := RunLog.new()
	var capture := ErrorCapture.new(history)

	capture._log_error("f", "res://a.gd", 3, "code", "", false, Logger.ERROR_TYPE_SCRIPT, [])
	capture._log_error("g", "/home/john/x.cpp", 9, "code", "why", false, 0, [])

	assert_array(history.errors()).contains_exactly(
		["tick 0: script error: code (res://a.gd:3)", "tick 0: error: why"]
	)


func test_an_error_of_a_script_keeps_its_file_and_line() -> void:
	var history := RunLog.new()
	var capture := ErrorCapture.new(history)
	var messages := ["no /home/john/a", "Node not found: /root/World", "x".repeat(300)]

	for message: String in messages:
		capture._log_error("f", "res://a.gd", 3, message, "", false, Logger.ERROR_TYPE_SCRIPT, [])

	assert_array(history.errors()).has_size(3)
	for line: String in history.errors():
		assert_str(line).ends_with(" (res://a.gd:3)")
	assert_str(history.errors()[2]).contains("x".repeat(100)).not_contains("x".repeat(201))
