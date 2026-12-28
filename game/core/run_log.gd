class_name RunLog
extends RefCounted
## What led to this moment of a run: its last events, and the last errors and warnings, each line
## with its tick. It lives in memory only, and is not part of the state of the simulation.

## What is said of an event that names only who.
const ALONE: Dictionary[SimEvent.Kind, String] = {
	SimEvent.Kind.DEATH: "died",
	SimEvent.Kind.BLOW: "struck all around",
	SimEvent.Kind.QUICK: "used the quick ability",
	SimEvent.Kind.FULL: "filled a skill",
	SimEvent.Kind.STUN: "ran into a wall and is stunned",
	SimEvent.Kind.BURST: "shot what burst",
	SimEvent.Kind.SPELL: "acted with a skill",
	SimEvent.Kind.CHAIN: "threw a chain",
	SimEvent.Kind.SPIN: "spun",
	SimEvent.Kind.GUARD: "raised its guard",
	SimEvent.Kind.PARRY: "parried a hit",
	SimEvent.Kind.QUAKE: "shook the ground",
}
const MAX_EVENTS := 50
const MAX_ERRORS := 20
## A longer message is cut.
const MAX_MESSAGE := 200

## What the events that name only who did it.
const ALONE: Dictionary[SimEvent.Kind, String] = {
	SimEvent.Kind.DEATH: "died",
	SimEvent.Kind.BLOW: "struck all around",
	SimEvent.Kind.QUICK: "used the quick ability",
	SimEvent.Kind.FULL: "filled a skill",
	SimEvent.Kind.STUN: "ran into a wall and is stunned",
	SimEvent.Kind.BURST: "shot what burst",
	SimEvent.Kind.SNARE: "threw a snare",
	SimEvent.Kind.VOLLEY: "shot a fan of arrows",
	SimEvent.Kind.LEAP: "leapt back shooting",
	SimEvent.Kind.RAIN: "called a rain of arrows",
}

## The tick an error that arrives now belongs to.
var tick := 0

var _events := PackedStringArray()
## Each with `tick`, `text` and `count`.
var _errors: Array[Dictionary] = []
var _error_count := 0
## The engine reports errors from any of its threads.
var _lock := Mutex.new()


func add_tick(of_tick: int, events: Array[SimEvent], ignored: Array[Dictionary]) -> void:
	for event: SimEvent in events:
		_add_event(of_tick, _event_text(event))
	for each: Dictionary in ignored:
		_add_event(of_tick, _ignored_text(each["command"], each["reason"]))


## `level` is "warning" or a kind of error. `source` is where in the game it was raised: it is
## added as it is, after the message is made private and cut. A line equal to the one before only
## counts.
func add_error(level: String, message: String, source: String = "") -> void:
	var text := "%s: %s%s" % [level, PrivateText.hide(message).left(MAX_MESSAGE), source]
	_lock.lock()
	if level != "warning":
		_error_count += 1
	if not _errors.is_empty() and _errors[-1]["text"] == text:
		_errors[-1]["count"] += 1
		_errors[-1]["tick"] = tick
	else:
		_errors.append({"tick": tick, "text": text, "count": 1})
		if _errors.size() > MAX_ERRORS:
			_errors.pop_front()
	_lock.unlock()


func events() -> PackedStringArray:
	return _events.duplicate()


## A repeated message has the tick of its last time.
func errors() -> PackedStringArray:
	var lines := PackedStringArray()
	_lock.lock()
	for each: Dictionary in _errors:
		var times := " (x%d)" % each["count"] if each["count"] > 1 else ""
		lines.append("tick %d: %s%s" % [each["tick"], each["text"], times])
	_lock.unlock()
	return lines


## All the errors of the run, also the ones no longer listed. Warnings do not count.
func error_count() -> int:
	return _error_count


func clear() -> void:
	_lock.lock()
	_events.clear()
	_errors.clear()
	_error_count = 0
	tick = 0
	_lock.unlock()


func _add_event(of_tick: int, text: String) -> void:
	_events.append("tick %d: %s" % [of_tick, text])
	if _events.size() > MAX_EVENTS:
		_events.remove_at(0)


static func _event_text(event: SimEvent) -> String:
	if ALONE.has(event.kind):
		return "actor %d %s" % [event.actor, ALONE[event.kind]]
	if event.kind == SimEvent.Kind.REACTION:
		var what := [event.actor, event.reaction.effect_name(), event.target]
		return "actor %d set off %s on actor %d" % what
	var pair: Dictionary[SimEvent.Kind, String] = {
		SimEvent.Kind.PREPARE: "actor %d prepares to hit or heal actor %d",
		SimEvent.Kind.SWAP: "actor %d traded places with actor %d",
		SimEvent.Kind.FIND: "actor %d found item %d",
		SimEvent.Kind.SWING: "actor %d swung at actor %d",
		SimEvent.Kind.YANK: "actor %d pulled or pushed actor %d",
	}
	if pair.has(event.kind):
		return pair[event.kind] % [event.actor, event.target]
	if event.kind == SimEvent.Kind.HEAL:
		return "actor %d healed actor %d by %d" % [event.actor, event.target, event.healing]
	return "actor %d hit actor %d for %d" % [event.actor, event.target, event.damage]


static func _ignored_text(command: SimCommand, reason: String) -> String:
	var data := CommandData.write(command)
	var whose := " of actor %d" % data["actor"] if data.has("actor") else ""
	# The key after `actor` names the command.
	return "ignored %s%s: %s" % [data.keys()[-1], whose, reason]
