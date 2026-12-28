class_name CarefulArcher
extends CirclingRobot
## Plays the archer as a person who dodges: around the enemies, with the skills and the charged
## arrow of `ArcherRobot` on groups.


func _charge_way(simulation: Simulation, hero: SimActor) -> Vector2:
	return ArcherRobot.line(simulation, hero)[0]


func _strike(simulation: Simulation, hero: SimActor) -> SimCommand:
	return null if hero.held_since != 0 else ArcherRobot.strike(simulation, hero)
