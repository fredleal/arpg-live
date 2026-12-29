extends GdUnitTestSuite
## The news about the save on the screen: each once, one after another, then nothing.

const SCENE := "res://features/save_notice/save_notice.tscn"


func after_test() -> void:
	SaveNews.forget()


func test_each_news_is_shown_for_a_while_and_then_goes_away() -> void:
	SaveNews.forget()
	var notice: SaveNotice = auto_free(load(SCENE).instantiate())
	add_child(notice)
	notice.set_process(false)
	var box := notice.find_child("Box") as Control
	var text := notice.find_child("Text") as Label
	SaveNews.add(SaveNews.SET_ASIDE)
	SaveNews.add(SaveNews.NOT_KEPT)

	notice.advance(0.1)
	assert_bool(box.visible).is_true()
	assert_str(text.text).is_equal(SaveNews.SET_ASIDE)
	notice.advance(SaveNotice.SHOWN_FOR)
	assert_str(text.text).is_equal(SaveNews.NOT_KEPT)
	notice.advance(SaveNotice.SHOWN_FOR)

	assert_bool(box.visible).is_false()


func test_a_line_said_over_a_save_warning_waits_for_it_to_end() -> void:
	var notice: SaveNotice = auto_free(load(SCENE).instantiate())
	add_child(notice)
	notice.set_process(false)
	SaveNews.forget()
	SaveNews.add(SaveNews.NOT_KEPT)
	notice.advance(0.1)
	var text: Label = notice.get_node("Box/Panel/Text")

	notice.say("EVENT_BELL")

	assert_str(text.text).is_equal(SaveNews.NOT_KEPT)
	notice.advance(SaveNotice.SHOWN_FOR)
	assert_str(text.text).is_equal("EVENT_BELL")
	notice.advance(SaveNotice.SHOWN_FOR)
	assert_bool((notice.get_node("Box") as Control).visible).is_false()
