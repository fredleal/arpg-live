class_name Town
extends Node3D
## The square of the town in the published game: it makes its run, puts the scenery and the talk
## into the scene, hides what only a fight needs and tells when the hero goes through the door.

## The hero went through the door of the church.
signal entered

## Its own colors and light, whatever floor of the church the hero comes from.
const LOOK: DungeonLook = preload("res://features/town/square_look.tres")
## The middle of the picture, a little toward the church, so that all of it is on the screen.
const MIDDLE := Vector3(5.5, 1.0, 4.5)

@export var orders: HeroOrders
@export var camera: IsoCamera
@export var torches: TorchView
@export var looks: DungeonLookView
## What the square does not show: it is neither drawn nor does it take input there.
@export var fight_only: Array[Node] = []

## The save of the class that the villagers sell from, or "" when they sell nothing.
var shop_path := "":
	set(value):
		shop_path = value
		_talk.shop_path = value

var _world: World
var _square: Simulation
var _scenery: TownScenery
var _talk := TownTalk.new()
var _followed: Node3D


func _ready() -> void:
	_talk.orders = orders
	add_child(_talk)


## Begins the square in `world` for a hero of `hero_class` wearing `worn`. Returns its id.
func open(world: World, hero_class: HeroClass, worn: Array[Item]) -> int:
	if _world == null:
		_world = world
		_world.ticked.connect(_on_tick)
	_square = TownSquare.make(world, hero_class, worn)
	return Outcome.HERO


## What the story says on this visit: call it after `open`.
func tell(moment: String, demon_speaks: bool) -> void:
	_talk.begin(moment)
	if demon_speaks:
		_talk.hear_demon()


## Whether the run of the world is the square.
func is_open() -> bool:
	return _world != null and _world.simulation == _square


## Call it after the run of the square is drawn: the night, the church and the camera.
func dress() -> void:
	if _scenery == null:
		_scenery = TownScenery.new()
		add_child(_scenery)
		_followed = camera.target
	camera.target = null
	camera.center = MIDDLE
	looks.wear(LOOK)
	torches.burn(LOOK.torch_color)
	torches.show_torches(TownScenery.FLAMES)
	_show_fight(false)
	_talk.visible = true


## Gives the screen back to a run of the church.
func close() -> void:
	if _scenery == null:
		return
	_scenery.queue_free()
	_scenery = null
	camera.target = _followed
	_talk.visible = false
	_show_fight(true)


func _show_fight(shown: bool) -> void:
	looks.visible = shown
	for each: Node in fight_only:
		each.process_mode = PROCESS_MODE_INHERIT if shown else PROCESS_MODE_DISABLED
		each.set("visible", shown)


func _on_tick(_events: Array[SimEvent]) -> void:
	if is_open() and TownSquare.is_at_door(_square.actor(Outcome.HERO).position):
		# Later: the run of the world must not change while it ticks.
		_enter.call_deferred()


func _enter() -> void:
	if is_open():
		entered.emit()
