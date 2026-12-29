class_name RunEventState
extends RefCounted
## The events of one floor of a run, as plain data. `RunEventRules` changes it.

## Those that have not happened yet, and the room of each, in the same order.
var waiting: Array[RunEvent] = []
var rooms: Array[Rect2] = []
## Those that happened on this floor.
var rang: Array[RunEvent] = []
