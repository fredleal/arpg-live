class_name SpinSkill
extends CommandAbility
## The second skill of the warrior (ADR 0064): it hits everybody around several times while its
## user may walk, and the last time throws the weak back.

## Damage of each hit, how far around, the cooldown, and how far whom it throws back.
@export var attack: AttackStats
@export var hits: int
## Ticks from one hit to the next.
@export var every_ticks: int


func command_name() -> String:
	return "spin"


func full_wait(user: SimActor) -> int:
	return user.cooldown_of(attack)


func why_ignored(simulation: Simulation, user: SimActor, command: SimCommand) -> String:
	if is_busy(simulation, user):
		return CommandRules.SKILL_NOT_READY
	return super(simulation, user, command)


## It gives up the attack it was preparing. The order stays.
func use(simulation: Simulation, user: SimActor, _command: SimCommand) -> void:
	user.ready_at[command_name()] = simulation.tick_count + full_wait(user)
	user.preparing = 0
	user.spin_start = simulation.tick_count


func goes_on(simulation: Simulation, user: SimActor) -> bool:
	if user.spin_start == 0:
		return false
	if user.order == SimActor.Order.MOVE:
		Walking.follow(simulation, user)
		user.stay_in_room()
	var age := simulation.tick_count - user.spin_start
	var last := every_ticks * (hits - 1)
	if age <= last and age % every_ticks == 0:
		_hit(simulation, user, floori(float(age) / every_ticks) + 1)
	if age >= last:
		user.spin_start = 0
	return true


func hash_lines(simulation: Simulation, user: SimActor) -> String:
	var lines := super(simulation, user)
	if user.spin_start != 0:
		lines += "spin %d %d\n" % [user.id, user.spin_start]
	return lines


## The event has the number of the hit, from 1, as its amount.
func _hit(simulation: Simulation, user: SimActor, number: int) -> void:
	simulation.events.append(SimEvent.new(SimEvent.Kind.SPIN, user.id, 0, number))
	var targets := BlowRules.enemies_near(simulation, user, user.position, user.reach(attack))
	BlowRules.finish_on(simulation, user, attack, targets)
	if number < hits:
		return
	for target: SimActor in targets:
		var before := target.position
		if target.stats.max_health <= attack.push_health:
			QuickRules.push_away(simulation, user, target, attack.push)
		if target.position != before:
			ChainRules.yanked(simulation, user, target)
