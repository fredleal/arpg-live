extends GdUnitTestSuite
## `FightCheck` over a tick in which someone moves and something else happens to it.

## A wall between the left and the right side, below the first two rows.
const ROWS: Array[String] = [
	".............", ".............", "......#......", "......#......", "......#......"
]
const AT_LEFT := Vector2(4.5, 1)
const BEHIND_THE_WALL := Vector2(4.5, 3.5)
const AT_RIGHT := Vector2(8.5, 1)

var _simulation: Simulation
var _check: FightCheck


## The hero and an enemy see each other along the first rows.
func before_test() -> void:
	_simulation = Simulation.new(0, Rect2(0, 0, 13, 5))
	_simulation.floor_map = FloorMap.new(Vector2i.ZERO, PackedStringArray(ROWS))
	var hero: ActorStats = load("res://features/hero/hero.tres").duplicate()
	(load("res://features/weapons/sword.tres") as Weapon).arm(hero)
	_simulation.add_actor(hero, AT_LEFT)
	_simulation.add_actor(Fight.ENEMY_STATS, AT_RIGHT)
	_check = FightCheck.new(_simulation)


## The order to strike comes before the step, which may end behind a wall.
func test_a_charged_hit_counts_from_before_the_step() -> void:
	_simulation.step()
	_simulation.actor(1).position = BEHIND_THE_WALL
	_simulation.events = _charged_hit()

	assert_bool(_simulation.sees(BEHIND_THE_WALL, AT_RIGHT)).is_false()
	assert_dict(_check.after_tick()).is_empty()


func test_a_charged_hit_through_a_wall_is_caught() -> void:
	_simulation.actor(1).position = BEHIND_THE_WALL
	_check = FightCheck.new(_simulation)
	_simulation.step()
	_simulation.events = _charged_hit()

	assert_str(_check.after_tick()["rule"]).is_equal("no blow through a wall")


## As when a snare pulls it to where an arrow then kills it.
func test_one_may_be_moved_and_then_die() -> void:
	_simulation.step()
	_simulation.actor(2).position = AT_RIGHT + Vector2.RIGHT
	_kill(2)

	assert_dict(_check.after_tick()).is_empty()


func test_one_that_dies_and_is_then_moved_is_caught() -> void:
	_simulation.step()
	_kill(2)
	_simulation.actor(2).position = AT_RIGHT + Vector2.RIGHT

	assert_dict(_check.after_tick()).is_equal({"actor": 2, "rule": "the dead do not move"})


## A vortex moves whoever is in it, also one that stands to prepare its attack.
func test_a_vortex_may_pull_a_preparing_attacker() -> void:
	_prepare_in_a_vortex()

	_simulation.step()

	assert_float(_simulation.actor(2).position.x).is_less(AT_RIGHT.x)
	assert_dict(_check.after_tick()).is_empty()


func test_a_preparing_attacker_that_moves_more_than_the_vortex_pulls_is_caught() -> void:
	_prepare_in_a_vortex()

	_simulation.step()
	_simulation.actor(2).position += Vector2.RIGHT

	var expected := {"actor": 2, "rule": "a preparing attacker does not move"}
	assert_dict(_check.after_tick()).is_equal(expected)


## The enemy begins to prepare in the tick in which the hero leaves a vortex beside it.
func _prepare_in_a_vortex() -> void:
	_simulation.actor(2).stats = Fight.ENEMY_STATS.duplicate(true)
	_simulation.actor(2).stats.attack.prepare_ticks = 30
	_check = FightCheck.new(_simulation)
	_simulation.step()
	_simulation.actor(2).position = AT_RIGHT
	_simulation.actor(2).prey = 0
	var zone := ZoneRules.add(_simulation, Zone.Kind.VORTEX, 1, AT_RIGHT + Vector2.LEFT, 10)
	zone.pulls[2] = 0.1
	_simulation.events = [SimEvent.new(SimEvent.Kind.PREPARE, 2, 1)]
	assert_dict(_check.after_tick()).is_empty()


func _charged_hit() -> Array[SimEvent]:
	var hit := SimEvent.new(SimEvent.Kind.HIT, 1, 2)
	hit.used = _simulation.actor(1).stats.heavy
	return [SimEvent.new(SimEvent.Kind.HEAVY, 1), hit]


func _kill(id: int) -> void:
	_simulation.actor(id).health.apply_damage(1000)
	_simulation.die(_simulation.actor(id))
