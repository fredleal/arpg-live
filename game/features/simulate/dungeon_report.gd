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
var _potions := {"found": 0, "drunk": 0, "left": 0}
var _skills := SkillTally.new(DungeonRobot.HERO)


static func run(
	first_seed: int, runs: int, careful := false, hero_class: HeroClass = null, walking := false
) -> Dictionary:
	return of(first_seed, play(first_seed, runs, careful, hero_class, walking))


## The results of `DungeonPlay.play`, one after the other: threads get in each other's way and take
## longer than this. Run `n` uses the seed `first_seed + n`. The result of a broken rule also has
## the `recording`. `walking` takes the `WalkingRobot` for the careful one, and checks no rules to
## save time: the careful one checks them on the same dungeons.
static func play(
	first_seed: int, runs: int, careful := false, hero_class: HeroClass = null, walking := false
) -> Array[Dictionary]:
	if hero_class == null:
		hero_class = HeroClasses.named(HeroClasses.WARRIOR)
	var results: Array[Dictionary] = []
	for index in runs:
		var dungeon := start(first_seed + index, hero_class, careful, walking)
		var result := dungeon.play()
		if not result["failure"].is_empty():
			result["failure"]["recording"] = dungeon.recording
		results.append(result)
	return results


## One run, not yet played, set up for the robot that `play` asks for.
static func start(
	seed_value: int, hero_class: HeroClass, careful: bool, walking: bool
) -> DungeonPlay:
	var begin := DungeonPlay.new
	if careful:
		begin = DungeonPlay.walking if walking else DungeonPlay.careful
	var run: DungeonPlay = begin.call(seed_value, hero_class)
	run.checked = not walking
	return run


## The runs of one of several parts of nearly the same size: x is the first of them, from 0, and y
## how many. The results of all parts, one after the other, are those of the whole.
static func share(runs: int, part: int, parts: int) -> Vector2i:
	var from := runs * part / parts
	return Vector2i(from, runs * (part + 1) / parts - from)


## Sums up what `play` returned, in the order of the seeds, up to the first broken rule.
static func of(first_seed: int, results: Array[Dictionary]) -> Dictionary:
	var total := DungeonReport.new()
	var failure := {}
	var hashes := ""
	for index in results.size():
		total.add(first_seed + index, results[index])
		hashes += results[index]["hash"]
		failure = results[index]["failure"]
		if not failure.is_empty():
			break
	return total.summary().merged({"state_hash": hashes.sha256_text(), "failure": failure})


## `result` is what `DungeonPlay.play` returns. A run that is neither won nor lost was stopped.
func add(seed_value: int, result: Dictionary) -> void:
	_lengths.append(result["ticks"])
	_add_kinds(result)
	_skills.add(result.get("skills", {}))
	for key: String in result.get("potions", {}):
		_potions[key] += result["potions"][key]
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
		"potions": _potions.duplicate(),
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
