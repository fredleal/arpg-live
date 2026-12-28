class_name BodyPose
extends Node3D
## Moves the shapes of one body as its actor walks, attacks, is hit and dies. It reads the state
## and the events of the simulation and counts in ticks, so it keeps the speed of the world and
## stands still with it. The shapes are its children; those of `LIMBS` also turn on their own.

## Any of them can be missing. Each hangs from its joint, which is the origin of its shapes.
const LIMBS: Dictionary[String, BodyMoves.Limb] = {
	"ArmLeft": BodyMoves.Limb.ARM_LEFT,
	"ArmRight": BodyMoves.Limb.ARM_RIGHT,
	"LegLeft": BodyMoves.Limb.LEG_LEFT,
	"LegRight": BodyMoves.Limb.LEG_RIGHT,
}
## Down the screen and to the left, so that a new body shows its face and its side.
const FIRST_LOOK := Vector2.DOWN
## How far a body can turn in one tick.
const TURN := PI / 12

@export var moves: BodyMoves

var flash := BodyFlash.new()
## How many times as large as its shapes the body is drawn.
var size := 1.0
var _world: World
var _actor_id: int
## Another actor under the same id means another run.
var _actor: SimActor
var _last: Vector2
var _walked := 0.0
var _walking := false
var _hit_at := -1
var _died_at := -1
## On the floor, in the world: toward whom it attacks and away from who hit it.
var _toward: Vector2
var _away: Vector2
## Which way it looks and which way it is turning to, as angles in the world.
var _facing: float
var _look: float
## How each limb hangs in the scene.
var _rest: Dictionary[Node3D, Basis] = {}


## Call it every frame: it takes the pose of the actor at the current tick.
func show_actor(world: World, actor_id: int) -> void:
	if world != _world:
		_world = world
		_actor_id = actor_id
		_world.ticked.connect(_on_ticked)
	_actor_id = actor_id
	_keep_actor()
	var moment := _moment()
	transform = moves.pose(moment).scaled_local(Vector3.ONE * size)
	flash.show_on(self, moment.hit_age)
	_move_limbs(moment)


## Whether the body is on the screen: it lives, or it is still falling.
func shows_body() -> bool:
	if not _actor.health.is_dead():
		return true
	return _died_at >= 0 and _world.clock() - _died_at < moves.die_ticks


## Which way it looks now, on the floor of the world.
func looks() -> Vector2:
	return Vector2.UP.rotated(-_facing)


func _keep_actor() -> void:
	var actor := _world.simulation.actor(_actor_id)
	if actor == _actor:
		return
	_actor = actor
	_last = actor.position
	_walked = 0.0
	_walking = false
	_hit_at = -1
	_died_at = -1
	_toward = Vector2.ZERO
	_away = Vector2.ZERO
	_look = _angle(FIRST_LOOK)
	_facing = _look


func _move_limbs(moment: BodyMoment) -> void:
	for part: String in LIMBS:
		var limb: Node3D = get_node_or_null(part)
		if limb == null:
			continue
		var rest: Basis = _rest.get_or_add(limb, limb.basis)
		limb.basis = moves.limb(LIMBS[part], moment) * rest


func _on_ticked(events: Array[SimEvent]) -> void:
	# A new run may not have this actor, and this body may not be gone yet.
	if _world.simulation.actor(_actor_id) == null:
		return
	_keep_actor()
	var step := _actor.position - _last
	_walking = step != Vector2.ZERO
	_walked += step.length()
	_last = _actor.position
	_aim()
	# Before turning: a blow that kills leaves no order, only its hit says where it went.
	for event: SimEvent in events:
		_note(event)
	_turn(step)


