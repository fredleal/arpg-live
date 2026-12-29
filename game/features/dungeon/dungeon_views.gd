class_name DungeonViews
extends Node3D
## The part of the published game that draws the run of its world (`dungeon_game.gd`).

var _hero_id: int
var _descent: DungeonDescent
## The run that is drawn. Opening a situation replaces the one of the world.
var _shown: Simulation
var _tally: RunTally
var _new_best := false
## Null on a floor without an exit to lead to.
var _guide: ExitGuide

@onready var _world: World = $World
@onready var _view: FloorView = $FloorView
@onready var _looks: DungeonLookView = $Looks
@onready var _place: PlaceName = $Hud/Place
@onready var _hero: Hero = $Hero
@onready var _marker: DestinationMarker = $DestinationMarker
@onready var _bodies: DungeonBodies = $Bodies
@onready var _exit: ExitMarker = $ExitMarker
@onready var _minimap: Minimap = $Minimap
@onready var _orders: HeroOrders = $HeroOrders
@onready var _pointer: PointerMove = $PointerMove
@onready var _effects: CombatEffects = $CombatEffects
@onready var _action: ActionMove = $ActionMove
@onready var _summary: RunSummary = $Hud/Summary
@onready var _hud: FightHud = $Hud
@onready var _seed_label: Label = $Hud/Seed
@onready var _floor_label: Label = $Hud/Floor
@onready var _sounds: FightSounds = $FightSounds
@onready var _loot: LootView = $LootView
@onready var _chests: ChestView = $ChestView
@onready var _gold: GoldView = $GoldView
@onready var _light: DungeonLight = $DungeonLight
@onready var _torches: TorchView = $Torches


func _set_up_light(query: String) -> void:
	_light.hero = _hero
	_light.set_shadows(LightSetting.has_shadows(query))
	_torches.hero = _hero


func _show_run() -> void:
	_shown = _world.simulation
	_tally = _descent.tally_of(_shown, _hero_id)
	_new_best = false
	_summary.hide()
	# A press that was still held when the last run ended must not move the new hero.
	_pointer.release()
	_action.release()
	_hero.follow(_world, _hero_id)
	_marker.follow(_world, _hero_id)
	_view.follow(_world, _hero_id)
	_looks.show_look(_shown, _descent.rules.floor_number)
	_place.announce(_looks.look.title, _world)
	_bodies.show_run(_world, _hero_id)
	_minimap.exit = _exit.show_run(_shown)
	_minimap.follow(_world, _hero_id)
	_sounds.follow(_world, _hero_id)
	_sounds.goes_on = _shown == _descent.simulation and not _descent.rules.is_last()
	_sounds.floor_number = _descent.rules.floor_number
	_loot.follow(_world, _hero_id)
	_chests.follow(_world, _hero_id)
	_gold.follow(_world)
	_show_light()


## Leads the sign of the exit on.
func _physics_process(seconds: float) -> void:
	if _shown == null or _shown != _world.simulation:
		return
	var hero := _shown.actor(_hero_id)
	if _guide == null or hero == null or _minimap.seen == null:
		return
	var living := _shown.actors().filter(
		func(each: SimActor) -> bool: return not each.health.is_dead()
	)
	var known := _minimap.seen.has(_shown.floor_map.floor_tile_at(_shown.exit_point))
	var progress := Vector2i(_minimap.seen.count(), living.size())
	_exit.wanted = _guide.advance(known, progress, 0.0 if _world.paused else seconds)
	_exit.lead(hero.position, _guide.door_from(hero.position), ExitGuide.RULES.turn_speed)


## Whether the exit is shut, and at stairs of this run the health that comes back to `hero`.
func _show_exit(hero: SimActor) -> void:
	var own := _world.simulation == _descent.simulation
	var back := _descent.rules.gives_back(hero) if own else 0
	_exit.show_shut(Outcome.is_shut(_world.simulation), back)


## The bodies glow, so that they stand out also far from a torch. A run of another scene has no
## rooms here, and so it may get few torches or none.
func _show_light() -> void:
	var map := _view.map()
	var rooms := _descent.rooms_of(_shown)
	var way := PackedVector2Array()
	var places: Array[Vector2] = []
	var reach := 0.0
	_guide = null
	if map and _shown.exit_radius > 0 and not rooms.is_empty():
		var exit := _shown.exit_point
		var start := DungeonGenerator.start_of(rooms) + Vector2(map.origin)
		way = FloorWay.of(PathFinder.new(map), map, start, exit)
		_guide = ExitGuide.new(map, rooms, exit)
		places.append(exit)
		reach = DungeonLight.exit_reach(map, rooms, exit)
	_light.show_places(places, reach)
	_torches.taken = places.size()
	_torches.show_floor(map, rooms, _shown.seed_value, _looks.look, way)
	for bodies: Node in [_hero, _bodies, _chests]:
		Glow.on(bodies)


## A test scene may say it is, to be the whole game.
func _is_published() -> bool:
	return scene_file_path == ProjectSettings.get_setting("application/run/main_scene")


## Draws the numbers over the run and returns how it stands.
func _show_hud() -> Outcome.Result:
	_seed_label.text = tr("SEED") % _world.simulation.seed_value
	_floor_label.visible = _world.simulation == _descent.simulation
	_floor_label.text = tr("FLOOR") % [_descent.rules.floor_number, _descent.rules.count()]
	var guard := BossRules.fighting_guard(_world.simulation, _hero_id)
	var hero := _world.simulation.actor(_hero_id)
	_hud.show_health(hero.health, guard.health if guard else null, "BOSS_HEALTH")
	_show_exit(hero)
	var result := Outcome.of(_world.simulation, _hero_id)
	if _descent.leads_down(_world.simulation):
		# The next floor is coming: this is no end.
		result = Outcome.Result.ONGOING
	_hud.show_result(result)
	return result
