class_name ScenarioExpectation
extends RefCounted
## What a scenario expects after one tick: the state of an actor, the events of that tick, or who
## won.

## Meters.
const TOLERANCE := 0.001
## What an actor expectation can check.
const CHECKS: Array[String] = ["position", "health", "order", "max_health", "wears", "potions"]
## What an expectation can have besides its tick.
const OPTIONAL_KEYS: Array[String] = [
	"actor",
	"position",
	"health",
	"order",
	"events",
	"outcome",
	"max_health",
	"wears",
	"floor",
	"potions",
	"living"
]
## In the order of `Outcome.Result`.
const OUTCOMES: Array[String] = ["ongoing", "won", "lost"]
## What the events with an amount call it.
const AMOUNTS: Dictionary[String, String] = {"hit": "damage", "heal": "healing"}
## The hero of an `outcome`.
const HERO := 1

var tick: int

var _data: Dictionary
var _actor: int
var _position: Vector2
var _health: int
var _events: Array[Dictionary] = []
var _max_health: int


static func read(value: Variant, where: String, check: DataCheck) -> ScenarioExpectation:
	var expectation := ScenarioExpectation.new()
	var data := check.object(value, where, ["tick"], OPTIONAL_KEYS)
	expectation._data = data
	expectation.tick = check.integer(data, "tick", where)
	if data.has("events"):
		if data.keys().size() > 2:
			check.fail(where, "has 'events' or an actor, not both")
		for event: Variant in check.list(data, "events", where):
			expectation._events.append(_read_event(event, where, check))
	elif data.has("floor"):
		if data.keys().size() > 2:
			check.fail(where, "has 'floor' or an actor, not both")
		ScenarioFloor.check_list(data, where, check)
	elif data.has("living"):
		if data.keys().size() > 2:
			check.fail(where, "has 'living' or an actor, not both")
		check.integer(data, "living", where)
	elif data.has("outcome"):
		expectation._read_outcome(where, check)
	else:
		expectation._read_actor(where, check)
	return expectation


## Empty when the simulation is as expected.
func differences(simulation: Simulation) -> PackedStringArray:
	if _data.has("events"):
		return _event_differences(simulation)
	if _data.has("floor") or _data.has("living"):
		return _run_differences(simulation)
	if _data.has("outcome"):
		return _outcome_differences(simulation)
	var actor := simulation.actor(_actor)
	if actor == null:
		return ["there is no actor %d" % _actor]
	var found := PackedStringArray()
	var message := "actor %d %s: expected %s, got %s"
	if _data.has("position") and actor.position.distance_to(_position) > TOLERANCE:
		found.append(message % [_actor, "position", _position, actor.position])
	if _data.has("health") and actor.health.current != _health:
		found.append(message % [_actor, "health", _health, actor.health.current])
	var order := SimActor.order_name(actor.order)
	if _data.has("order") and order != _data["order"]:
		found.append(message % [_actor, "order", _data["order"], order])
	found.append_array(_gear_differences(actor))
	return found


## What is expected of the whole run rather than of one actor: its items on the floor, or how many
## have not died.
func _run_differences(simulation: Simulation) -> PackedStringArray:
	if _data.has("floor"):
		return ScenarioFloor.differences(_data["floor"], simulation)
	var living := simulation.near.living.size()
	if living == int(_data["living"]):
		return []
	return ["living: expected %d, got %d" % [_data["living"], living]]


## What it has besides its position, health and order.
func _gear_differences(actor: SimActor) -> PackedStringArray:
	var found := PackedStringArray()
	var message := "actor %d %s: expected %s, got %s"
	if _data.has("max_health") and actor.health.maximum != _max_health:
		found.append(message % [_actor, "max_health", _max_health, actor.health.maximum])
	var titles := actor.worn_items().map(func(item: Item) -> String: return item.title)
	if _data.has("wears") and str(titles) != str(Array(_data["wears"])):
		found.append(message % [_actor, "wears", _data["wears"], titles])
	if _data.has("potions") and actor.potions != _data["potions"]:
		found.append(message % [_actor, "potions", _data["potions"], actor.potions])
	return found


