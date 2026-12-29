extends GdUnitTestSuite
## Everything the hero does is cold and light, so that orange and yellow only warn of an enemy.
## A hit is a thin stroke at the edge of its reach.
## is a thin stroke at the edge of its reach.

## One tenth and a half of a second.
const BRIEF_TICKS := 9
## The single colors of the views of what the hero does.
const OF_THE_HERO: Array[Color] = [
	HeavyView.HOLDING,
	HeavyView.FILLING,
	HeavyView.READY,
	SkillLooks.CHAIN_COLOR,
	SkillLooks.BLADE_COLOR,
	WarriorView.STEEL,
	WarriorView.FLASH,
	WarriorView.EARTH,
	ArcherMarks.SNARE,
	ArcherMarks.DUST,
	ArcherMarks.TWANG,
	MageView.WAVE_COLOR,
	MageView.BLINK_COLOR,
	MageView.IMPACT_COLOR,
	MagicView.BOLT_COLOR,
	ElementSigns.ICE,
	ElementSigns.STARS,
	ElementSigns.BLINDED,
	ElementSigns.FIRE,
	MarkView.FILL,
	DamageNumbers.ON_ENEMY,
]


func test_every_class_has_its_own_cold_and_light_shade() -> void:
	var shades: Array[Color] = []
	for id: String in ["warrior", "archer", "mage"]:
		var shade := HeroColors.of(id)
		assert_bool(_is_cold(shade)).override_failure_message(id).is_true()
		assert_array(shades).not_contains([shade])
		shades.append(shade)
	assert_that(HeroColors.of("")).is_equal(HeroColors.of("warrior"))


func test_what_the_hero_does_is_never_warm() -> void:
	var colors: Array[Color] = []
	colors.append_array(OF_THE_HERO)
	colors.append_array(MageView.ZONE_COLORS)
	colors.append_array(ElementSigns.MARK_COLORS)
	colors.append_array(ReactionBursts.COLORS)
	for color: Color in colors:
		assert_bool(_is_cold(color)).override_failure_message(str(color)).is_true()


func test_a_swing_is_a_thin_stroke_at_the_edge_of_its_reach() -> void:
	var mesh := ArcView.stroke(2.0, 120)

	var corners: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for corner: Vector3 in corners:
		assert_float(corner.length()).is_between(2.0 - ArcView.STROKE - 0.001, 2.001)
	assert_int(ArcView.SHOWN_TICKS).is_less_equal(BRIEF_TICKS)


func test_a_line_is_drawn_by_its_outline() -> void:
	var mesh := ArcView.frame(1.0, 4.0)

	var box := mesh.get_aabb()
	assert_vector(box.size).is_equal_approx(Vector3(1.0, 0.0, 4.0), Vector3.ONE * 0.001)
	var corners: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for corner: Vector3 in corners:
		var inside := absf(corner.x) < 0.5 - ArcView.STROKE - 0.001
		assert_bool(inside and absf(corner.z) < 2.0 - ArcView.STROKE - 0.001).is_false()


## Light, and no warmer than it is blue.
func _is_cold(color: Color) -> bool:
	return color.b >= color.r and color.b >= color.g - 0.05 and color.v >= 0.8
