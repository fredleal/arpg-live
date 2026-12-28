extends GdUnitTestSuite
## The careful robot of each class uses the skills of that class, as a person would.

const HABITS: RobotHabits = preload("res://features/simulate/careful_habits.tres")


func test_the_warrior_pulls_a_group_and_spins() -> void:
	var play := DungeonPlay.careful(1)
	play.checked = false

	var skills: Dictionary = play.play()["skills"]

	assert_int(skills["chain"]["uses"]).is_greater(0)
	assert_int(skills["spin"]["uses"]).is_greater(0)


func test_the_archer_hits_groups_and_hardly_stands_still() -> void:
	var archer := HeroClasses.named("archer")
	# It is kept here: the callable alone would not keep it.
	var robot := CarefulArcher.new(HABITS)
	var trial := AreaTrial.new(archer, robot.commands, 1)
	trial.run()

	assert_int(trial.casts.size()).is_greater(2)
	assert_float(trial.average_reached()).is_greater_equal(2.5)
	assert_float(trial.standing_share()).is_less(0.2)


## The walking robot shows what a walk alone avoids.
func test_the_walking_robot_uses_none() -> void:
	var play := DungeonPlay.walking(1)
	play.checked = false

	var skills: Dictionary = play.play()["skills"]

	assert_int(skills["chain"]["uses"] + skills["spin"]["uses"]).is_equal(0)