func _read_actor(where: String, check: DataCheck) -> void:
	if not _data.has("actor"):
		check.fail(where, "missing 'actor' or 'events'")
	elif not _data.keys().any(func(key: String) -> bool: return key in CHECKS):
		check.fail(where, "checks nothing")
	_actor = check.integer(_data, "actor", where)
	_position = check.point(_data, "position", where)
	_health = check.integer(_data, "health", where)
	_max_health = check.integer(_data, "max_health", where)
	check.list(_data, "wears", where)
	var orders := SimActor.Order.keys().map(func(each: String) -> String: return each.to_lower())
	if _data.has("order") and not _data["order"] in orders:
		check.fail(where, "'order' must be one of %s" % ", ".join(orders))


func _read_outcome(where: String, check: DataCheck) -> void:
	if _data.keys().size() > 2:
		check.fail(where, "has 'outcome' or an actor, not both")
	if not _data["outcome"] in OUTCOMES:
		check.fail(where, "'outcome' must be one of %s" % ", ".join(OUTCOMES))


func _outcome_differences(simulation: Simulation) -> PackedStringArray:
	if simulation.actor(HERO) == null:
		return ["there is no actor %d" % HERO]
	var got := OUTCOMES[Outcome.of(simulation, HERO)]
	if got == _data["outcome"]:
		return []
	return ["outcome: expected %s, got %s" % [_data["outcome"], got]]


## This and `_event_differences` build the keys in the same order, so that the texts compare.
static func _read_event(value: Variant, where: String, check: DataCheck) -> Dictionary:
	var kind: String = str(value.get("kind")) if value is Dictionary else ""
	if kind == "reaction":
		return _read_reaction(value, where, check)
	var amount: String = AMOUNTS.get(kind, "")
	# A preparation, a swap and a find name a target and no amount.
	var has_target := amount != "" or kind in ["prepare", "swap", "find"]
	var required := ["kind", "actor"]
	if has_target:
		required += ["target"]
	if amount != "":
		required += [amount]
	var data := check.object(value, where + " event", required)
	var event := {"kind": str(data.get("kind")), "actor": check.integer(data, "actor", where)}
	if has_target:
		event["target"] = check.integer(data, "target", where)
	if amount != "":
		event[amount] = check.integer(data, amount, where)
	elif not has_target and event["kind"] not in ["death", "stun", "blow"]:
		var kinds := "'hit', 'heal', 'death', 'prepare', 'swap', 'find', 'stun' or 'blow'"
		check.fail(where, "'kind' must be " + kinds)
	return event


static func _read_reaction(value: Dictionary, where: String, check: DataCheck) -> Dictionary:
	var keys := ["kind", "actor", "target", "reaction"]
	var data := check.object(value, where + " event", keys)
	var event := {"kind": "reaction", "actor": check.integer(data, "actor", where)}
	event["target"] = check.integer(data, "target", where)
	event["reaction"] = str(data.get("reaction"))
	return event


func _event_differences(simulation: Simulation) -> PackedStringArray:
	var happened: Array[Dictionary] = []
	for event: SimEvent in simulation.events:
		var kind := str(SimEvent.Kind.find_key(event.kind)).to_lower()
		if event.kind in [SimEvent.Kind.DEATH, SimEvent.Kind.STUN, SimEvent.Kind.BLOW]:
			happened.append({"kind": kind, "actor": event.actor})
			continue
		var told := {"kind": kind, "actor": event.actor, "target": event.target}
		if event.kind == SimEvent.Kind.HIT:
			told["damage"] = event.damage
		elif event.kind == SimEvent.Kind.HEAL:
			told["healing"] = event.healing
		elif event.kind == SimEvent.Kind.REACTION:
			told["reaction"] = event.reaction.effect_name()
		happened.append(told)
	if str(happened) == str(_events):
		return []
	return ["events: expected %s, got %s" % [_events, happened]]
