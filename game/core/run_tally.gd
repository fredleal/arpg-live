class_name RunTally
extends RefCounted
## Counts what one hero did in a run, from the events of the simulation. It has no nodes, so
## `task simulate` can use it too. It stops counting when the run is won or lost.

## Ticks of the run, until its end.
var ticks := 0
## Damage of all the hits of the hero, and of all the hits on it.
var dealt := 0
var taken := 0
## Items that the hero wore without having left them behind before.
var found := 0
## How many enemies of each kind died.
var defeated: Dictionary[String, int] = {}
## The kind of the actor that killed the hero, or "" while it lives.
var killer := ""

var _hero_id: int
var _last_hitter := ""
var _over := false


func _init(hero_id: int) -> void:
	_hero_id = hero_id


## The name of the file of its numbers, such as "brute". Numbers that were read from data, as in
## an opened situation, have no file: "unknown".
static func kind_of(actor: SimActor) -> String:
	var file := actor.stats.resource_path.get_file().get_basename()
	return file if file else "unknown"


## Call it after each tick.
func add_tick(simulation: Simulation) -> void:
	if _over:
		return
	ticks = simulation.tick_count
	for event: SimEvent in simulation.events:
		_add(simulation, event)
	if simulation.actor(_hero_id).health.is_dead():
		killer = _last_hitter
	_over = Outcome.of(simulation, _hero_id) != Outcome.Result.ONGOING


func _add(simulation: Simulation, event: SimEvent) -> void:
	if event.kind == SimEvent.Kind.HIT:
		if event.actor == _hero_id:
			dealt += event.damage
		if event.target == _hero_id:
			taken += event.damage
			_last_hitter = kind_of(simulation.actor(event.actor))
	elif event.kind == SimEvent.Kind.DEATH and event.actor != _hero_id:
		var kind := kind_of(simulation.actor(event.actor))
		defeated[kind] = defeated.get(kind, 0) + 1
	elif event.kind == SimEvent.Kind.FIND and event.actor == _hero_id:
		found += 1
