class_name SituationTools
extends HFlowContainer
## The buttons that change a fight. They only send developer commands, so nothing here changes the
## state. "Teleport" and "Enemy" wait for a tap on the floor, which the picker takes from the game.

const ENEMY_STATS: ActorStats = preload("res://features/enemy/enemy.tres")
## Scenes add their hero first: new enemies hunt it.
const HERO_ID := 1

## Covers the screen under the panel while a button waits for the floor.
@export var picker: Control

var world: World
## Who "God", "Heal", "Kill" and "Teleport" are about.
var _chosen := HERO_ID


func _ready() -> void:
	$Target.pressed.connect(_choose_next)
	_send_on("GodOn", func() -> SimCommand: return SimCommand.invincible(_chosen, true))
	_send_on("GodOff", func() -> SimCommand: return SimCommand.invincible(_chosen, false))
	_send_on("Heal", func() -> SimCommand: return SimCommand.heal(_chosen))
	_send_on("Kill", func() -> SimCommand: return SimCommand.kill(_chosen))
	$Teleport.toggled.connect(_wait_for_floor)
	$Enemy.toggled.connect(_wait_for_floor)
	picker.gui_input.connect(_on_picker_input)


func _process(_delta: float) -> void:
	# A new run may have fewer actors.
	if _chosen > world.simulation.actors().size():
		_chosen = HERO_ID
	$Target.text = "Actor #%d" % _chosen
	# Without a 3D camera there is no floor to tap.
	var no_floor := get_viewport().get_camera_3d() == null
	$Teleport.disabled = no_floor
	$Enemy.disabled = no_floor


## Stops waiting for a tap on the floor.
func disarm() -> void:
	$Teleport.button_pressed = false
	$Enemy.button_pressed = false


func _send_on(button_name: String, command: Callable) -> void:
	get_node(button_name).pressed.connect(func() -> void: world.send(command.call()))


func _choose_next() -> void:
	_chosen = _chosen % maxi(world.simulation.actors().size(), 1) + 1


func _wait_for_floor(_on: bool) -> void:
	picker.visible = $Teleport.button_pressed or $Enemy.button_pressed


# On release, so that the game sees no part of the tap.
func _on_picker_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or click.button_index != MOUSE_BUTTON_LEFT or click.pressed:
		return
	var on_screen := picker.get_global_transform() * click.position
	var point := FloorPoint.under(get_viewport().get_camera_3d(), on_screen)
	if $Teleport.button_pressed:
		world.send(SimCommand.teleport(_chosen, point))
	else:
		world.send(SimCommand.add_actor(ENEMY_STATS, point, HERO_ID))
	disarm()
