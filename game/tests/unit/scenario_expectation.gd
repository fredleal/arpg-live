class_name ScenarioExpectation
extends RefCounted
## What a scenario expects after one tick: the state of an actor, or the events of that tick.

## Meters.
const TOLERANCE := 0.001

var tick: int

var _data: Dictionary
var _actor: int
var _position: Vector2
var _health: int
var _events: Array[Dictionary] = []


static func read(value: Variant, where: String, check: DataCheck) -> ScenarioExpectation:
	var expectation := ScenarioExpectation.new()
	var optional := ["actor", "position", "health", "order", "events"]
	var data := check.object(value, where, ["tick"], optional)
	expectation._data = data
	expectation.tick = check.integer(data, "tick", where)
	if data.has("events"):
		if data.keys().size() > 2:
			check.fail(where, "has 'events' or an actor, not both")
		for event: Variant in check.list(data, "events", where):
			expectation._events.append(_read_event(event, where, check))
	else:
		expectation._read_actor(where, check)
	return expectation


## Empty when the simulation is as expected.
func differences(simulation: Simulation) -> PackedStringArray:
	if _data.has("events"):
		return _event_differences(simulation)
	var actor := simulation.actor(_actor)
	if actor == null:
		return ["there is no actor %d" % _actor]
	var found := PackedStringArray()
	var message := "actor %d %s: expected %s, got %s"
	if _data.has("position") and actor.position.distance_to(_position) > TOLERANCE:
		found.append(message % [_actor, "position", _position, actor.position])
	if _data.has("health") and actor.health.current != _health:
		found.append(message % [_actor, "health", _health, actor.health.current])
	var order: String = SimActor.Order.find_key(actor.order).to_lower()
	if _data.has("order") and order != _data["order"]:
		found.append(message % [_actor, "order", _data["order"], order])
	return found


func _read_actor(where: String, check: DataCheck) -> void:
	if not _data.has("actor"):
		check.fail(where, "missing 'actor' or 'events'")
	elif not (_data.has("position") or _data.has("health") or _data.has("order")):
		check.fail(where, "checks nothing")
	_actor = check.integer(_data, "actor", where)
	_position = check.point(_data, "position", where)
	_health = check.integer(_data, "health", where)
	var orders := SimActor.Order.keys().map(func(each: String) -> String: return each.to_lower())
	if _data.has("order") and not _data["order"] in orders:
		check.fail(where, "'order' must be one of %s" % ", ".join(orders))


## This and `_event_differences` build the keys in the same order, so that the texts compare.
static func _read_event(value: Variant, where: String, check: DataCheck) -> Dictionary:
	var is_hit: bool = value is Dictionary and str(value.get("kind")) == "hit"
	var is_prepare: bool = value is Dictionary and str(value.get("kind")) == "prepare"
	var required := ["kind", "actor"]
	if is_hit:
		required += ["target", "damage"]
	elif is_prepare:
		required += ["target"]
	var data := check.object(value, where + " event", required)
	var event := {"kind": str(data.get("kind")), "actor": check.integer(data, "actor", where)}
	if is_hit or is_prepare:
		event["target"] = check.integer(data, "target", where)
	if is_hit:
		event["damage"] = check.integer(data, "damage", where)
	elif not is_prepare and event["kind"] != "death":
		check.fail(where, "'kind' must be 'hit', 'death' or 'prepare'")
	return event


func _event_differences(simulation: Simulation) -> PackedStringArray:
	var happened: Array[Dictionary] = []
	for event: SimEvent in simulation.events:
		if event.kind == SimEvent.Kind.DEATH:
			happened.append({"kind": "death", "actor": event.actor})
			continue
		var kind := "hit" if event.kind == SimEvent.Kind.HIT else "prepare"
		var told := {"kind": kind, "actor": event.actor, "target": event.target}
		if event.kind == SimEvent.Kind.HIT:
			told["damage"] = event.damage
		happened.append(told)
	if str(happened) == str(_events):
		return []
	return ["events: expected %s, got %s" % [_events, happened]]
