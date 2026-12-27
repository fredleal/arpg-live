extends "res://tests/scenes/surround.gd"
## The bar of the skills against five enemies. It opens paused right after the first skill, with
## that one cooling down, two ready and the fourth locked: tap the floor to go on.


func _ready() -> void:
	super()
	var hero := _world.simulation.actor(_hero_id)
	hero.open_skills = 3
	# The five would have it down before the pause.
	hero.invincible = true
	_world.send(SimCommand.skill_at(_hero_id, 1))
	_world.paused = false
	for tick in 30:
		_world.step()
	_world.paused = true
	var skills: HeroSkills = $Skills
	for button: SkillButton in skills.get_children():
		button.pressed.connect(func() -> void: _world.paused = false)
