extends GdUnitTestSuite
## `FightCheck` over an earthquake: what it throws and stuns breaks no rule of a fight.

const SPIN := 2
const QUAKE := 4

var _simulation: Simulation
var _check: FightCheck


func test_the_thrown_dead_break_no_rule() -> void:
	_fight(_foe(20))

	assert_dict(_step([SimCommand.skill_at(1, QUAKE)])).is_empty()


## The earthquake does not stop the sword, so both can hit the same enemy at once.
func test_the_sword_may_hit_in_the_tick_of_the_earthquake() -> void:
	_fight(_foe(500))
	_simulation.actor(2).position = Vector2(1.2, 0)
	_check = FightCheck.new(_simulation)

	var both := [SimCommand.attack(1, 2), SimCommand.skill_at(1, QUAKE)] as Array[SimCommand]
	var failure := _step(both)

	var hits := _simulation.events.filter(
		func(each: SimEvent) -> bool: return each.kind == SimEvent.Kind.HIT
	)
	assert_int(hits.size()).is_equal(2)
	assert_dict(failure).is_empty()


## An arrow has no swing, but its hit also takes time off the cooldown of the spin.
func test_the_spin_may_come_back_sooner_by_arrows() -> void:
	_fight(_foe(50000))
	var hero := _simulation.actor(1)
	hero.attack = (load("res://features/classes/weapons/bow.tres") as Weapon).attack
	_check = FightCheck.new(_simulation)
	var failure := {}
	var first_hits := 0

	for tick in 900:
		var commands := [SimCommand.skill_at(1, SPIN), SimCommand.attack(1, 2)]
		failure.merge(_step(Array(commands, TYPE_OBJECT, "RefCounted", SimCommand)))
		for event: SimEvent in _simulation.events:
			first_hits += int(event.kind == SimEvent.Kind.SPIN and event.damage == 1)

	assert_int(first_hits).is_greater(1)
	assert_dict(failure).is_empty()


## The hero walks away, so that the stunned one has to walk after it.
func test_a_stunned_attacker_may_walk_before_its_old_hit_was_due() -> void:
	var boss := _foe(500)
	boss.speed = 3.0
	boss.detection = 20.0
	boss.attack.reach = 2.5
	boss.attack.cooldown_ticks = 60
	boss.attack.prepare_ticks = 90
	boss.volley = boss.attack
	_fight(boss)
	_simulation.hunt(2, 1)
	assert_dict(_step()).is_empty()
	var failure := _step([SimCommand.skill_at(1, QUAKE)])
	failure.merge(_step([SimCommand.move(1, Vector2(-8, 0))]))

	for tick in 80:
		failure.merge(_step())

	assert_dict(failure).is_empty()
	assert_float(_simulation.actor(2).position.x).is_less(1.5)


func _foe(health: int) -> ActorStats:
	var stats := ActorStats.new()
	stats.max_health = health
	stats.side = 2
	stats.attack = AttackStats.new()
	return stats


## The hero with a full earthquake, and the foe 2 m from it.
func _fight(foe: ActorStats) -> void:
	_simulation = Simulation.new(1, Rect2(-10, -10, 20, 20))
	var hero: ActorStats = load("res://features/hero/hero.tres").duplicate()
	hero.side = 1
	_simulation.add_actor(hero, Vector2.ZERO)
	_simulation.add_actor(foe, Vector2(2, 0))
	_simulation.actor(1).filled = 25
	_check = FightCheck.new(_simulation)


func _step(commands: Array[SimCommand] = []) -> Dictionary:
	_simulation.step(commands)
	return _check.after_tick()
