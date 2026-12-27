extends "res://tests/scenes/surround.gd"
## The staff against five enemies. It opens paused with a bolt in the air and the circle of a
## spell on the floor: tap an enemy to shoot it, or the floor to walk. R casts at the mouse.

const STAFF: Weapon = preload("res://features/weapons/staff.tres")


func _ready() -> void:
	super()
	_world.paused = false
	var enemies := _world.simulation.targets_of(_hero_id)
	var from := _world.simulation.actor(_hero_id).position
	# A group some meters away, so that the bolt is seen on its way.
	for index in enemies.size():
		enemies[index].position = from + Vector2(4.0 + 0.4 * (index % 2), -2.0 + 0.6 * index)
	# It shot by itself while they closed in: its cooldown starts over, so that a bolt leaves now.
	_world.simulation.actor(_hero_id).last_attack_tick = 0
	_world.simulation.actor(_hero_id).last_attack_tick -= STAFF.attack.cooldown_ticks
	_world.send(SimCommand.attack(_hero_id, PowerUpRules.nearest(enemies, from, []).id))
	# The bolt leaves first: a hero who casts stands and does not shoot.
	for tick in 8:
		_world.step()
	_world.send(SimCommand.blow(_hero_id))
	for tick in 2:
		_world.step()
	_world.paused = true


func _before_opening() -> void:
	var hero := _world.simulation.actor(_hero_id)
	var stats: ActorStats = hero.stats.duplicate()
	STAFF.arm(stats)
	stats.max_health = hero.stats.max_health
	hero.stats = stats
	hero.attack = stats.attack
