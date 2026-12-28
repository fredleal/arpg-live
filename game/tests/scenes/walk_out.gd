extends Node3D
## Ten enemies of the prototype around a hero who only walks and attacks (`CarefulRobot`). It opens
## paused while two close attacks and an arrow are announced: tap to go on.

const GROUP := 10
## The most ticks it runs to get to such a moment.
const OPENING_TICKS := 600

## Shows no colors, to see that the warnings still stand out.
@export var gray := false

var _robot := CarefulRobot.new(TrialRobot.HABITS)

@onready var _world: World = $World
@onready var _hero: Hero = $Hero


func _ready() -> void:
	_robot.uses_skills = false
	_world.start(($Room as Room).bounds)
	WalkOut.fill(_world.simulation, GROUP)
	_hero.follow(_world, Outcome.HERO)
	($IsoCamera as IsoCamera).target = _hero
	var effects: CombatEffects = $CombatEffects
	effects.follow(_world)
	effects.track(Outcome.HERO, _hero)
	for actor: SimActor in _world.simulation.actors().slice(1):
		effects.track(actor.id, Enemy.add_to(self, _world, actor.id))
	for tick in OPENING_TICKS:
		_step()
		if _announced():
			break
	_world.paused = true
	if gray:
		_take_the_colors()


func _physics_process(_delta: float) -> void:
	if not _world.paused:
		_send()


func _unhandled_input(event: InputEvent) -> void:
	if AnyPress.is_new(event):
		_world.paused = false


func _step() -> void:
	_send()
	_world.step()


func _send() -> void:
	for command: SimCommand in _robot.commands(_world.simulation):
		_world.send(command)


func _announced() -> bool:
	var close := 0
	var aimed := 0
	for each: SimActor in _world.simulation.near.living:
		if each.preparing != 0:
			close += int(CloseTurns.is_close(each.attack))
			aimed += int(each.attack.locks_aim)
	return close >= 2 and aimed >= 1


func _take_the_colors() -> void:
	var view: WorldEnvironment = find_children("*", "WorldEnvironment", true, false)[0]
	# Other scenes use the same resource.
	view.environment = view.environment.duplicate()
	view.environment.adjustment_enabled = true
	view.environment.adjustment_saturation = 0.0
