class_name WalkingRobot
extends CarefulRobot
## The careful robot without its other tricks: it goes back to no corridor and takes no item, so
## that only walking out of warnings and arrows and its automatic attack keep it alive. It never
## dashes, drinks no potion and uses no skill.


func _init(habits: RobotHabits) -> void:
	super(habits)
	uses_skills = false


## Its walk and its attack alone: a potion has a button.
func commands(simulation: Simulation) -> Array[SimCommand]:
	return _orders(simulation)


func _go_on(simulation: Simulation, hero: SimActor, danger: RobotDanger) -> Array[SimCommand]:
	if not _eyes.enemies.is_empty():
		return _fight(hero, danger)
	return _walk_clear(hero, danger, _goal(simulation))
