extends Control
## The waves of the layers of the music, the time it took to make them, and a small fight to hear
## them change: hit the hero until their health is low, heal, or pause.

## Columns drawn per wave.
const COLUMNS := 500
const WAVE_HEIGHT := 70.0

var _hero: int
var _enemy: int

@onready var _world: World = $World
@onready var _sounds: FightSounds = $FightSounds
@onready var _list: VBoxContainer = $List
## In one row, so that the list stays under the sound button on a wide screen.
@onready var _buttons := HBoxContainer.new()


func _ready() -> void:
	_world.start(Rect2(-8, -8, 16, 16))
	_hero = _add_fighter(Vector2.ZERO)
	_enemy = _add_fighter(Vector2(1, 0))
	_sounds.follow(_world, _hero)
	_world.ticked.connect(_stop_enemy)
	_show_waves()
	_list.add_child(_buttons)
	_add_button("Hit", func() -> void: _world.send(SimCommand.attack(_enemy, _hero)))
	_add_button("Heal", func() -> void: _world.simulation.actor(_hero).health.restore())
	_add_button("Pause", func() -> void: _world.paused = not _world.paused)


## One tap is one hit: an attack order would repeat until the hero dies.
func _stop_enemy(_events: Array[SimEvent]) -> void:
	_world.simulation.actor(_enemy).order = SimActor.Order.NONE


func _show_waves() -> void:
	var start := Time.get_ticks_usec()
	var layers := MusicMaker.Layer.values().map(MusicMaker.make)
	var msec := (Time.get_ticks_usec() - start) / 1000.0
	_add_label("Made in %.1f ms" % msec)
	for layer: MusicMaker.Layer in MusicMaker.Layer.values():
		var name_of: String = MusicMaker.Layer.find_key(layer)
		_add_label(name_of.capitalize())
		var wave := Control.new()
		wave.custom_minimum_size = Vector2(COLUMNS, WAVE_HEIGHT)
		wave.draw.connect(_draw_wave.bind(wave, layers[layer].data))
		_list.add_child(wave)


## All waves to the same scale: the loudest layer fills its height.
func _draw_wave(wave: Control, data: PackedByteArray) -> void:
	var scale_y: float = WAVE_HEIGHT / 2 / (MusicMaker.PEAKS.values().max() * 32767)
	var per_column := data.size() / 2 / COLUMNS
	for column in COLUMNS:
		var loudest := 0
		for at in per_column:
			loudest = maxi(loudest, absi(data.decode_s16((column * per_column + at) * 2)))
		var half := maxf(loudest * scale_y, 0.5)
		var x := column + 0.5
		var middle := WAVE_HEIGHT / 2
		wave.draw_line(Vector2(x, middle - half), Vector2(x, middle + half), Color.WHITE)


func _add_label(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 28)
	_list.add_child(label)


func _add_button(text: String, pressed: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(160, 80)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 36)
	button.pressed.connect(pressed)
	_buttons.add_child(button)


func _add_fighter(at: Vector2) -> int:
	var stats := ActorStats.new()
	stats.max_health = 10
	stats.attack = AttackStats.new()
	stats.attack.damage = 1
	stats.attack.reach = 3.0
	return _world.simulation.add_actor(stats, at)
