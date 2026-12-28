class_name DungeonLight
extends Node3D
## The light of a dungeon: dark, with a light on the hero and one at each place that matters.
## It only draws.

## Lights that can touch one object, as in `rendering/limits/opengl/max_lights_per_object`. A phone
## pays for each light on each pixel it covers: 4 is the hero, the start, the exit and one spare.
## The floor is one object, so this is also the most lights of a whole floor: with more, the
## renderer would leave some of them out without a word.
const MAX_LIGHTS := 4
## Meters above the floor.
const HEIGHT := 2.5
const PLACE: PackedScene = preload("res://features/light/place_light.tscn")

## The body that the first light follows.
var hero: Node3D

@onready var _hero_light: OmniLight3D = $HeroLight
@onready var _world: WorldEnvironment = $Environment


func _process(_delta: float) -> void:
	# Also while the options are open, so that the player sees what they choose.
	_world.environment.ambient_light_energy = Brightness.ambient()
	if hero:
		_hero_light.position = hero.position + Vector3.UP * HEIGHT


## Puts a light on each of these points of the floor, up to the limit.
func show_places(places: Array[Vector2]) -> void:
	for at: Vector2 in places.slice(0, MAX_LIGHTS - 1):
		var light: OmniLight3D = PLACE.instantiate()
		light.position = Vector3(at.x, HEIGHT, at.y)
		add_child(light)


func set_shadows(on: bool) -> void:
	_hero_light.shadow_enabled = on


## The light of the hero first, then those of the places.
func lights() -> Array[OmniLight3D]:
	var found: Array[OmniLight3D] = []
	for child: Node in get_children():
		if child is OmniLight3D:
			found.append(child)
	return found
