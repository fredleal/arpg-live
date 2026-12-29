extends "res://features/dungeon/dungeon_game.gd"
## Measures the game on a real phone (docs/phone-test.md): floor 3 of one seed with its light, 30
## enemies around a hero who walks by itself. One press starts 20 s, and then it says how smooth.

const SEED := 4
const FLOOR_NUMBER := 3
## 20 s after the warm up of `CrowdTimes`.
const LENGTH_USEC := 20_000_000 + CrowdTimes.WARMUP_USEC

var _times: CrowdTimes
var _crowd: PhoneCrowd
var _report := ""

@onready var _shade: ColorRect = $Phone/Shade
@onready var _rows: MenuRows = $Phone/Shade/Center/Rows
@onready var _left: Label = $Phone/Left


func _ready() -> void:
	super()
	start(SEED, FLOOR_NUMBER)
	_crowd = PhoneCrowd.new(_world.simulation, _hero_id)
	_world.paused = true
	_ask()


func _process(delta: float) -> void:
	super(delta)
	if _times == null or _times.is_done():
		return
	_times.add(Time.get_ticks_usec())
	_left.text = tr("PHONE_MEASURING") % _times.seconds_left()
	if _times.is_done():
		_show_result()


func _on_tick(events: Array[SimEvent]) -> void:
	super(events)
	var command := _crowd.step(_world.simulation, _hero_id)
	if command != null:
		_world.send(command)


func _ask() -> void:
	_rows.clear()
	_rows.add_text("PHONE_TITLE")
	_rows.add_button("Start", "PHONE_START", _measure).grab_focus()


func _measure() -> void:
	_times = CrowdTimes.new(LENGTH_USEC)
	# The panel would hide the game and so make it cheaper to draw.
	_shade.hide()
	_left.show()
	_world.paused = false


func _show_result() -> void:
	_world.paused = true
	var frames := _times.frames()
	var numbers := PhoneReport.numbers(frames)
	var release: String = ProjectSettings.get_setting("application/config/version")
	var version := "%s %s" % [release, BuildVersion.commit()]
	var screen := DisplayServer.window_get_size()
	_report = PhoneReport.text(frames, screen, PhoneReport.graphics(), version)
	_rows.clear()
	_rows.add_text(PhoneReport.verdict(frames), 56)
	_rows.add_text(tr("PHONE_FPS") % numbers["fps"], 32)
	_rows.add_text(tr("PHONE_SLOWEST_5") % numbers["p95"], 32)
	_rows.add_text(tr("PHONE_SLOWEST") % numbers["worst"], 32)
	_rows.add_button("Copy", "PHONE_COPY", _copy).grab_focus()
	_left.hide()
	_shade.show()


func _copy() -> void:
	DisplayServer.clipboard_set(_report)
	_show_copied()


## The text stays on the screen too: a browser can refuse the copy and say nothing. Then a
## picture of the screen has the same result.
func _show_copied() -> void:
	_rows.clear()
	_rows.add_text(_report, 26)
	_rows.add_button("Copy", "PHONE_COPIED", _copy).grab_focus()
