class_name Arena
extends RefCounted
## One room with waves and how far they are, as plain data. `WaveRules` changes it.

enum Stage { WAITING, SHUT, CLEARED }

## Whole tiles, in meters.
var area: Rect2i
var plan: WavePlan
var stage := Stage.WAITING
## How many waves have started.
var wave := 0
## The tick on which the next wave starts, or 0 while one is under way.
var next_wave_tick := 0
## The enemies of this wave that no warning shows yet.
var queue: Array[ActorStats] = []
## The warnings on the floor, each as `at`, `due` (the tick of the arrival) and `stats`.
var warnings: Array[Dictionary] = []
## The ids of those that arrived.
var arrived := PackedInt32Array()
## The tiles of the floor around the room that are wall while it is shut.
var doors: Array[Vector2i] = []


func _init(room: Rect2i, waves_of_room: WavePlan) -> void:
	area = room
	plan = waves_of_room
