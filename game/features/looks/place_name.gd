class_name PlaceName
extends Label
## The name of the place, for a moment after the hero arrives. It counts ticks of the world, so it
## waits while the game does. It takes no input.

## Ticks it is shown, the last of them fading.
const TICKS := 150
const FADING := 30

var _world: World
var _since := 0


func _process(_delta: float) -> void:
	advance()


func announce(key: String, world: World) -> void:
	_world = world
	_since = world.simulation.tick_count
	# The label follows the language.
	text = key
	advance()


## Also for tests, which do not wait.
func advance() -> void:
	if _world == null:
		visible = false
		return
	var left := _since + TICKS - _world.simulation.tick_count
	visible = left > 0
	modulate.a = clampf(float(left) / FADING, 0.0, 1.0)
