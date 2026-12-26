class_name FilmEdit
extends Resource
## How the film is made, as data (`film.tres`, `docs/film.md`).

## The seeds 1 to this number are tried.
@export var seeds: int
## Seconds that a film has at least. A run whose cuts overlap too much is not taken.
@export var shortest: float
## Meters around the hero in which the enemies of a group are counted.
@export var group_reach: float
@export var cuts: Array[FilmCut] = []
