extends "res://tests/scenes/surround.gd"
## The mage against five enemies, stopped with the vortex pulling and the wave of ice just cast:
## tap to go on.


func _ready() -> void:
	super()
	var mage := HeroClasses.named("mage")
	_world.simulation.hero_class = mage.id()
	_hero.dress(mage.look)
	var skills: HeroSkills = $Skills
	_world.paused = false
	for slot: int in [1, 2]:
		_world.send(SimCommand.skill_at(_hero_id, slot))
		for tick in 8:
			_world.step()
	_world.paused = true
	for button: SkillButton in skills.get_children():
		button.pressed.connect(func() -> void: _world.paused = false)


## The five would have it down before the pause.
func _hero_stats() -> ActorStats:
	return HeroClasses.named("mage").armed_stats()


func _before_opening() -> void:
	_world.simulation.actor(_hero_id).invincible = true
