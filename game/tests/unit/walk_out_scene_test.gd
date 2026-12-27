extends GdUnitTestSuite

## The walk out scene: it opens while the enemies announce their attacks.

const SCENE := "res://tests/scenes/walk_out.tscn"


func test_it_opens_paused_with_close_warnings_and_an_aim_lane() -> void:
	var scene: Node3D = auto_free(load(SCENE).instantiate())
	add_child(scene)
	await get_tree().process_frame

	assert_bool((scene.get_node("World") as World).paused).is_true()
	var shown := func(part: String) -> int:
		return (
			scene
			. find_children("*", "Node3D", false, false)
			. filter(
				func(body: Node) -> bool: return body.has_node(part) and body.get_node(part).visible
			)
			. size()
		)
	assert_int(shown.call("PrepareWarning")).is_equal(2)
	assert_int(shown.call("VolleyWarning")).is_greater(0)
