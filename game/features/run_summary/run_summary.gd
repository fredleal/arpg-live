class_name RunSummary
extends Control
## The end screen of a run: who fell, what stays, the button that goes on and, small, the numbers.
## It covers the fight. It only draws.

## After a lost run, the player wants the same dungeon once more.
signal same_asked

## Over every layer of a fight, under the menu.
const LAYER := 5

## The widest that the lines get, and what stays free at the two sides of them.
const WIDEST := 1100.0
const SIDES := 40.0

## What stays, as `RunNews` says it. Set it before the run is presented.
var news := PackedStringArray()

var _link := ""
var _deaf := DeafTime.new()
## The button that goes on: it belongs to who listens to it, and lies on `_slot`.
var _button: Button

@onready var _title: Label = %Title
@onready var _time: Label = %Time
@onready var _best: Label = %Best
@onready var _defeated: Label = %Defeated
@onready var _damage: Label = %Damage
@onready var _found: Label = %Found
@onready var _kept: Label = %Kept
@onready var _slot: Control = %Slot
@onready var _numbers: Control = %Numbers
@onready var _same: Button = %Same
@onready var _seed: Label = %SeedText
@onready var _copy: Button = %Copy


func _ready() -> void:
	_copy.pressed.connect(_copy_link)
	_deaf.watch(_same, same_asked.emit)
	visibility_changed.connect(_cover)
	resized.connect(_widen)
	_widen()
	if get_parent() is FightHud:
		_take_button(get_parent())


func _process(delta: float) -> void:
	_deaf.advance(delta)
	if visible and _button:
		_button.global_position = _slot.global_position
		_button.size = _slot.size


## Puts the end button of `hud`, over which this screen is, in its place among the lines.
func _take_button(hud: FightHud) -> void:
	hud.button_text = "BACK_TO_TOWN"
	_button = hud.get_node("End")
	hud.move_child.call_deferred(_button, -1)
	_button.set_anchors_preset(Control.PRESET_TOP_LEFT)
	for state: String in ["normal", "hover", "pressed"]:
		_button.remove_theme_stylebox_override(state)


## Lets keys and a gamepad move between `end`, the button that goes on, and the second choice.
func join(end: Button) -> void:
	end.focus_neighbor_bottom = end.get_path_to(_same)
	_same.focus_neighbor_top = _same.get_path_to(end)


## Call it with the state of the run: it is filled once, when the run ends. `times_path` is where
## the best times are kept, or "" when they are not.
func follow(
	result: Outcome.Result, tally: RunTally, seed_value: int, times_path: String, is_new: bool
) -> void:
	if result == Outcome.Result.ONGOING:
		news.clear()
		hide()
	elif not visible:
		var best := 0
		if not times_path.is_empty():
			best = PlayerSave.load_file(times_path).run_times.get(seed_value, 0)
		present(tally, result == Outcome.Result.WON, seed_value, best, is_new)


## `best` is the best time of the seed in ticks, or 0 when none is kept.
func present(tally: RunTally, won: bool, seed_value: int, best: int, is_new: bool) -> void:
	var fell := tr("DEFEATED_BY") % RunText.kind(tally.killer) if tally.killer else tr("YOU_LOST")
	_title.text = tr("BOSS_FELL") if won else fell
	_kept.visible = not news.is_empty()
	_kept.text = "\n".join(news)
	_time.text = tr("RUN_TIME") % RunText.time(tally.ticks)
	_best.visible = best > 0
	_best.text = tr("NEW_BEST" if is_new else "BEST_TIME") % RunText.time(best)
	_defeated.text = tr("DEFEATED") % RunText.defeated(tally.defeated)
	_damage.text = tr("DAMAGE") % [tally.dealt, tally.taken]
	_found.text = tr("ITEMS_FOUND") % tally.found
	_seed.text = tr("SEED") % seed_value
	_copy.text = "COPY_LINK"
	_same.visible = not won
	_deaf.restart()
	var page := BrowserAddress.new().page() if OS.has_feature("web") else ""
	_link = BrowserAddress.link(page, seed_value)
	show()


## A low wide screen has room at the sides and not below.
func _widen() -> void:
	var wide := minf(size.x - SIDES, WIDEST)
	for line: Control in [_title, _kept, _numbers, _defeated]:
		line.custom_minimum_size.x = wide


func _cover() -> void:
	var layer := get_parent() as CanvasLayer
	if layer:
		layer.layer = LAYER if visible else 1


func _copy_link() -> void:
	DisplayServer.clipboard_set(_link)
	_copy.text = "LINK_COPIED"
