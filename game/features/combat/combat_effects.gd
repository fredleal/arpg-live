class_name CombatEffects
extends Node3D
## Shows a fight: the arrows in the air, the arc of a swing, how much each hit took and each heal
## gave, a short shake after a strong hit, and a freeze of the picture after a hit on a group. A
## body without movements of its own disappears when its actor dies. It only draws: the flash of
## whoever is hit is in `BodyFlash`, marks and reactions of the elements are in `ElementSigns` and
## `ReactionBursts`.

## The hero is the first actor of every run.
const HERO_ID := 1
## A hit is strong when it takes this share of the full health of the hero, whoever is hit.
const STRONG_SHARE := 0.2

var numbers := DamageNumbers.new()
var shake := HitShake.new()
var freeze := HitFreeze.new()
var arcs := ArcView.new()
var signs := ElementSigns.new()
var bursts := ReactionBursts.new()
var magic := MagicView.new()
var heavy := HeavyView.new()
var skills := SkillLooks.new()
var warrior := WarriorView.new()
var mage := MageView.new()
var archer := ArcherMarks.new()

var _world: World
## Opening a situation or a new fight replaces the run of the world.
var _run: Simulation
var _bodies: Dictionary[int, Node3D] = {}


func _ready() -> void:
	add_child(signs)
	add_child(bursts)
	add_child(numbers)
	add_child(shake)
	add_child(freeze)
	add_child(arcs)
	add_child(magic)
	add_child(heavy)
	add_child(skills)
	add_child(warrior)
	add_child(mage)
	add_child(archer)


func _process(_delta: float) -> void:
	if _world:
		_forget_old_run()


func follow(world: World) -> void:
	_world = world
	_run = world.simulation
	numbers.world = world
	shake.world = world
	arcs.world = world
	signs.world = world
	bursts.follow(world)
	magic.world = world
	heavy.world = world
	skills.world = world
	_world.ticked.connect(skills.show_events)
	warrior.world = world
	_world.ticked.connect(warrior.show_events)
	mage.world = world
	_world.ticked.connect(mage.show_events)
	archer.world = world
	_world.ticked.connect(heavy.show_events)
	_world.ticked.connect(archer.show_events)
	_world.ticked.connect(magic.show_events)
	_world.ticked.connect(_show_events)
	var arrows := ArrowsView.new()
	arrows.world = world
	add_child(arrows)


## `body` is what draws this actor.
func track(actor_id: int, body: Node3D) -> void:
	_bodies[actor_id] = body


func _show_events(events: Array[SimEvent]) -> void:
	_forget_old_run()
	# What one actor loses in one tick is one number: in a group, many can hit it at once.
	var lost: Dictionary[int, int] = {}
	for event: SimEvent in events:
		if event.kind == SimEvent.Kind.HIT and event.damage > 0:
			lost[event.target] = lost.get(event.target, 0) + event.damage
		elif event.kind == SimEvent.Kind.SWING:
			arcs.show_swing(event)
		elif event.kind == SimEvent.Kind.QUICK:
			arcs.show_quick(event)
		elif event.kind == SimEvent.Kind.HEAL:
			numbers.add_heal(_run.actor(event.target).position, event.healing)
		elif event.kind == SimEvent.Kind.DEATH and _bodies.has(event.actor):
			_bodies[event.actor].hide()
	for id in lost:
		_show_loss(id, lost[id])
	_weigh(GroupHit.data_for(events, HERO_ID))


func _weigh(group: GroupHitData) -> void:
	if group == null or not ShakeChoice.is_on(shake.choice_path):
		return
	shake.start(group.shake_meters)
	freeze.start(group.freeze_seconds)


func _show_loss(actor_id: int, amount: int) -> void:
	var strong := amount >= _run.actor(HERO_ID).health.maximum * STRONG_SHARE
	numbers.add(_run.actor(actor_id).position, amount, actor_id == HERO_ID, strong)
	if strong:
		shake.start()


func _forget_old_run() -> void:
	if _run != _world.simulation:
		_run = _world.simulation
		numbers.clear()
		shake.stop()
		freeze.stop()
		arcs.clear()
		magic.clear()
		heavy.clear()
		skills.clear()
		warrior.clear()
		mage.clear()
		archer.clear()
