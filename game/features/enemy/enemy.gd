class_name Enemy
extends Node3D
## Draws one enemy: it copies the position of its actor and decides nothing.

## The warnings and looks that only some kinds of enemy have.
const PARTS: Array[String] = [
	"PrepareWarning",
	"VolleyWarning",
	"RingWarning",
	"ChangeLook",
	"EnrageLook",
	"HealBeam",
	"ChargeLane",
	"StunMark",
]

@export var world: World

## Set by the scene that adds the actor to the simulation.
var actor_id: int


## Adds to `parent` the body of one actor of `of_world`, already where its actor is. A boss is drawn
## as the boss, one that heals as the healer, an actor that shoots arrows as the archer, and one
## that prepares without a moment to recover as the brute.
static func add_to(parent: Node, of_world: World, id: int) -> Enemy:
	# Not `preload`: the scene uses this script.
	var stats := of_world.simulation.actor(id).stats
	var body: Enemy = load("res://features/%s.tscn" % _look(stats)).instantiate()
	body.world = of_world
	body.actor_id = id
	parent.add_child(body)
	EliteDress.on(body, stats.mark)
	body.refresh()
	return body


static func _look(stats: ActorStats) -> String:
	if stats.volley:
		return "boss/boss"
	if stats.heal:
		return "healer/healer"
	var attack := stats.attack
	# Only the weak ones of a crowd are this narrow.
	if stats.body_radius > 0.0 and stats.body_radius < 0.35:
		return "runt/runt"
	if attack and attack.charge_speed > 0.0:
		return "charger/charger"
	if attack and attack.arrow_speed > 0.0:
		return "archer/archer"
	# The quick little one also prepares, but then needs a moment, which the slow brute never does.
	var slow := attack and attack.prepare_ticks > 0 and attack.recover_ticks == 0
	return "brute/brute" if slow else "enemy/enemy"


func _process(_delta: float) -> void:
	refresh()


func refresh() -> void:
	var actor := world.simulation.actor(actor_id)
	if actor:
		BodyView.show_actor(self, actor)
		var pose: BodyPose = $Pose
		pose.show_actor(world, actor_id)
		visible = pose.shows_body()
		var bar: HealthBar = $HealthBar
		bar.show_health(actor.health)
		for part: String in PARTS:
			var shown := get_node_or_null(part)
			if shown is VolleyWarning:
				shown.simulation = world.simulation
			if shown:
				shown.show_actor(actor, world.simulation.tick_count)
