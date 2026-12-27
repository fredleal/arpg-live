class_name CommandData
extends RefCounted
## One command as plain data, in both directions, without its tick. The format is in
## `docs/scenarios.md`.

const KINDS: Array[String] = [
	"move",
	"attack",
	"take",
	"open",
	"dash",
	"invincible",
	"heal",
	"kill",
	"teleport",
	"add",
	"drink",
	"blow",
	"choose",
	"quick",
	"heavy",
	"use",
	"skill"
]
## The commands that are written as `true`.
const FLAGS: Dictionary[SimCommand.Kind, String] = {
	SimCommand.Kind.HEAL: "heal",
	SimCommand.Kind.KILL: "kill",
	SimCommand.Kind.DRINK: "drink",
}


## Returns null when `data` does not say which command it is.
static func read(data: Dictionary, where: String, check: DataCheck) -> SimCommand:
	var found := KINDS.filter(func(each: String) -> bool: return data.has(each))
	if found.size() != 1:
		check.fail(where, "needs exactly one of '%s'" % "', '".join(KINDS))
		return null
	var kind: String = found[0]
	if data.has("at") and kind not in ["use", "skill"]:
		check.fail(where, "only 'use' and 'skill' have an 'at'")
	if data.has("actor") == (kind == "add"):
		check.fail(where, "every command but 'add' needs an 'actor'")
		return null
	if kind == "add":
		return _read_add(data["add"], where, check)
	return _read_order(kind, data, where, check)


static func write(command: SimCommand) -> Dictionary:
	if command.kind == SimCommand.Kind.ADD_ACTOR:
		return {"add": ActorData.write(command.stats, command.point, command.prey)}
	var data := {"actor": command.actor}
	var point := [command.point.x, command.point.y]
	match command.kind:
		_ when FLAGS.has(command.kind):
			data[FLAGS[command.kind]] = true
		SimCommand.Kind.USE, SimCommand.Kind.SKILL:
			_write_use(command, data)
		SimCommand.Kind.CHOOSE:
			data["choose"] = command.target
		SimCommand.Kind.INVINCIBLE:
			data["invincible"] = command.on
		SimCommand.Kind.TELEPORT:
			data["teleport"] = point
		SimCommand.Kind.ORDER when command.order == SimActor.Order.ATTACK:
			data["attack"] = command.target
		SimCommand.Kind.ORDER when command.order == SimActor.Order.TAKE:
			data["take"] = command.target
		SimCommand.Kind.ORDER when command.order == SimActor.Order.OPEN:
			data["open"] = command.target
		SimCommand.Kind.ORDER:
			data["move"] = point
	return data


## The dash, blow, quick ability and charged attack have keys of their own, a skill of the bar is
## its slot, and any other is named.
static func _write_use(command: SimCommand, data: Dictionary) -> void:
	var point := [command.point.x, command.point.y]
	if CommandRules.MISSING.has(command.skill):
		data[command.skill] = point if command.aimed else true
		return
	if command.kind == SimCommand.Kind.SKILL:
		data["skill"] = command.target
	else:
		data["use"] = command.skill
	if command.aimed:
		data["at"] = point


static func _read_use(actor: int, data: Dictionary, where: String, check: DataCheck) -> SimCommand:
	var skill := str(data["use"])
	if AbilityBook.find(skill) == null:
		check.fail(where, "no ability is named '%s'" % skill)
	if not data.has("at"):
		return SimCommand.use(actor, skill)
	return SimCommand.use_at(actor, skill, check.point(data, "at", where))


static func _read_skill(
	actor: int, data: Dictionary, where: String, check: DataCheck
) -> SimCommand:
	var slot := check.integer(data, "skill", where)
	var at := check.point(data, "at", where) if data.has("at") else Vector2.INF
	return SimCommand.skill_at(actor, slot, at)


static func _read_order(
	kind: String, data: Dictionary, where: String, check: DataCheck
) -> SimCommand:
	var actor := check.integer(data, "actor", where)
	match kind:
		"move":
			return SimCommand.move(actor, check.point(data, kind, where))
		"attack", "take", "open", "choose":
			var make: Callable = {
				"attack": SimCommand.attack,
				"take": SimCommand.take,
				"open": SimCommand.open,
				"choose": SimCommand.choose,
			}[kind]
			return make.call(actor, check.integer(data, kind, where))
		"dash", "teleport":
			return _read_pointed(kind, actor, data, where, check)
		"use", "skill":
			var read := _read_use if kind == "use" else _read_skill
			return read.call(actor, data, where, check)
		"invincible":
			return SimCommand.invincible(actor, check.boolean(data, kind, where))
	return _read_flag(kind, actor, data, where, check)


## The commands written as `true`, and those that may have an aim.
static func _read_flag(
	kind: String, actor: int, data: Dictionary, where: String, check: DataCheck
) -> SimCommand:
	if kind in ["blow", "heavy"] and data[kind] is Array:
		var make: Callable = SimCommand.cast if kind == "blow" else SimCommand.let_go
		return make.call(actor, check.point(data, kind, where))
	if not (data[kind] is bool and data[kind]):
		check.fail(where, "'%s' must be true" % kind)
	var plain := {
		"heal": SimCommand.heal,
		"kill": SimCommand.kill,
		"drink": SimCommand.drink,
		"blow": SimCommand.blow,
		"quick": SimCommand.quick,
		"heavy": SimCommand.heavy,
	}
	return plain[kind].call(actor)


## The commands that carry a point: a place to teleport to, or the direction of a dash.
static func _read_pointed(
	kind: String, actor: int, data: Dictionary, where: String, check: DataCheck
) -> SimCommand:
	var point := check.point(data, kind, where)
	return SimCommand.dash(actor, point) if kind == "dash" else SimCommand.teleport(actor, point)


static func _read_add(value: Variant, where: String, check: DataCheck) -> SimCommand:
	# No `room`: an added actor goes anywhere.
	var optional := ActorData.OPTIONAL_KEYS.filter(func(key: String) -> bool: return key != "room")
	var data := check.object(value, where + " add", ActorData.KEYS, optional)
	var prey := check.integer(data, "hunts", where) if data.has("hunts") else 0
	var stats := ActorData.read_stats(data, where, check)
	return SimCommand.add_actor(stats, check.point(data, "position", where), prey)
