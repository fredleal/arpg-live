class_name RunEventRules
extends RefCounted
## The rules of the events of a run: the room each waits in, when it happens and what it leaves on
## the floor below.

const SALT := 9000000011


## Puts each of `events` in a room of its own, never the first. Only rooms that a shortest way to
## the exit enters, so that the hero gets there.
static func place(
	simulation: Simulation, events: Array[RunEvent], dungeon: Dungeon, floor_seed: int
) -> void:
	var rng := Rng.new(floor_seed + SALT)
	var rooms := range(1, dungeon.rooms.size()).filter(
		func(room: int) -> bool:
			return DungeonChests.is_on_way(dungeon, room, dungeon.steps_from_start)
	)
	for event in events:
		if rooms.is_empty():
			return
		var room: int = rooms.pop_at(rng.range_int(0, rooms.size() - 1))
		simulation.run_events.waiting.append(event)
		simulation.run_events.rooms.append(Rect2(dungeon.rooms[room]))


## What waits in the room of the hero happens.
static func step(simulation: Simulation) -> void:
	var state := simulation.run_events
	if state.waiting.is_empty():
		return
	var hero := simulation.actor(Outcome.HERO)
	if hero.health.is_dead():
		return
	for index in range(state.waiting.size() - 1, -1, -1):
		if state.rooms[index].has_point(hero.position):
			state.rang.append(state.waiting.pop_at(index))
			state.rooms.remove_at(index)
			simulation.events.append(SimEvent.new(SimEvent.Kind.RUN_EVENT, hero.id))


## What the events of the floor above, `rang`, do to this one. Call it once it is filled.
static func follow(simulation: Simulation, rang: Array[RunEvent]) -> void:
	for event in rang:
		simulation.run_events.more_loot_percent += event.more_loot_percent
		simulation.gold.more_percent += event.more_gold_percent
		_add_enemies(simulation, event.more_enemies_percent)


## Copies of enemies that are there, spread evenly over them. The boss and the elite stay one.
static func _add_enemies(simulation: Simulation, percent: int) -> void:
	var plain := simulation.actors().filter(
		func(each: SimActor) -> bool:
			var special := each.id == simulation.exit_guard or each.stats.mark != null
			return each.id != Outcome.HERO and not special
	)
	var count := (plain.size() * percent + 50) / 100
	for number in count:
		var like: SimActor = plain[number * plain.size() / count]
		var id := simulation.add_actor(like.stats, like.position)
		simulation.hunt(id, Outcome.HERO)
		for chest in simulation.chests:
			if chest.guards.has(like.id):
				chest.guards.append(id)


## The lines of the state hash. Nothing in a run without events, so that it keeps its hash.
static func hashed(simulation: Simulation) -> String:
	var state := simulation.run_events
	var lines := ""
	for index in state.waiting.size():
		var room := state.rooms[index]
		var values := [room.position.x, room.position.y, room.size.x, room.size.y]
		var at := values.map(StateHash.millimeters)
		lines += "waits %s %d %d %d %d\n" % ([state.waiting[index].id] + at)
	for event in state.rang:
		lines += "rang %s\n" % event.id
	if state.more_loot_percent > 0:
		lines += "more loot %d\n" % state.more_loot_percent
	return lines
