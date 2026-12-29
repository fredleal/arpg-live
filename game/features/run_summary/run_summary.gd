class_name RunSummary
extends Control
## Tells how a run went, over the end screen. Only its buttons take presses: a tap anywhere else
## goes to what is behind it. It only draws.

## After a lost run, the player wants the same dungeon once more.
signal same_asked

var _link := ""
var _deaf := DeafTime.new()

@onready var _title: Label = %Title
@onready var _time: Label = %Time
@onready var _best: Label = %Best
@onready var _defeated: Label = %Defeated
@onready var _damage: Label = %Damage
@onready var _found: Label = %Found
@onready var _killer: Label = %Killer
@onready var _seed: Label = %SeedText
@onready var _copy: Button = %Copy
@onready var _same: Button = %Same
@onready var _again: Label = %Again


func _ready() -> void:
	_copy.pressed.connect(_copy_link)
	_deaf.watch(_same, same_asked.emit)


func _process(delta: float) -> void:
	_deaf.advance(delta)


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
		hide()
	elif not visible:
		var best := 0
		if not times_path.is_empty():
			best = PlayerSave.load_file(times_path).run_times.get(seed_value, 0)
		present(tally, result == Outcome.Result.WON, seed_value, best, is_new)


## `best` is the best time of the seed in ticks, or 0 when none is kept.
func present(tally: RunTally, won: bool, seed_value: int, best: int, is_new: bool) -> void:
	_title.text = tr("YOU_WON") if won else tr("YOU_LOST")
	_time.text = tr("RUN_TIME") % RunText.time(tally.ticks)
	_best.visible = best > 0
	_best.text = tr("NEW_BEST" if is_new else "BEST_TIME") % RunText.time(best)
	_defeated.text = tr("DEFEATED") % RunText.defeated(tally.defeated)
	_damage.text = tr("DAMAGE") % [tally.dealt, tally.taken]
	_found.text = tr("ITEMS_FOUND") % tally.found
	_killer.visible = not tally.killer.is_empty()
	_killer.text = tr("KILLED_BY") % RunText.kind(tally.killer)
	_seed.text = tr("SEED") % seed_value
	_copy.text = "COPY_LINK"
	_same.visible = not won
	_again.text = "TAP_TO_PLAY_AGAIN" if won else "TAP_FOR_A_NEW_CHURCH"
	_deaf.restart()
	var page := BrowserAddress.new().page() if OS.has_feature("web") else ""
	_link = BrowserAddress.link(page, seed_value)
	show()


func _copy_link() -> void:
	DisplayServer.clipboard_set(_link)
	_copy.text = "LINK_COPIED"
