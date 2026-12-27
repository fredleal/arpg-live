class_name Trial
extends RefCounted
## Sets up one run of the companion prototype (`?scene=companion`): one closed room, the waves of
## `trial_waves.tres`, a companion, and the weapon and element of the hero. The scene and the robot
## share it.

const HERO: ActorStats = preload("res://features/hero/hero.tres")
const SWORD: Weapon = preload("res://features/weapons/sword.tres")
const WAVES: WavePlan = preload("res://features/trial/trial_waves.tres")
const DECK: PowerUpDeck = preload("res://features/power_ups/power_ups.tres")
const REACTIONS: ReactionTable = preload("res://features/elements/reactions.tres")
## Tiles of the room, without its walls.
const SIZE := Vector2i(16, 12)
## Nothing heals the hero between waves, so it starts with much more than in the game.
const HERO_HEALTH := 600
## Percent of the game: enemies are tougher and hit softer, so that a run lasts about five minutes.
const ENEMY_HEALTH := 220
const ENEMY_DAMAGE := 17


## `simulation` is new. The hero is its first actor.
static func set_up(
	simulation: Simulation,
	companion: CompanionStats,
	element: ElementState.Element,
	weapon: Weapon = SWORD
) -> void:
	simulation.floor_map = _room()
	simulation.reactions = REACTIONS
	simulation.power_ups.deck = DECK.duplicate()
	simulation.power_ups.deck.offer_ticks = PackedInt32Array()
	simulation.power_ups.deck.after_waves = true
	var at := Vector2(SIZE) / 2 + Vector2.ONE
	simulation.add_actor(_hero(element, weapon), at)
	CompanionRules.join(simulation, companion, at + Vector2(-1.2, 0.6))
	simulation.waves.wins = true
	simulation.waves.add(Rect2i(Vector2i.ONE, SIZE), _plan())
	# No exit: only a place to wait at for a robot that sees no enemy.
	simulation.exit_point = at


static func bounds() -> Rect2:
	return Rect2(Vector2.ZERO, Vector2(SIZE + Vector2i.ONE * 2))


static func _room() -> FloorMap:
	var wall := FloorMap.WALL.repeat(SIZE.x + 2)
	var row := FloorMap.WALL + FloorMap.FLOOR.repeat(SIZE.x) + FloorMap.WALL
	var rows := PackedStringArray([wall])
	for y in SIZE.y:
		rows.append(row)
	rows.append(wall)
	return FloorMap.new(Vector2i.ZERO, rows)


## The element is that of the blow, which is what finishes a mark.
static func _hero(element: ElementState.Element, weapon: Weapon) -> ActorStats:
	var stats: ActorStats = HERO.duplicate()
	stats.max_health = HERO_HEALTH
	weapon.arm(stats)
	stats.blow = stats.blow.duplicate()
	stats.blow.element = element
	return stats


## The waves of the file with the enemies of this prototype, which drop no items.
static func _plan() -> WavePlan:
	var plan: WavePlan = WAVES.duplicate()
	plan.waves = []
	for wave: Wave in WAVES.waves:
		var made := Wave.new()
		for stats: ActorStats in wave.enemies:
			made.enemies.append(_enemy(stats))
		plan.waves.append(made)
	return plan


static func _enemy(of: ActorStats) -> ActorStats:
	# A copy, so that taking the drops away never changes the file of the kind.
	var stats: ActorStats = FloorRules.scaled(of, ENEMY_HEALTH, ENEMY_DAMAGE).duplicate()
	stats.drops = null
	return stats
