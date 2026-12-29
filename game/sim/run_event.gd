class_name RunEvent
extends Resource
## Something that happens in a run which the seed drew it for (issue #358): where it can happen,
## what it changes and what the player is told, so that it is data.

## The name that data, hashes and `?event=` use: that of its file.
@export var id: String
## The floors it can happen on, from 1.
@export var floors: Array[int] = []
## What the floor below gets, in percent more than it would have: enemies, and gold in its piles.
@export var more_enemies_percent: int
@export var more_gold_percent: int
## The key in `texts.csv` of the line that says what happened.
@export var notice_key: String
