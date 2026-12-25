class_name CombatEffects
extends Node3D
## Shows a fight: the arrows in the air, a flash on each hit, what each heal gave, and a body without
## movements of its own disappears when its actor dies. It only draws.

const FLASH: PackedScene = preload("res://features/combat/hit_flash.tscn")
const HEALED: PackedScene = preload("res://features/healer/healed_mark.tscn")
## Meters above the floor.
const HIT_HEIGHT := 0.8

var _world: World
var _bodies: Dictionary[int, Node3D] = {}


func follow(world: World) -> void:
	_world = world
	_world.ticked.connect(_show_events)
	var arrows := ArrowsView.new()
	arrows.world = world
	# Internal, so that the children are the effects only.
	add_child(arrows, false, Node.INTERNAL_MODE_BACK)


## `body` is what draws this actor.
func track(actor_id: int, body: Node3D) -> void:
	_bodies[actor_id] = body


func _show_events(events: Array[SimEvent]) -> void:
	for event: SimEvent in events:
		if event.kind == SimEvent.Kind.HIT:
			_flash(_world.simulation.actor(event.target).position)
		elif event.kind == SimEvent.Kind.HEAL:
			var mark: HealedMark = HEALED.instantiate()
			add_child(mark)
			mark.show_heal(_world.simulation.actor(event.target).position, event.healing)
		elif event.kind == SimEvent.Kind.DEATH and _bodies.has(event.actor):
			_bodies[event.actor].hide()


func _flash(on_floor: Vector2) -> void:
	var flash: HitFlash = FLASH.instantiate()
	flash.position = Vector3(on_floor.x, HIT_HEIGHT, on_floor.y)
	add_child(flash)
