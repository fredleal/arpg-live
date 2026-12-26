extends Node3D
## 20 to 200 enemies that fight, to read on a real device how fast the game runs: after 10 seconds
## it shows the frame times, to copy as text. It is the fight of `task bench`, but the hits
## take health.

const START_SIZE := 50
## More than any crowd deals while it is measured, so that none dies.
const ENDLESS_HEALTH := 1_000_000

var _size := 0
var _times: CrowdTimes

@onready var _world: World = $World
@onready var _floor: FloorView = $Floor
@onready var _bodies: Node3D = $Bodies
@onready var _effects: CombatEffects = $CombatEffects
@onready var _result: Label = %Result
@onready var _copy: Button = %Copy


func _ready() -> void:
	_floor.draw(_open_floor(BenchFight.ROOM))
	_effects.follow(_world)
	_copy.pressed.connect(_copy_result)
	for button: Button in %Sizes.get_children():
		button.pressed.connect(_start.bind(button.text.to_int()))
	_start(START_SIZE)


func _process(_delta: float) -> void:
	if _times.is_done():
		return
	_times.add(Time.get_ticks_usec())
	if _times.is_done():
		_result.text = "%d enemies\n%s" % [_size, "\n".join(_times.lines())]
		_copy.disabled = false
	else:
		_result.text = "%d enemies: measuring, %d s left" % [_size, _times.seconds_left()]


func _start(size: int) -> void:
	_size = size
	_times = CrowdTimes.new()
	_copy.disabled = true
	_copy.text = "Copy result"
	for body in _bodies.get_children():
		_bodies.remove_child(body)
		body.queue_free()
	_world.start(BenchFight.ROOM)
	_world.simulation = BenchFight.create(size)
	for actor: SimActor in _world.simulation.actors():
		# The bench keeps them unharmed, which would draw no damage numbers and no health bars.
		actor.invincible = false
		actor.health = Health.new(ENDLESS_HEALTH)
		_effects.track(actor.id, Enemy.add_to(_bodies, _world, actor.id))


func _copy_result() -> void:
	var screen := DisplayServer.window_get_size()
	var release: String = ProjectSettings.get_setting("application/config/version")
	var version := "%s %s" % [release, BuildVersion.commit()]
	DisplayServer.clipboard_set(_times.text(_size, screen, version))
	_copy.text = "Copied"


static func _open_floor(area: Rect2) -> FloorMap:
	var rows := PackedStringArray()
	for y in int(area.size.y):
		rows.append(FloorMap.FLOOR.repeat(int(area.size.x)))
	return FloorMap.new(Vector2i(area.position), rows)
