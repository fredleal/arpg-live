extends GdUnitTestSuite
## Where the skills of the bar are aimed (`HeroOrders.skill`). Six enemies stand on one side.

const SCENE := preload("res://tests/scenes/gather.tscn")
const CHAIN := 1
## Of the mage.
const BLINK := 3
## In meters.
const NEAR := 1.0

var _world: World
var _orders: HeroOrders


func before_test() -> void:
	var scene: Node = auto_free(SCENE.instantiate())
	scene.set("opening_ticks", 0)
	add_child(scene)
	_world = scene.get_node("World")
	_orders = scene.get_node("HeroOrders")


func test_toward_the_group_it_goes_to_its_middle() -> void:
	_orders.skill(CHAIN, _orders.hero().position.direction_to(_middle()))

	assert_float(_aim().distance_to(_middle())).is_less(NEAR)


## The player chose that side, so the skill does not turn round to a group on the other one.
func test_toward_an_empty_floor_it_goes_where_the_player_points() -> void:
	var from := _orders.hero().position
	var away := _middle().direction_to(from)

	_orders.skill(CHAIN, away)

	assert_vector(from.direction_to(_aim())).is_equal_approx(away, Vector2.ONE * 0.01)


## Away from the enemies, and not at them as a skill that hits.
func test_a_blink_goes_the_way_of_the_player_and_by_itself_without_one() -> void:
	var hero := _orders.hero()
	hero.stats = HeroClasses.named("mage").armed_stats()
	var away := _middle().direction_to(hero.position)

	_orders.skill(BLINK, away)
	assert_vector(hero.position.direction_to(_aim())).is_equal_approx(away, Vector2.ONE * 0.01)

	_world._commands.clear()
	_orders.skill(BLINK)
	assert_bool(_world._commands[0].aimed).is_false()


func _aim() -> Vector2:
	var sent: Array[SimCommand] = _world._commands
	assert_int(sent.size()).is_equal(1)
	return sent[0].point


func _middle() -> Vector2:
	var sum := Vector2.ZERO
	for enemy: SimActor in _orders.targets():
		sum += enemy.position
	return sum / _orders.targets().size()
