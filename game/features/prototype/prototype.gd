extends Node3D
## The playable prototype: one room, one hero, one enemy. It draws the fight and sends commands.

## Meters from a wall to the closest an actor's center gets, so that no part of a body goes into it.
const BODY_MARGIN := 0.8

var _fight: Fight

@onready var _world: World = $World
@onready var _room: Room = $Room
@onready var _hero: Hero = $Hero
@onready var _enemy: Enemy = $Enemy
@onready var _marker: DestinationMarker = $DestinationMarker
@onready var _orders: HeroOrders = $HeroOrders
@onready var _pointer: PointerMove = $PointerMove
@onready var _action: ActionMove = $ActionMove
@onready var _effects: CombatEffects = $CombatEffects
@onready var _hud: FightHud = $Hud
@onready var _sounds: FightSounds = $FightSounds
@onready var _loot: LootView = $LootView


func _ready() -> void:
	_orders.world = _world
	_effects.follow(_world)
	_hud.restart_requested.connect(_start_fight)
	_start_fight()


func _process(_delta: float) -> void:
	_show_state()


func _start_fight() -> void:
	_world.start(_room.bounds.grow(-BODY_MARGIN))
	_fight = Fight.new(_world.simulation)
	_orders.actor_id = _fight.hero_id
	# A press that was still held when the last fight ended must not move the new hero.
	_pointer.release()
	_action.release()
	_hero.basis = Basis.IDENTITY
	_hero.follow(_world, _fight.hero_id)
	_marker.follow(_world, _fight.hero_id)
	_enemy.actor_id = _fight.enemy_id
	_enemy.refresh()
	_sounds.follow(_world, _fight.hero_id)
	_loot.follow(_world, _fight.hero_id)
	_hero.show()
	_enemy.show()
	_show_state()


func _show_state() -> void:
	var hero := _world.simulation.actor(_fight.hero_id)
	var enemy := _world.simulation.actor(_fight.enemy_id)
	_hud.show_health(hero.health, enemy.health)
	# Not `_fight.result()`: opening a situation replaces the simulation of the world.
	_hud.show_result(Outcome.of(_world.simulation, _fight.hero_id))
