class_name HeroHeavy
extends Node
## Turns the attack that is held into the charged attack of the hero: the devices say when the
## press begins and ends. The rules decide whether it was long enough (`HeavyRules`), and the
## attack order that follows letting go makes the normal attack.

@export var orders: HeroOrders
@export var effects: CombatEffects
## Where it looks is where a press without an enemy aims.
@export var hero: Hero
## For the direction held on the keys or the stick.
@export var action: ActionMove

## Gives the enemy that the press is for, or null. Valid only while the press lasts.
var _choose := Callable()
## The input that raised it, which alone lets it go.
var _input: StringName
var _run: Simulation
## Whether a weapon may still be held for a press that is gone.
var _left_over := false


func _process(_delta: float) -> void:
	if orders.world == null:
		return
	_drop_left_over()
	effects.heavy.toward = _way(_choose.call()) if _choose.is_valid() else Vector2.ZERO


func _notification(what: int) -> void:
	# The release of a key or a finger can get lost with the focus.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		release()


## Lets go of a weapon that is held without a press, such as in a run that was left in the middle
## of one and now goes on.
func drop_left_over() -> void:
	_left_over = true


## Raises the weapon. False when the hero has no charged attack: then the press acts at once.
func press(input: StringName, choose: Callable) -> bool:
	if orders.world == null or orders.is_over() or orders.hero().stats.heavy == null:
		return false
	# Another input holds it: this press does nothing.
	if _choose.is_valid():
		return true
	_input = input
	_choose = choose
	_run = orders.world.simulation
	orders.raise()
	return true


## The press of `input` is over, or without one any press: lets go, and attacks the enemy it was
## for.
func release(input: StringName = &"") -> void:
	if not _choose.is_valid() or (input != &"" and input != _input):
		return
	var target: SimActor = _choose.call()
	_choose = Callable()
	if orders.is_over():
		return
	_left_over = PowerUpRules.is_waiting(orders.world.simulation)
	orders.let_go(_way(target))
	if target != null and not target.health.is_dead():
		orders.attack(target.id)


func _way(target: SimActor) -> Vector2:
	var pushed := action.heading()
	if not pushed.is_zero_approx():
		return pushed
	if target == null:
		return hero.looks()
	return orders.hero().position.direction_to(target.position)


## A weapon whose press is gone, in a run that was left or let go while a power-up was chosen, is
## let go. A robot or a scene that holds one is left alone.
func _drop_left_over() -> void:
	var simulation := orders.world.simulation
	# A press does not go on into another run or floor.
	if _run != simulation:
		_choose = Callable()
	_run = simulation
	if not _left_over or PowerUpRules.is_waiting(simulation):
		return
	_left_over = false
	if not orders.is_over() and orders.hero().held_since != 0:
		orders.let_go(Vector2.ZERO)
