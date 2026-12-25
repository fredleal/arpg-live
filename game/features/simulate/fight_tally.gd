class_name FightTally
extends RefCounted
## Counts what happens in robot fights: one tally counts the ticks of a fight, or adds up fights.

## Plain data: `hits`, `damage`, `deaths`, `commands_sent` and `commands_ignored` by reason.
var counts := {"hits": 0, "damage": 0, "deaths": 0, "commands_sent": 0, "commands_ignored": {}}

var _lengths: Array[int] = []
var _ends := {"hero_wins": 0, "enemy_wins": 0, "time_limit": 0}


func _init() -> void:
	for reason in CommandRules.REASONS:
		counts["commands_ignored"][reason] = 0


## Call it after each tick, with the number of commands that the tick got.
func add_tick(simulation: Simulation, commands_sent: int) -> void:
	counts["commands_sent"] += commands_sent
	for ignored: Dictionary in simulation.ignored:
		counts["commands_ignored"][ignored["reason"]] += 1
	for event: SimEvent in simulation.events:
		if event.kind == SimEvent.Kind.DEATH:
			counts["deaths"] += 1
		elif event.kind == SimEvent.Kind.HIT:
			counts["hits"] += 1
			counts["damage"] += event.damage


## `fight` is what `RobotFight.play` returns. A fight cut short by a broken rule has no end.
func add_fight(fight: Dictionary) -> void:
	_lengths.append(fight["ticks"])
	if fight["outcome"] == Outcome.Result.WON:
		_ends["hero_wins"] += 1
	elif fight["outcome"] == Outcome.Result.LOST:
		_ends["enemy_wins"] += 1
	elif fight["ticks"] >= RobotFight.LIMIT:
		_ends["time_limit"] += 1
	var more: Dictionary = fight["counts"]
	for key: String in ["hits", "damage", "deaths", "commands_sent"]:
		counts[key] += more[key]
	for reason: String in CommandRules.REASONS:
		counts["commands_ignored"][reason] += more["commands_ignored"][reason]


## The ends of the fights, their counts and their lengths in ticks.
func summary() -> Dictionary:
	var total := 0
	for length in _lengths:
		total += length
	var lengths := {
		"shortest_ticks": _lengths.min() if not _lengths.is_empty() else 0,
		"average_ticks": snappedf(total / float(maxi(_lengths.size(), 1)), 0.01),
		"longest_ticks": _lengths.max() if not _lengths.is_empty() else 0,
	}
	return _ends.merged(counts.duplicate(true)).merged(lengths)
