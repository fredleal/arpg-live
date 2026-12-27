class_name DungeonBodies
extends Node3D
## Draws every enemy of a run, whichever run the world has: those it starts with, and those that
## arrive later.

var _world: World
var _run: Simulation
var _hero_id: int
## The id of the last actor that has been looked at.
var _seen := 0


## Replaces the bodies with those of the run of `world` as it is now. `AddedBodies` draws the
## actors that developer commands added.
func show_run(world: World, hero_id: int) -> void:
	NodePool.free_all(get_children())
	_world = world
	_run = world.simulation
	_hero_id = hero_id
	_seen = 0
	refresh()


func _process(_delta: float) -> void:
	refresh()


## Adds the bodies of the actors that are new since the last call.
func refresh() -> void:
	# Another run waits for `show_run`.
	if _world == null or _world.simulation != _run:
		return
	while _run.actor(_seen + 1) != null:
		_seen += 1
		if _seen != _hero_id and not _run.actor(_seen).added:
			Glow.on(Enemy.add_to(self, _world, _seen))
