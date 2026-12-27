class_name TrialRun
extends Node3D
## Draws one run of the companion prototype and sends the commands of the player, until it ends.

signal ended(result: Outcome.Result, ticks: int, reactions: int)

var _reactions := 0

@onready var _world: World = $World
@onready var _orders: HeroOrders = $HeroOrders
@onready var _hud: FightHud = $Hud
@onready var _hero: Hero = $Hero
@onready var _exit: ExitMarker = $ExitMarker


static func reactions_in(events: Array[SimEvent]) -> int:
	var count := func(sum: int, event: SimEvent) -> int:
		var kinds := [SimEvent.Kind.REACTION, SimEvent.Kind.LIGHT]
		return sum + int(event.kind in kinds)
	return events.reduce(count, 0)


## Call it once, right after it is in the tree.
func begin(
	companion: CompanionStats, element: ElementState.Element, weapon: Weapon, seed_value: int
) -> void:
	_world.start(Trial.bounds(), seed_value)
	Trial.set_up(_world.simulation, companion, element, weapon)
	_orders.world = _world
	_orders.actor_id = Outcome.HERO
	_hero.follow(_world, Outcome.HERO)
	($DestinationMarker as DestinationMarker).follow(_world, Outcome.HERO)
	($FloorView as FloorView).follow(_world, Outcome.HERO)
	($Bodies as DungeonBodies).show_run(_world, Outcome.HERO)
	($WaveView as WaveView).follow(_world)
	($CompanionView as CompanionView).follow(_world)
	($CombatEffects as CombatEffects).follow(_world)
	($FightSounds as FightSounds).follow(_world, Outcome.HERO)
	($PowerUpChoice as PowerUpChoice).follow(_world)
	_hud.shows_message = false
	var minimap: Minimap = $Minimap
	minimap.exit = _exit.show_run(_world.simulation)
	minimap.follow(_world, Outcome.HERO)
	_world.ticked.connect(_on_tick)


func _process(_delta: float) -> void:
	if _world.simulation == null:
		return
	var boss: Health = null
	for each: SimActor in _world.simulation.near.living:
		# Only once it has noticed the hero: a bar from the start would say nothing.
		if each.stats.volley != null and each.memory != SimActor.Memory.NONE:
			boss = each.health
	var hero := _world.simulation.actor(Outcome.HERO)
	_hud.show_health(hero.health, boss, "BOSS_HEALTH")
	# The developer panel can open a situation without a companion.
	var companion := _world.simulation.companion
	var stats := null if companion == null else companion.stats as CompanionStats
	if stats != null and stats.burst_reach > 0.0:
		_hud.show_shield(hero.shield, stats.shield_limit)
	# A sign for a shut exit would only be noise until the boss is met.
	var shut := Outcome.is_shut(_world.simulation)
	_exit.visible = boss != null or not shut
	_exit.show_shut(shut)


func _on_tick(events: Array[SimEvent]) -> void:
	_reactions += reactions_in(events)
	var result := Outcome.of(_world.simulation, Outcome.HERO)
	if result != Outcome.Result.ONGOING and not _world.paused:
		_world.paused = true
		ended.emit(result, _world.simulation.tick_count, _reactions)
