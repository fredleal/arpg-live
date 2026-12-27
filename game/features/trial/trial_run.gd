class_name TrialRun
extends Node3D
## Draws one run of the companion prototype and sends the commands of the player, until it ends.

signal ended(result: Outcome.Result, ticks: int, reactions: int)

var _reactions := 0
## The run that is drawn. Opening a situation replaces the one of the world.
var _shown: Simulation

@onready var _world: World = $World
@onready var _orders: HeroOrders = $HeroOrders
@onready var _hud: FightHud = $Hud
@onready var _hero: Hero = $Hero
@onready var _exit: ExitMarker = $ExitMarker


static func reactions_in(events: Array[SimEvent]) -> int:
	var count := func(sum: int, event: SimEvent) -> int:
		return sum + int(event.kind == SimEvent.Kind.REACTION)
	return events.reduce(count, 0)


## Call it once, right after it is in the tree.
func begin(
	companion: CompanionStats, element: ElementState.Element, weapon: Weapon, seed_value: int
) -> void:
	# A situation of another run has another floor, and so other enemies.
	_world.opens_any_run = true
	_world.start(Trial.bounds(), seed_value)
	Trial.set_up(_world.simulation, companion, element, weapon)
	_orders.world = _world
	_orders.actor_id = Outcome.HERO
	_hero.follow(_world, Outcome.HERO)
	($DestinationMarker as DestinationMarker).follow(_world, Outcome.HERO)
	($FloorView as FloorView).follow(_world, Outcome.HERO)
	($WaveView as WaveView).follow(_world)
	($CompanionView as CompanionView).follow(_world)
	($CombatEffects as CombatEffects).follow(_world)
	($FightSounds as FightSounds).follow(_world, Outcome.HERO)
	($PowerUpChoice as PowerUpChoice).follow(_world)
	_hud.shows_message = false
	_show_run()
	($Minimap as Minimap).follow(_world, Outcome.HERO)
	_world.ticked.connect(_on_tick)


func _process(_delta: float) -> void:
	if _world.simulation == null:
		return
	if _world.simulation != _shown:
		_show_run()
	var boss: Health = null
	for each: SimActor in _world.simulation.near.living:
		# Only once it has noticed the hero: a bar from the start would say nothing.
		if each.stats.volley != null and each.memory != SimActor.Memory.NONE:
			boss = each.health
	var hero := _world.simulation.actor(Outcome.HERO)
	_hud.show_health(hero.health, boss, "BOSS_HEALTH")
	# A sign for a shut exit would only be noise until the boss is met.
	var shut := Outcome.is_shut(_world.simulation)
	# A pasted situation may have no exit at all.
	_exit.visible = _shown.exit_radius > 0 and (boss != null or not shut)
	_exit.show_shut(shut)


## What only changes with the whole run: its enemies and where its exit is.
func _show_run() -> void:
	_shown = _world.simulation
	($Bodies as DungeonBodies).show_run(_world, Outcome.HERO)
	($Minimap as Minimap).exit = _exit.show_run(_shown)


func _on_tick(events: Array[SimEvent]) -> void:
	_reactions += reactions_in(events)
	var result := Outcome.of(_world.simulation, Outcome.HERO)
	if result != Outcome.Result.ONGOING and not _world.paused:
		_world.paused = true
		ended.emit(result, _world.simulation.tick_count, _reactions)
