class_name CommandData
extends RefCounted
## One command as plain data, in both directions, without its tick. The format is in
## `docs/scenarios.md`.

const KINDS: Array[String] = [
	"move", "attack", "take", "open", "invincible", "heal", "kill", "teleport", "add", "drink"
]


## Returns null when `data` does not say which command it is.
static func read(data: Dictionary, where: String, check: DataCheck) -> SimCommand:
	var found := KINDS.filter(func(each: String) -> bool: return data.has(each))
	if found.size() != 1:
		check.fail(where, "needs exactly one of '%s'" % "', '".join(KINDS))
		return null
	var kind: String = found[0]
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
		SimCommand.Kind.DRINK:
			data["drink"] = true
		SimCommand.Kind.INVINCIBLE:
			data["invincible"] = command.on
		SimCommand.Kind.HEAL:
			data["heal"] = true
		SimCommand.Kind.KILL:
			data["kill"] = true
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


static func _read_order(
	kind: String, data: Dictionary, where: String, check: DataCheck
) -> SimCommand:
	var actor := check.integer(data, "actor", where)
	match kind:
		"move":
			return SimCommand.move(actor, check.point(data, kind, where))
		"attack":
			return SimCommand.attack(actor, check.integer(data, kind, where))
		"take", "open":
			var make := SimCommand.take if kind == "take" else SimCommand.open
			return make.call(actor, check.integer(data, kind, where))
		"teleport":
			return SimCommand.teleport(actor, check.point(data, kind, where))
		"invincible":
			return SimCommand.invincible(actor, check.boolean(data, kind, where))
	if not (data[kind] is bool and data[kind]):
		check.fail(where, "'%s' must be true" % kind)
	var plain := {"heal": SimCommand.heal, "kill": SimCommand.kill, "drink": SimCommand.drink}
	return plain[kind].call(actor)


static func _read_add(value: Variant, where: String, check: DataCheck) -> SimCommand:
	# No `room`: an added actor goes anywhere.
	var optional := ActorData.OPTIONAL_KEYS.filter(func(key: String) -> bool: return key != "room")
	var data := check.object(value, where + " add", ActorData.KEYS, optional)
	var prey := check.integer(data, "hunts", where) if data.has("hunts") else 0
	var stats := ActorData.read_stats(data, where, check)
	return SimCommand.add_actor(stats, check.point(data, "position", where), prey)
