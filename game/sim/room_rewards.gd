class_name RoomRewards
extends RefCounted
## The rooms of one run that reward the hero once cleared (`RewardRules`). A room with waves counts
## too, so it is not listed here.

## Each room as the ids of the enemies that stand in it.
var rooms: Array[PackedInt32Array] = []
## Of the most health of the hero, given back for each cleared room. 0 gives no reward at all.
var heal_percent := 0
## How many cleared rooms have been rewarded.
var given := 0
