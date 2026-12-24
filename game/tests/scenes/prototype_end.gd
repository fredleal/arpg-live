extends "res://features/prototype/prototype.gd"
## The prototype after a whole fight that the hero won, to show the end message.

## One minute, far more than the fight takes.
const LIMIT := 60 * Simulation.TICKS_PER_SECOND


func _ready() -> void:
	super()
	_orders.attack(_fight.enemy_id)
	for tick in LIMIT:
		if _fight.result() != Outcome.Result.ONGOING:
			break
		_world.step()
	_show_state()
