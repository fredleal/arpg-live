class_name QuakeSkill
extends CommandAbility
## The earthquake: a hit on every enemy around that fills with defeated enemies. Weak ones are
## thrown away, the others are stunned.

## Its name in commands and in data.
@export var title: String
## Its `push_health` tells who is weak.
@export var attack: AttackStats
## Defeated enemies that fill it.
@export var kills: int
@export var stun: SkillStun


func command_name() -> String:
	return title


func kills_to_fill() -> int:
	return kills


func why_ignored(simulation: Simulation, user: SimActor, command: SimCommand) -> String:
	if lacks_charge(simulation, user):
		return CommandRules.SKILL_NOT_READY
	return super(simulation, user, command)


## The weak ones are thrown before the hit, so that they also fall where they land. The yanks
## are told after the hits, which were measured from where the targets stood.
func use(simulation: Simulation, user: SimActor, _command: SimCommand) -> void:
	spend(simulation, user)
	simulation.events.append(SimEvent.new(SimEvent.Kind.QUAKE, user.id))
	var reach := user.reach(attack)
	var targets := BlowRules.enemies_near(simulation, user, user.position, reach)
	var thrown := _throw(simulation, user, targets)
	BlowRules.finish_on(simulation, user, attack, targets)
	for each: SimActor in thrown:
		ChainRules.yanked(simulation, user, each)
	for each: SimActor in targets:
		var dashes := each.is_dashing(simulation.tick_count)
		if not (dashes or each.health.is_dead()) and each.stats.max_health > attack.push_health:
			StunRules.stun(simulation, each, stun)


## Pushes the weak and returns those that moved.
func _throw(simulation: Simulation, user: SimActor, targets: Array[SimActor]) -> Array[SimActor]:
	var moved: Array[SimActor] = []
	for each: SimActor in targets:
		var before := each.position
		QuickRules.push_weak(simulation, user, each, attack)
		if each.position != before:
			moved.append(each)
	return moved
