class_name TownStory
extends Resource
## The lines of the story of the pact, as keys of `texts.csv`: what each villager says at each
## moment, and the line of the demon. `story.tres` holds them.

## For each villager, in the order of `TownSquare.VILLAGERS`.
@export var first_visit: Array[PackedStringArray] = []
@export var after_death: Array[PackedStringArray] = []
@export var after_win: Array[PackedStringArray] = []
## Said once, after the first death.
@export var demon_line := ""


## The lines of `villager` at `moment` of `StoryMemory`, in the order they are said. A line about an
## event of the run goes first.
func lines_for(moment: String, villager: int, event_line: String = "") -> PackedStringArray:
	var by_moment := {StoryMemory.DEATH: after_death, StoryMemory.WIN: after_win}
	var all: Array[PackedStringArray] = by_moment.get(moment, first_visit)
	var lines := all[villager].duplicate()
	if not event_line.is_empty():
		lines.insert(0, event_line)
	return lines
