class_name SnapshotFields
extends RefCounted
## What a snapshot holds of each class of the rules. A new `var` in `game/sim/` goes into one of
## these lists, or `snapshot_test.gd` fails. Exported values of resources are saved by themselves.

## The saved variables of each class, with a space between two names.
const SAVED: Dictionary[String, String] = {
	"Simulation":
	(
		"tick_count seed_value hero_class bounds floor_map exit_point "
		+ "exit_radius exit_guard close_attackers allows_developer winner rng arrows floor_items "
		+ "items_laid chests waves reactions zones "
		+ "companion power_ups rewards run_events marks gold beat_ticks _actors"
	),
	"SimActor":
	(
		"id position home room stats health order order_point order_target chosen route route_tile "
		+ "turn prey memory seen_at invincible shield added first_tick last_attack_tick dash "
		+ "blow_strike blow_at blow_ready quick_ready held_since heavy_ready spin_start ready_at "
		+ "snared_until "
		+ "open_skills filled slowed_until slow_percent changed_until left_at "
		+ "refunded_tick attack prepared aim preparing strike_tick charge worn modifiers "
		+ "elements potions potion guard"
	),
	"Arena": "area plan stage wave next_wave_tick queue warnings arrived doors",
	"Arrow": "shooter attack position end struck",
	"Charge": "phase end walled struck stun_until",
	"Chest": "id position guards drops opened",
	"Dash": "stats way end ready trail",
	"ElementState":
	(
		"mark mark_until frozen_until shocked_until blind_until stun_free_at burn burn_by "
		+ "burn_next burn_until"
	),
	"FloorItem": "id item position left_behind",
	"Guard": "skill way end spent struck",
	"GoldPile": "amount position",
	"GoldState": "table seed piles held forge more_percent",
	"FloorMap": "origin rows base",
	"Health": "_current _maximum _owed",
	"MarkRun": "table on drops",
	"Modifier": "stat amount kind",
	"Modifiers": "_from_items _added _all",
	"PowerUpState": "deck offered taken",
	"RoomRewards": "rooms heal_percent given",
	"RunEventState": "waiting rooms rang",
	"WaveRun": "arenas wins",
	"Zone":
	"kind owner at attack radius from until every slow_percent slow_ticks boss_percent " + "pulls",
}
## Variables that follow from the saved ones, or last for one tick.
const DERIVED: Dictionary[String, String] = {
	"Simulation": "events ignored near _routes",
	"SimActor": "on_moved",
	"Health": "current maximum",
	"ActorStats": "volley heal blow quick heavy dash",
	"CompanionStats": "volley heal blow quick heavy dash",
}
## Classes of which no object is part of a simulation, or only as something that is built again.
## `Rng` is saved as its generator.
const NOT_STATE: Array[String] = [
	"Descent",
	"Dungeon",
	"FloorPart",
	"FloorRoutes",
	"NearBodies",
	"PathFinder",
	"Rng",
	"SimCommand",
	"SimEvent",
	"TileGrid",
]


## The variables of `script` that no list names, each as `Class.name`.
static func unlisted(script: Script) -> PackedStringArray:
	var title := String(script.get_global_name())
	var found := PackedStringArray()
	if title in NOT_STATE:
		return found
	var is_resource := ClassDB.is_parent_class(script.get_instance_base_type(), "Resource")
	# `of` takes the exported values of a resource and reads no list.
	var listed := _names(DERIVED, title)
	if not is_resource:
		listed += _names(SAVED, title)
	for property: Dictionary in script.get_script_property_list():
		var usage: int = property["usage"]
		var by_itself := is_resource and usage & PROPERTY_USAGE_STORAGE != 0
		if usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not by_itself:
			if property["name"] not in listed:
				found.append("%s.%s" % [title, property["name"]])
	return found


## The names that are saved of `object`.
static func of(object: Object) -> Array:
	var script: Script = object.get_script()
	if object is Resource:
		var names: Array = ["resource_name"]
		for property: Dictionary in script.get_script_property_list():
			var usage: int = property["usage"]
			if usage & PROPERTY_USAGE_SCRIPT_VARIABLE and usage & PROPERTY_USAGE_STORAGE:
				names.append(property["name"])
		return names
	return Array(_names(SAVED, String(script.get_global_name())))


static func _names(lists: Dictionary[String, String], title: String) -> PackedStringArray:
	return (lists.get(title, "") as String).split(" ", false)