func _note(event: SimEvent) -> void:
	if event.actor == _actor_id and event.kind in [SimEvent.Kind.HIT, SimEvent.Kind.SWING]:
		_aim_at(event.target)
	if event.kind == SimEvent.Kind.HIT and event.target == _actor_id:
		_hit_at = _world.clock()
		var by := _world.simulation.actor(event.actor)
		if event.actor == CompanionRules.ID:
			by = _world.simulation.companion
		_away = by.position.direction_to(_actor.position)
	if event.kind == SimEvent.Kind.DEATH and event.actor == _actor_id:
		_died_at = _world.clock()


## Toward whom an attack goes, also before anything is hit, such as an arrow that just left.
func _aim() -> void:
	if _actor.preparing != 0:
		_aim_at(_actor.preparing)
	elif _actor.order == SimActor.Order.ATTACK:
		_aim_at(_actor.order_target)
	# Its arrow left just now, and nothing is hit yet: it looks where the arrow flies.
	if StrideRules.strides(_actor) and _struck_now():
		for arrow: Arrow in _world.simulation.arrows:
			if arrow.shooter == _actor_id:
				_toward = arrow.position.direction_to(arrow.end)


## It looks where it walks. Standing, it looks at whom it attacks, and at once when it strikes. One
## that attacks on the move keeps looking there until its next attack is due: its legs still swing
## with the walk, which reads as stepping around the enemy, and it does not jerk back and forth.
func _turn(step: Vector2) -> void:
	var struck := _struck_now()
	var attacks := struck or _actor.preparing != 0 or _actor.order == SimActor.Order.ATTACK
	var look := _toward if struck or (attacks and not _walking) or _fights_on_the_move() else step
	# The end of a dash can step back from a body: it still looks the way it dashed.
	if _actor.is_dashing(_world.simulation.tick_count):
		# A leap has numbers of its own: it faces where it shot.
		look = _actor.dash.way if _actor.dash.stats == null else _actor.aim
	if not look.is_zero_approx():
		_look = _angle(look)
	_facing = rotate_toward(_facing, _look, PI if struck else TURN)


func _struck_now() -> bool:
	return _actor.last_attack_tick == _world.simulation.tick_count


func _fights_on_the_move() -> bool:
	var since := _world.simulation.tick_count - _actor.last_attack_tick
	var recent := _actor.last_attack_tick > 0 and since <= _actor.cooldown()
	return StrideRules.strides(_actor) and recent


## Around the vertical. At 0 the front is -Z.
func _angle(on_floor: Vector2) -> float:
	return Vector2.UP.angle_to(on_floor) * -1


func _aim_at(target_id: int) -> void:
	_toward = _actor.position.direction_to(_world.simulation.actor(target_id).position)


func _moment() -> BodyMoment:
	var now := _world.clock()
	var moment := BodyMoment.new()
	# After a recording ends, the clock goes on and no one takes another step.
	var ticking := now == _world.simulation.tick_count
	moment.walking = _walking and ticking and not _actor.health.is_dead()
	moment.walked = _walked
	# The state says when the last attack landed or missed.
	var struck := _actor.last_attack_tick
	moment.attack_age = now - struck if struck > 0 else -1
	moment.wind_up = BodyMoment.wind_up_of(_actor, _world.simulation.tick_count)
	moment.hit_age = now - _hit_at if _hit_at >= 0 else -1
	moment.death_age = now - _died_at if _died_at >= 0 else -1
	# A held weapon is drawn back from where it looks, not from whom it attacked last.
	var ahead := looks() if _actor.held_since != 0 else _toward
	moment.toward = _seen_by_parent(ahead, moment.toward)
	moment.away = _seen_by_parent(_away, moment.away)
	var turned := (get_parent() as Node3D).basis.get_euler().y
	# Without the last decimals, a body that looks straight ahead is not turned at all.
	moment.facing = snappedf(angle_difference(turned, _facing), 0.0001)
	return moment


func _seen_by_parent(on_floor: Vector2, unknown: Vector3) -> Vector3:
	if on_floor.is_zero_approx():
		return unknown
	var turned := (get_parent() as Node3D).basis.inverse() * Vector3(on_floor.x, 0, on_floor.y)
	return turned.normalized()
