extends GdUnitTestSuite

const VIEW: PackedScene = preload("res://features/light/torch_view.tscn")
const RULES: TorchRules = preload("res://features/light/torches.tres")


func test_the_data_keeps_the_lights_within_what_the_renderer_draws() -> void:
	assert_int(RULES.lights_on).is_between(1, DungeonLight.MAX_LIGHTS)


## The light of the hero is one of the limit.
func test_the_number_of_lights_does_not_grow_with_the_torches() -> void:
	var view := _view()
	var torches: Array[Vector3] = []
	for index in 60:
		torches.append(Vector3(index, 1, 0))

	view.show_torches(torches)
	view.light_from(Vector2(30, 0))

	var on := view.lights().filter(func(light: OmniLight3D) -> bool: return light.visible)
	assert_int(view.lights().size()).is_equal(RULES.lights_on - 1)
	assert_int(on.size()).is_less_equal(RULES.lights_on - 1)
	assert_int(view.flame_count()).is_equal(60)


func test_without_torches_no_light_is_on() -> void:
	var view := _view()

	view.show_torches([] as Array[Vector3])
	view.light_from(Vector2.ZERO)

	(
		assert_bool(view.lights().any(func(light: OmniLight3D) -> bool: return light.visible))
		. is_false()
	)


func _view() -> TorchView:
	var view: TorchView = auto_free(VIEW.instantiate())
	add_child(view)
	return view
