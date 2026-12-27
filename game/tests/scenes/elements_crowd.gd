extends "res://tests/scenes/crowd.gd"
## The crowd of 50 with every enemy marked and reacting at once, again and again. It prints the
## draw calls and the frame times. With `?plain=1` or `-- plain`, marks and reactions are not
## drawn, to measure what they cost.

const REACTIONS: ReactionTable = preload("res://features/elements/reactions.tres")
## Frames from one time that all react to the next.
const EVERY := 45

var _plain := false
var _frame := 0
var _most_calls := 0.0
var _printed := false


func _ready() -> void:
	_plain = "plain" in OS.get_cmdline_user_args() or _asked_in_address()
	super()
	if _plain:
		_effects.signs.queue_free()
		_effects.bursts.queue_free()


func _process(delta: float) -> void:
	if _frame % EVERY == 0:
		_react()
	_frame += 1
	super(delta)
	var calls := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	_most_calls = maxf(_most_calls, calls)
	if _times.is_done() and not _printed:
		_printed = true
		print("ELEMENTS plain=%s most_draw_calls=%d " % [_plain, _most_calls], _times.lines())


static func _asked_in_address() -> bool:
	if not OS.has_feature("web"):
		return false
	return BrowserAddress.parameter(BrowserAddress.new().query(), "plain") == "1"


## All are marked, each gets one of the six reactions, and all are marked again.
func _react() -> void:
	var simulation := _world.simulation
	simulation.reactions = REACTIONS
	simulation.events.clear()
	var striker := simulation.actor(1)
	for actor: SimActor in simulation.actors().slice(1):
		var reaction := REACTIONS.reactions[actor.id % REACTIONS.reactions.size()]
		ElementRules.set_off(simulation, striker, actor, reaction)
		ElementRules.mark(simulation, actor, (actor.id % 3 + 1) as ElementState.Element)
	if not _plain:
		_effects.bursts.add(simulation.events)
