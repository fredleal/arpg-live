class_name RunSummary
extends Control
## Tells how a run went, over the end screen. Only its button takes presses: a tap anywhere else
## goes to what is behind it. It only draws.

var _link := ""

@onready var _title: Label = %Title
@onready var _time: Label = %Time
@onready var _best: Label = %Best
@onready var _defeated: Label = %Defeated
@onready var _damage: Label = %Damage
@onready var _found: Label = %Found
@onready var _killer: Label = %Killer
@onready var _seed: Label = %SeedText
@onready var _copy: Button = %Copy


func _ready() -> void:
	_copy.pressed.connect(_copy_link)


## Shows nothing while the run goes on. Otherwise fills it once, when the run ends, with the best
## time that `times_path` keeps, unless that is "".
func show_end(
	tally: RunTally, result: Outcome.Result, seed_value: int, times_path: String, is_new: bool
) -> void:
	if result == Outcome.Result.ONGOING:
		hide()
	elif not visible:
		var best := 0
		if not times_path.is_empty():
			best = PlayerSave.load_file(times_path).best_times.get(seed_value, 0)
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
	var page := BrowserAddress.new().page() if OS.has_feature("web") else ""
	_link = BrowserAddress.link(page, seed_value)
	show()


func _copy_link() -> void:
	DisplayServer.clipboard_set(_link)
	_copy.text = "LINK_COPIED"
