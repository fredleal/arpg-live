class_name ItemHash
extends RefCounted
## An item as lines of the state hash (`StateHash`).


## The rest of the line that names it, and then its own attack and its bonuses.
static func lines(item: Item) -> String:
	return _item(item) + "\n" + _attack(item) + _skill(item) + _bonuses(item)


## The kind and then the name, which may have spaces.
static func _item(item: Item) -> String:
	var kind: String = Item.Kind.find_key(item.kind)
	return "%s %s" % [kind.to_lower(), item.title]


## Nothing for a weapon of numbers only, so that its hash is the one it had.
static func _attack(item: Item) -> String:
	var attack := item.attack
	if attack == null:
		return ""
	var distances := [attack.reach, attack.arrow_speed, attack.burst_radius, attack.step]
	var values := [attack.damage, attack.cooldown_ticks, attack.arc_degrees]
	values.append_array([attack.walk_percent, attack.walk_ticks])
	values.append_array(distances.map(StateHash.millimeters))
	return "attack %s\n" % " ".join(values.map(str))


## Nothing for a weapon without one, for the same reason.
static func _skill(item: Item) -> String:
	return "" if item.skill == null else "skill %s\n" % item.skill_name()


## One line for each, in the order of the kinds, after the line of the item.
static func _bonuses(item: Item) -> String:
	var lines := ""
	for stat: Item.Stat in Item.Stat.values():
		if item.bonuses.has(stat):
			lines += "bonus %s %d\n" % [Item.stat_name(stat), item.bonuses[stat]]
	return lines
