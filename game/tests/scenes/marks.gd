extends Node3D
## The marks test room (`MarksRoom`): each cut leaves a mark and the spin bursts them. It is played
## live, and after a win or a loss one press starts it again.

## Seconds before the room begins, so that the player finds the hero.
const HOLD := 1.0

@onready var _world: World = $World
@onready var _hero: Hero = $Hero
@onready var _orders: HeroOrders = $HeroOrders
@onready var _hud: FightHud = $Hud
@onready var _sounds: FightSounds = $FightSounds
@onready var _music: MarksMusic = $Music


func _ready() -> void:
	_world.start(MarksRoom.bounds(), 1)
	MarksRoom.set_up(_world.simulation)
	var hero_id := Outcome.HERO
	_orders.world = _world
	_orders.actor_id = hero_id
	_hero.follow(_world, hero_id)
	($DestinationMarker as DestinationMarker).follow(_world, hero_id)
	($FloorView as FloorView).follow(_world, hero_id)
	($Bodies as DungeonBodies).show_run(_world, hero_id)
	($WaveView as WaveView).follow(_world)
	($CombatEffects as CombatEffects).follow(_world)
	_sounds.follow(_world, hero_id)
	# The music of the room takes the place of that of a fight.
	_sounds.music().set_away(true)
	_music.follow(_world)
	($MarkView as MarkView).follow(_world)
	_hud.restart_requested.connect(func() -> void: get_tree().reload_current_scene())
	_world.hold(HOLD)


func _process(_delta: float) -> void:
	_music.on = _sounds.is_on()
	_hud.show_health(_world.simulation.actor(Outcome.HERO).health)
	_hud.show_result(Outcome.of(_world.simulation, Outcome.HERO))
