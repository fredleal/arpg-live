class_name SimCommand
extends RefCounted
## Plain data that changes one tick: a new order for an actor, a dash, a drink, a blow or a quick
## ability, which leave the order as it is, the choice of a power-up, or a developer command,
## which only a simulation that allows them obeys.
enum Kind { ORDER, INVINCIBLE, HEAL, KILL, TELEPORT, ADD_ACTOR, DASH, DRINK, BLOW, CHOOSE, QUICK }

var kind := Kind.ORDER
## Who the command is about. 0 for `ADD_ACTOR`.
var actor: int
var order: SimActor.Order
## Destination of a move or a teleport, the direction of a dash, or the aim of a spell.
var point: Vector2
## The id the order is about, or the card of a choice.
var target: int
## Only for `INVINCIBLE`: on or off.
var on: bool
## Only for `BLOW`: whether `point` is an aim.
var aimed: bool
## Only for `ADD_ACTOR`: the new actor's numbers, and the id it hunts, or 0.
var stats: ActorStats
var prey: int


static func move(actor_id: int, to: Vector2) -> SimCommand:
	var command := SimCommand.new()
	command.actor = actor_id
	command.order = SimActor.Order.MOVE
	command.point = to
	return command


static func attack(actor_id: int, target_id: int) -> SimCommand:
	var command := SimCommand.new()
	command.actor = actor_id
	command.order = SimActor.Order.ATTACK
	command.target = target_id
	return command


static func take(actor_id: int, item_id: int) -> SimCommand:
	var command := SimCommand.new()
	command.actor = actor_id
	command.order = SimActor.Order.TAKE
	command.target = item_id
	return command


static func dash(actor_id: int, way: Vector2) -> SimCommand:
	var command := SimCommand.new()
	command.kind = Kind.DASH
	command.actor = actor_id
	command.point = way
	return command


static func blow(actor_id: int) -> SimCommand:
	var command := SimCommand.new()
	command.kind = Kind.BLOW
	command.actor = actor_id
	return command


## A blow at an aim, which only a spell has (`SpellRules`).
static func cast(actor_id: int, at: Vector2) -> SimCommand:
	var command := blow(actor_id)
	command.point = at
	command.aimed = true
	return command


static func quick(actor_id: int) -> SimCommand:
	var command := SimCommand.new()
	command.kind = Kind.QUICK
	command.actor = actor_id
	return command


static func choose(actor_id: int, card: int) -> SimCommand:
	var command := SimCommand.new()
	command.kind = Kind.CHOOSE
	command.actor = actor_id
	command.target = card
	return command


static func open(actor_id: int, chest_id: int) -> SimCommand:
	var command := SimCommand.new()
	command.actor = actor_id
	command.order = SimActor.Order.OPEN
	command.target = chest_id
	return command


static func drink(actor_id: int) -> SimCommand:
	var command := SimCommand.new()
	command.kind = Kind.DRINK
	command.actor = actor_id
	return command


static func invincible(actor_id: int, turned_on: bool) -> SimCommand:
	var command := _developer(Kind.INVINCIBLE, actor_id)
	command.on = turned_on
	return command


static func heal(actor_id: int) -> SimCommand:
	return _developer(Kind.HEAL, actor_id)


static func kill(actor_id: int) -> SimCommand:
	return _developer(Kind.KILL, actor_id)


static func teleport(actor_id: int, to: Vector2) -> SimCommand:
	var command := _developer(Kind.TELEPORT, actor_id)
	command.point = to
	return command


static func add_actor(actor_stats: ActorStats, at: Vector2, hunted: int = 0) -> SimCommand:
	var command := _developer(Kind.ADD_ACTOR, 0)
	command.stats = actor_stats
	command.point = at
	command.prey = hunted
	return command


static func _developer(command_kind: Kind, actor_id: int) -> SimCommand:
	var command := SimCommand.new()
	command.kind = command_kind
	command.actor = actor_id
	return command
