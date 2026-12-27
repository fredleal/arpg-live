extends SceneTree
## The first part of `task film` (docs/film.md): plays the seeds of `film.tres` with the careful
## robot, takes the run that `FilmChoice` likes best and saves what the film shows of it.
## Arguments after `--`: the file to save.

const EDIT: FilmEdit = preload("res://features/film/film.tres")


func _initialize() -> void:
	# A script error below leaves this exit code.
	quit(1)
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("Give the file to save")
		return
	var best := {}
	for seed_value in range(1, EDIT.seeds + 1):
		var run := _play(seed_value)
		if not run.is_empty() and FilmChoice.is_better(run, best):
			best = run
	if best.is_empty():
		printerr("No seed gave a won run with every cut")
		return
	var values := [best["seed"], best["group"], best["health"], FilmChoice.seconds(best["cuts"])]
	print("Seed %d: group of %d, %d health left, %.1f s" % values)
	DirAccess.make_dir_recursive_absolute(args[0].get_base_dir())
	if Recording.save_file(args[0], best) == OK:
		quit(0)


## The run of `seed_value`, or nothing when it cannot be filmed.
func _play(seed_value: int) -> Dictionary:
	var play := DungeonPlay.careful(seed_value)
	play.checked = false
	var moments := FilmMoments.new(EDIT.group_reach)
	var floors: Array[Dictionary] = []
	var hashes: Array[String] = []
	play.after_step = func(simulation: Simulation) -> void:
		if floors.is_empty() or not is_same(floors.back(), play.recording):
			floors.append(play.recording)
			hashes.append("")
		hashes[-1] = StateHash.of(simulation)
		moments.watch(simulation, floors.size())
	var result := play.play()
	var cuts := FilmChoice.windows(EDIT.cuts, moments.found)
	var won: bool = result["outcome"] == Outcome.Result.WON
	if not won or cuts.size() < EDIT.cuts.size() or FilmChoice.seconds(cuts) < EDIT.shortest:
		return {}
	var run := {"seed": seed_value, "group": moments.group, "health": result["health_left"]}
	return run.merged({"cuts": cuts, "floors": floors, "hashes": hashes})
