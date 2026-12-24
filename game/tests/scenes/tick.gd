extends Control
## Shows the running tick count and the first numbers drawn with a fixed seed.

const SEED := 1234
const DRAWS := 8

@onready var _world: World = $World
@onready var _ticks: Label = $Lines/Ticks
@onready var _numbers: Label = $Lines/Numbers


func _ready() -> void:
	var rng := Rng.new(SEED)
	var drawn := PackedStringArray()
	for i in DRAWS:
		drawn.append(str(rng.range_int(1, 100)))
	_numbers.text = "Seed %d: %s" % [SEED, ", ".join(drawn)]
	refresh()


func _process(_delta: float) -> void:
	refresh()


func refresh() -> void:
	_ticks.text = "Tick %d" % _world.simulation.tick_count
