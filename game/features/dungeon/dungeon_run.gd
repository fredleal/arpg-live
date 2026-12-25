class_name DungeonRun
extends RefCounted
## A run in a generated dungeon: reads its seed from the address and sets the simulation up.

const HERO_STATS: ActorStats = preload("res://features/hero/hero.tres")
const DEFAULT_SEED := 1
## A larger seed would lose digits in a recording, which is JSON.
const MAX_SEED := 2147483647


## The `seed` of an address query, or `DEFAULT_SEED` when it is not a whole number in range.
static func seed_in(query: String) -> int:
	var text := BrowserAddress.parameter(query, "seed")
	# The length first: `to_int` prints an error for a number that does not fit.
	if text.length() > 11 or not text.is_valid_int() or absi(text.to_int()) > MAX_SEED:
		return DEFAULT_SEED
	return text.to_int()


## Begins a run of `world` in `dungeon`, whose enemies hunt the hero. Returns the id of the hero.
static func start(world: World, dungeon: Dungeon, enemy: ActorStats, seed_value: int) -> int:
	var map := dungeon.floor_map()
	world.start(Rect2(0, 0, map.rows[0].length(), map.rows.size()), seed_value)
	world.simulation.floor_map = map
	var hero_id := world.simulation.add_actor(HERO_STATS, dungeon.start)
	for group: PackedVector2Array in dungeon.enemies:
		for place: Vector2 in group:
			world.simulation.hunt(world.simulation.add_actor(enemy, place), hero_id)
	return hero_id
