extends "res://tests/scenes/surround.gd"
## The buttons of a fight on a phone: the large one, the four skills around it and the roll, with
## the thumb stick on the left. It opens paused with five enemies around: tap to go on.

const SWORD: Weapon = preload("res://features/weapons/sword.tres")


func _before_opening() -> void:
	var hero := _world.simulation.actor(_hero_id)
	var stats: ActorStats = hero.stats.duplicate()
	SWORD.arm(stats)
	hero.stats = stats
	hero.attack = stats.attack
	# The five would have it down before the pause.
	hero.invincible = true
