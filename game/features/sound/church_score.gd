class_name ChurchScore
extends RefCounted
## What the music of the church asks for, from what happens in the run: the piece of the floor, the
## drums of a crowd, silence and then the piece of the boss, and nothing after an end.

enum Part { FLOOR_1, FLOOR_2, FLOOR_3, DRUMS, BOSS }
enum End { NONE, WIN, DEATH }

## These share their beat.
const WITH_THE_FLOOR: Array = [Part.FLOOR_1, Part.FLOOR_2, Part.FLOOR_3, Part.DRUMS]
## With this many enemies after the hero, the drums come in.
const HUNTERS := 5
## Seconds with nobody after the hero until a fight is over.
const CALM_SECONDS := 2.0
## Seconds at the door of the boss before its piece: one to fade out and three of silence.
const SILENCE_SECONDS := 4.0

var floor_number := 1
var end := End.NONE

var _drums := false
var _calm_seconds := 0.0
var _at_boss := false
var _boss_seconds := 0.0


## `seconds` of a run that goes on, with `hunting` enemies after the hero.
func advance(hunting: int, at_boss: bool, seconds: float) -> void:
	_calm_seconds = 0.0 if hunting > 0 else _calm_seconds + seconds
	_drums = hunting >= HUNTERS or (_drums and _calm_seconds < CALM_SECONDS)
	_at_boss = at_boss
	_boss_seconds = _boss_seconds + seconds if at_boss else 0.0


## 1 when the part is heard, else 0.
func volume(part: Part) -> float:
	if end != End.NONE:
		return 0.0
	if _at_boss:
		return float(part == Part.BOSS and _boss_seconds >= SILENCE_SECONDS)
	if part == Part.DRUMS:
		return float(_drums)
	return float(part == clampi(floor_number, 1, 3) - 1)


## The living enemies that are after the hero.
static func hunters(simulation: Simulation, hero_id: int) -> int:
	var after := func(each: SimActor) -> bool:
		return each.prey == hero_id and each.memory != SimActor.Memory.NONE
	return simulation.targets_of(hero_id).filter(after).size()


## With `goes_on`, another floor follows: a win there ends nothing.
static func end_of(result: Outcome.Result, goes_on: bool) -> End:
	if result == Outcome.Result.LOST:
		return End.DEATH
	return End.WIN if result == Outcome.Result.WON and not goes_on else End.NONE
