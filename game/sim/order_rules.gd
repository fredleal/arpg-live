class_name OrderRules
extends RefCounted
## How an obeyed command takes effect, once `CommandRules` has said yes, and how an order goes on.


static func obey(simulation: Simulation, command: SimCommand) -> void:
	match command.kind:
		SimCommand.Kind.ORDER:
			_give(simulation, command)
		SimCommand.Kind.USE, SimCommand.Kind.SKILL:
			var user := simulation.actor(command.actor)
			# Any other ability, such as a dash, gives up a charged attack.
			if command.skill != "heavy":
				user.held_since = 0
			Item.skill_of(user, user.stats.used_by(command)).use(simulation, user, command)
		_:
			DeveloperCommands.apply(simulation, command)


## One tick of the order of an actor.
static func follow(simulation: Simulation, each: SimActor) -> void:
	if each.order == SimActor.Order.MOVE:
		Walking.follow(simulation, each)
	elif each.order == SimActor.Order.ATTACK:
		_fight(simulation, each, simulation.actor(each.order_target))
	elif each.order == SimActor.Order.TAKE:
		Loot.take(simulation, each)
	elif each.order == SimActor.Order.OPEN:
		ChestRules.open(simulation, each)


static func _give(simulation: Simulation, command: SimCommand) -> void:
	var subject := simulation.actor(command.actor)
	if command.order == SimActor.Order.ATTACK and StrideRules.strides(subject):
		subject.chosen = command.target
		if StrideRules.only_chooses(simulation, subject, simulation.actor(command.target)):
			return
	if command.order == SimActor.Order.MOVE:
		subject.order_point = Walking.destination(simulation, subject, command.point)
	else:
		subject.order_target = command.target
	if command.order != SimActor.Order.ATTACK:
		subject.turn = 0
	subject.order = command.order


static func _fight(simulation: Simulation, attacker: SimActor, target: SimActor) -> void:
	if not AttackRules.can_hit(simulation, attacker, target):
		Walking.step(simulation, attacker, target.position)
	if not AttackRules.can_hit(simulation, attacker, target):
		return
	var last := attacker.last_attack_tick
	if not AttackRules.is_cooldown_over(last, simulation.tick_count, attacker.cooldown()):
		return
	if attacker.attack.prepare_ticks > 0:
		if not simulation.is_on_beat():
			return
		PrepareRules.begin(simulation, attacker, target)
		return
	StrikeRules.strike(simulation, attacker, target)
