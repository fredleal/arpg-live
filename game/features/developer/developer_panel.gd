class_name DeveloperPanel
extends CanvasLayer
## A button that opens the developer tools of one world: control of time, ranges, state and
## the situation of the fight.

const ORDERS: Array[String] = ["none", "move", "attack"]
const SPEEDS: Dictionary[String, float] = {"Slow": 0.25, "Normal": 1.0, "Fast": 4.0}
## A screen smaller than this both ways, such as square or 4:3, has no room for the big panel above
## the log: the panel and the log get smaller there.
const SMALL_SCREEN := Vector2(1280, 940)
## Each is [big screens, small screens].
const BUTTON_SIZES: Array[Vector2] = [Vector2(130, 80), Vector2(90, 56)]
const BUTTON_FONTS: Array[int] = [32, 22]
const STATE_FONTS: Array[int] = [26, 18]
const LOG_FONTS: Array[int] = [18, 16]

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
	get_viewport().size_changed.connect(_fit_screen)
	_fit_screen()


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


func _fit_screen() -> void:
	var screen := get_viewport().get_visible_rect().size
	var small := int(screen.x < SMALL_SCREEN.x and screen.y < SMALL_SCREEN.y)
	for each: Button in _panel.find_children("*", "Button", true, false):
		each.custom_minimum_size = BUTTON_SIZES[small]
		each.add_theme_font_size_override("font_size", BUTTON_FONTS[small])
	_state.add_theme_font_size_override("font_size", STATE_FONTS[small])
	_log.add_theme_font_size_override("font_size", LOG_FONTS[small])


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
