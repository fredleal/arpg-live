class_name PhoneCrowd
## The load of the phone test: enemies around the hero that hunt it and do not die, and the walk
## that the hero makes by itself among them.

const WEAK: ActorStats = preload("res://features/enemy/enemy.tres")
const BRUTE: ActorStats = preload("res://features/brute/brute.tres")
const ARCHER: ActorStats = preload("res://features/archer/archer.tres")
const SIZE := 30
## Every this many is a brute, and the one after it an archer.
const THREAT_EVERY := 10
## Meters between two places, and the nearest to the hero.
const APART := 0.9
const NEAREST := 2.0
## More than any run deals while it is measured.
const ENDLESS_HEALTH := 1_000_000
## The corners of the walk, in meters from where it begins.
const WALK: Array[Vector2] = [Vector2(2, 0), Vector2(0, 2), Vector2(-2, 0), Vector2(0, -2)]

var _from: Vector2
var _corner := 0


## Puts the enemies on the floor around the hero, which cannot be hurt from now on.
func _init(simulation: Simulation, hero_id: int) -> void:
	var hero := simulation.actor(hero_id)
	hero.invincible = true
	_from = hero.position
	var places := _places(simulation.floor_map, _from)
	for index in SIZE:
		var id := simulation.add_actor(_kind(index), places[index])
		simulation.actor(id).health = Health.new(ENDLESS_HEALTH)
		simulation.hunt(id, hero_id)


## The order to walk on, once the hero has no walk under way, or null.
func step(simulation: Simulation, hero_id: int) -> SimCommand:
	var hero := simulation.actor(hero_id)
	if hero.order == SimActor.Order.MOVE:
		return null
	_corner = (_corner + 1) % WALK.size()
	return SimCommand.move(hero_id, simulation.floor_map.nearest(_from + WALK[_corner]))


static func _kind(index: int) -> ActorStats:
	if index % THREAT_EVERY == 0:
		return BRUTE
	return ARCHER if index % THREAT_EVERY == 1 else WEAK


## The `SIZE` places on the floor that are nearest to `center`, but not on top of it.
static func _places(map: FloorMap, center: Vector2) -> Array[Vector2]:
	var places: Array[Vector2] = []
	var ring := NEAREST
	while places.size() < SIZE:
		var count := int(TAU * ring / APART)
		for index in count:
			var at := center + Vector2.from_angle(TAU * index / count) * ring
			if map.is_floor(at):
				places.append(at)
		ring += APART
	return places
