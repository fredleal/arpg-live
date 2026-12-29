class_name TownSquare
## The square of the town as a run of its own: a floor with the hero and nobody else, the door of
## the church and the places of the villagers. Positions are in meters.

## The corner of the church is the lowest row: its two floor tiles are the door.
const ROWS: PackedStringArray = [
	"#####..#####",
	"#..........#",
	"#..........#",
	"#..........#",
	"#..........#",
	"#..........#",
	"#..........#",
	"#..........#",
	"#..........#",
	"#..........#",
	"############",
]
const START := Vector2(6, 6)
const DOOR := Vector2(6, 0.5)
const VILLAGERS: Array[Vector2] = [Vector2(2.5, 4.0), Vector2(9.5, 7.0)]
const FIRE := Vector2(8.5, 4.0)
## Meters from a villager within which the hero can talk.
const TALK_RADIUS := 1.8


## Begins the square in `world`, with a hero of `hero_class` wearing `worn`. It has no skill and no
## attack but the plain one, which has nobody to hit.
static func make(world: World, hero_class: HeroClass, worn: Array[Item]) -> Simulation:
	world.start(Rect2(0, 0, ROWS[0].length(), ROWS.size()))
	var simulation := world.simulation
	simulation.hero_class = hero_class.id()
	simulation.floor_map = FloorMap.new(Vector2i.ZERO, ROWS)
	var id := simulation.add_actor(_peaceful(hero_class), START)
	for item: Item in worn:
		Loot.give(simulation.actor(id), item)
	return simulation


## Whether a hero here has gone through the door.
static func is_at_door(at: Vector2) -> bool:
	return at.y < 0.9


## The villager that can be talked to from `at`, or -1.
static func villager_near(at: Vector2) -> int:
	for index in VILLAGERS.size():
		if at.distance_to(VILLAGERS[index]) <= TALK_RADIUS:
			return index
	return -1


## The stats of the class with no way to fight. It can still roll.
static func _peaceful(hero_class: HeroClass) -> ActorStats:
	var stats := hero_class.armed_stats()
	stats.abilities = stats.abilities.filter(
		func(each: Ability) -> bool: return each is DashAbility
	)
	stats.skills = []
	return stats
