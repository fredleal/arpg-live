class_name FilmCut
extends Resource
## One part of the film: what moment of a run it shows, and how long around it.

## `group`, `item`, `boss` or `exit` (`FilmMoments`).
@export var moment: String
## Seconds shown before the moment and after it.
@export var before: float
@export var after: float
