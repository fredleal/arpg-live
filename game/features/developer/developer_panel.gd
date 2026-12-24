class_name DeveloperPanel
extends CanvasLayer
## A button that opens the developer tools of one world: control of time, ranges, state and
## the situation of the fight.

const ORDERS: Array[String] = ["none", "move", "attack"]
const SPEEDS: Dictionary[String, float] = {"Slow": 0.25, "Normal": 1.0, "Fast": 4.0}

var world: World

@onready var _toggle: Button = $Toggle
@onready var _panel: PanelContainer = $Panel
@onready var _state: Label = $Panel/Rows/State
@onready var _times: TimeReadout = $Times
@onready var _log: LogReadout = $Log
@onready var _rings: RangeRings = $Rings
@onready var _bodies: AddedBodies = $Bodies
@onready var _situation: SituationTools = $Panel/Rows/Situation
@onready var _box: SituationBox = $SituationBox


func _ready() -> void:
	_rings.world = world
	_bodies.world = world
	_situation.world = world
	_times.watch(world)
	_box.world = world
	button("Copy").pressed.connect(_box.copy)
	button("Open").pressed.connect(_box.ask)
	_toggle.pressed.connect(_open_or_close)
	button("Pause").toggled.connect(func(on: bool) -> void: world.paused = on)
	button("Step").pressed.connect(world.step)
	button("Ranges").toggled.connect(func(on: bool) -> void: _rings.visible = on)
	for speed_name: String in SPEEDS:
		button(speed_name).pressed.connect(func() -> void: world.speed = SPEEDS[speed_name])


func _process(_delta: float) -> void:
	# A scene may set these too, so the buttons show what the world does.
	button("Pause").set_pressed_no_signal(world.paused)
	for speed_name: String in SPEEDS:
		button(speed_name).set_pressed_no_signal(world.speed == SPEEDS[speed_name])
	if _panel.visible:
		_state.text = _describe(world.simulation)
		_log.present(world.history)


func button(button_name: String) -> Button:
	return get_node("Panel/Rows/Buttons/" + button_name)


func _open_or_close() -> void:
	_panel.visible = not _panel.visible
	_times.visible = _panel.visible
	_log.visible = _panel.visible
	if not _panel.visible:
		_situation.disarm()


func _describe(simulation: Simulation) -> String:
	var parts := PackedStringArray(
		["Tick %d, seed %d" % [simulation.tick_count, simulation.seed_value]]
	)
	for each: SimActor in simulation.actors():
		var health := each.health
		var values := [each.id, health.current, health.maximum, ORDERS[each.order]]
		parts.append("#%d: %d/%d %s" % values + (" god" if each.invincible else ""))
	return "  |  ".join(parts)
