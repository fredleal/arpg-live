class_name DungeonBodies
extends Node3D
## Draws every enemy that a run starts with, whichever run the world has.


## Replaces the bodies with those of the run of `world` as it is now. `AddedBodies` draws the
## actors that developer commands added.
func show_run(world: World, hero_id: int) -> void:
	for body: Node in get_children():
		remove_child(body)
		body.queue_free()
	for each: SimActor in world.simulation.actors():
		if each.id != hero_id and not each.added:
			Enemy.add_to(self, world, each.id)
