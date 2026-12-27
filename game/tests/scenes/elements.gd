extends Node3D
## The three marks in the top row, the last one about to end, and the six reactions under them,
## standing still: freeze, jump and steam, then stun, explode and burn. Each reaction is on the
## enemy in its middle, and those beside it show whom it gets to. Upright, they are two across.

const HERO: ActorStats = preload("res://features/hero/hero.tres")
const ENEMY: ActorStats = preload("res://features/enemy/enemy.tres")
const REACTIONS: ReactionTable = preload("res://features/elements/reactions.tres")
## Meters across and down the screen from one place to the next.
const COLUMN := 7.0
const ROW := 7.0
## Ticks left on the mark that is about to end.
const LEFT := 30

@onready var _world: World = $World
@onready var _effects: CombatEffects = $CombatEffects


func _ready() -> void:
	_world.start(Rect2(-40, -40, 80, 80))
	_world.paused = true
	var simulation := _world.simulation
	simulation.reactions = REACTIONS
	_add(HERO, Vector2(-30, -30))
	_effects.follow(_world)
	var screen := get_viewport().get_visible_rect().size
	var across := 2 if screen.y > screen.x else 3
	_add_marks(across)
	for index in REACTIONS.reactions.size():
		_add_reaction(index, across)
	_effects.bursts.add(simulation.events)


## A place on the floor, from where it is on the screen: the column and the row, from the middle.
func _place(column: float, row: float) -> Vector2:
	return (Vector2(1, -1) * column * COLUMN + Vector2.ONE * row * ROW) / sqrt(2)


func _add(stats: ActorStats, at: Vector2) -> SimActor:
	return _world.simulation.actor(_world.simulation.add_actor(stats, at))


func _enemy(at: Vector2) -> SimActor:
	var actor := _add(ENEMY, at)
	Enemy.add_to(self, _world, actor.id)
	return actor


func _add_marks(across: int) -> void:
	var top := -1.5 if across == 2 else -1.0
	for index in 3:
		var actor := _enemy(_place((index - 1) * 0.6, top))
		var element := (index + 1) as ElementState.Element
		ElementRules.mark(_world.simulation, actor, element)
		if element == ElementState.Element.FIRE:
			actor.elements.mark_until = LEFT


func _add_reaction(index: int, across: int) -> void:
	@warning_ignore("integer_division")
	var row := index / across
	var column := index % across - (across - 1) / 2.0
	var at := _place(column, row - (0.5 if across == 2 else 0.0))
	var target := _enemy(at)
	_enemy(at + _place(0.3, 0.0))
	var simulation := _world.simulation
	ElementRules.set_off(simulation, simulation.actor(1), target, REACTIONS.reactions[index])
