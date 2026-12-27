class_name Trial
extends RefCounted
## Sets up one run of the companion prototype (`?scene=companion`): the floor of `TrialFloor`, the
## hero, a companion, and the weapon and element of the hero. The scene and the robot share it.

const HERO: ActorStats = preload("res://features/hero/hero.tres")
const SWORD: Weapon = preload("res://features/weapons/sword.tres")
const DECK: PowerUpDeck = preload("res://features/power_ups/power_ups.tres")
const REACTIONS: ReactionTable = preload("res://features/elements/reactions.tres")
const HERO_HEALTH := 400
## Percent of its health that the hero gets back for each cleared room.
const HEAL_PERCENT := 40


## `simulation` is new, and its seed makes the floor. The hero is its first actor.
static func set_up(
	simulation: Simulation,
	companion: CompanionStats,
	element: ElementState.Element,
	weapon: Weapon = SWORD
) -> void:
	var dungeon := TrialFloor.make(simulation.seed_value)
	simulation.floor_map = dungeon.floor_map()
	simulation.reactions = REACTIONS
	simulation.power_ups.deck = DECK.duplicate()
	simulation.power_ups.deck.offer_ticks = PackedInt32Array()
	simulation.power_ups.deck.after_waves = false
	if companion.attack.healing > 0:
		var cards := simulation.power_ups.deck.cards.filter(_serves_a_healer)
		simulation.power_ups.deck.cards = cards
	simulation.rewards.heal_percent = HEAL_PERCENT
	simulation.close_attackers = TrialFloor.RULES.close_attackers
	simulation.exit_point = dungeon.exit
	simulation.exit_radius = DungeonRun.EXIT_RADIUS
	var hero := simulation.add_actor(_hero(element, weapon), dungeon.start)
	CompanionRules.join(simulation, companion, dungeon.start + Vector2(-1.2, 0.6))
	TrialFloor.fill(simulation, dungeon, hero)


## A healer leaves no mark and attacks nobody, so the cards about that, and about the reactions of
## marks, would do nothing.
static func _serves_a_healer(card: PowerUp) -> bool:
	var effects := [PowerUp.Effect.KINDLE, PowerUp.Effect.SPREAD]
	effects += [PowerUp.Effect.TRAIL, PowerUp.Effect.TWIN]
	return card.effect not in effects


static func bounds() -> Rect2:
	return Rect2(Vector2.ZERO, Vector2.ONE * TrialFloor.RULES.size)


## The element is that of the blow and the quick ability, which are what finish a mark.
static func _hero(element: ElementState.Element, weapon: Weapon) -> ActorStats:
	var stats: ActorStats = HERO.duplicate()
	stats.max_health = HERO_HEALTH
	weapon.arm(stats)
	stats.blow = stats.blow.duplicate()
	stats.blow.element = element
	stats.quick = stats.quick.duplicate()
	stats.quick.element = element
	return stats
