class_name DungeonReport
extends RefCounted
## Plays many dungeons and sums them up as plain data: the same seeds give the same report.

var _lengths: Array[int] = []
var _won_lengths: Array[int] = []
var _lost := 0
var _lost_on_floor := {}
var _killed_by := {}
var _stopped_seeds: Array[int] = []
var _health_left_won: Array[int] = []
var _by_kind := {}
var _skills := SkillTally.new(DungeonRobot.HERO)


## Run `n` uses the seed `first_seed + n`. The dungeons are played at the same time, each on its
## own, and summed up in the order of their seeds up to the first broken rule. Then `failure` also
## has the `recording`. `walking` takes the `WalkingRobot` for the careful one.
static func run(
	first_seed: int, runs: int, careful := false, hero_class: HeroClass = null, walking := false
) -> Dictionary:
	if hero_class == null:
		hero_class = HeroClasses.named(HeroClasses.WARRIOR)
	var total := DungeonReport.new()
	var failure := {}
	var hashes := ""
	var play := _play_all
	if careful:
		play = _play_careful.bind(DungeonPlay.walking if walking else DungeonPlay.careful)
	var played: Array[Dictionary] = play.call(first_seed, runs, hero_class)
	for index in played.size():
		var result: Dictionary = played[index]["result"]
		total.add(first_seed + index, result)
		hashes += result["hash"]
		if not result["failure"].is_empty():
			failure = result["failure"].merged({"recording": played[index]["recording"]})
			break
	return total.summary().merged({"state_hash": hashes.sha256_text(), "failure": failure})


## For each dungeon, the `result` and the `recording` of its `DungeonPlay`.
static func _play_all(first_seed: int, runs: int, hero_class: HeroClass) -> Array[Dictionary]:
	var played: Array[Dictionary] = []
	if runs < 1:
		return played
	played.resize(runs)
	var play := func(index: int) -> void:
		var dungeon := DungeonPlay.new(first_seed + index, hero_class)
		var result := dungeon.play()
		played[index] = {"result": result, "recording": dungeon.recording}
	var group := WorkerThreadPool.add_group_task(play, runs, -1, true)
	WorkerThreadPool.wait_for_group_task_completion(group)
	return played


## The same with the `CarefulRobot`, one after the other and without checking the rules: without the
## checks, threads get in each other's way and take longer than this.
static func _play_careful(
	first_seed: int, runs: int, hero_class: HeroClass, begin: Callable
) -> Array[Dictionary]:
	var played: Array[Dictionary] = []
	for index in runs:
		var dungeon: DungeonPlay = begin.call(first_seed + index, hero_class)
		dungeon.checked = false
		played.append({"result": dungeon.play(), "recording": dungeon.recording})
	return played


## `result` is what `DungeonPlay.play` returns. A run that is neither won nor lost was stopped.
func add(seed_value: int, result: Dictionary) -> void:
	_lengths.append(result["ticks"])
	_add_kinds(result)
	_skills.add(result.get("skills", {}))
	if result["outcome"] == Outcome.Result.WON:
		_won_lengths.append(result["ticks"])
		_health_left_won.append(result.get("health_left", 0))
	elif result["outcome"] == Outcome.Result.LOST:
		_lost += 1
		var floor_number: int = result.get("floor", 1)
		_lost_on_floor[floor_number] = _lost_on_floor.get(floor_number, 0) + 1
		var killer: String = result["killer"]
		_killed_by[killer] = _killed_by.get(killer, 0) + 1
	else:
		_stopped_seeds.append(seed_value)


## Lengths are in ticks: of all runs, and of the won ones alone.
func summary() -> Dictionary:
	return {
		"dungeons": _lengths.size(),
		"won": _won_lengths.size(),
		"lost": _lost,
		"lost_on_floor": _lost_on_floor.duplicate(),
		"killed_by": _killed_by.duplicate(),
		"stopped_seeds": _stopped_seeds.duplicate(),
		"shortest_ticks": _lengths.min() if not _lengths.is_empty() else 0,
		"average_ticks": _average(_lengths),
		"longest_ticks": _lengths.max() if not _lengths.is_empty() else 0,
		"shortest_won_ticks": _won_lengths.min() if not _won_lengths.is_empty() else 0,
		"average_won_ticks": _average(_won_lengths),
		"longest_won_ticks": _won_lengths.max() if not _won_lengths.is_empty() else 0,
		"average_health_left_won": _average(_health_left_won),
		"by_kind": _by_kind.duplicate(true),
		"skills": _skills.summary(),
	}


## For each kind: the dungeons in which the hero fought it, how many of those were won, and how
## many of that kind it killed.
func _add_kinds(result: Dictionary) -> void:
	for kind: String in result.get("met", []):
		var sums: Dictionary = _by_kind.get_or_add(kind, {"met": 0, "won": 0, "killed": 0})
		sums["met"] += 1
		sums["won"] += int(result["outcome"] == Outcome.Result.WON)
		sums["killed"] += result.get("killed", {}).get(kind, 0)


static func _average(lengths: Array[int]) -> float:
	var total := 0
	for length in lengths:
		total += length
	return snappedf(total / float(maxi(lengths.size(), 1)), 0.01)
