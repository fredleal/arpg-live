class_name ItemText
extends RefCounted
## What an item adds, in words, and how one on the floor compares with the worn one of its kind.

enum Verdict { BETTER, WORSE, MIXED, SAME }

## Of a common, a magic and a rare item.
const RARITY_COLORS: Array[Color] = [
	Color(0.95, 0.95, 0.95), Color(0.55, 0.7, 1), Color(1, 0.8, 0.25)
]
const BETTER_COLOR := Color(0.45, 1, 0.45)
const WORSE_COLOR := Color(1, 0.45, 0.4)
## Of each `Verdict`.
const COLORS: Array[Color] = [
	BETTER_COLOR, WORSE_COLOR, Color(1, 0.85, 0.35), Color(0.85, 0.85, 0.85)
]


## The name with the rarity, which is how many bonuses it has.
func title(item: Item) -> String:
	var rarities: Array[String] = [tr("RARITY_COMMON"), tr("RARITY_MAGIC"), tr("RARITY_RARE")]
	var words := "%s · %s" % [tr(item.title), rarities[item.bonuses.size()]]
	# In words, so that it is told apart without its color.
	return "%s · %s" % [words, tr("CRACKED")] if item.cracked else words


static func color(item: Item) -> Color:
	return RARITY_COLORS[item.bonuses.size()]


## Not static, like the others that write words: `tr` needs an object.
func adds(item: Item) -> String:
	var parts := PackedStringArray()
	var numbers := _list(_numbers(item))
	if not numbers.is_empty():
		parts.append(numbers)
	if item.attack != null:
		parts.append(tr("CHANGES_ATTACK"))
	if item.skill != null:
		parts.append(_change(item))
	return tr("NO_BONUS") if parts.is_empty() else ", ".join(parts)


## `worn` is null when nothing of that kind is worn. `base` is the basic attack of who would wear
## it without a weapon: with it, what a weapon changes of the attack counts too.
static func verdict(found: Item, worn: Item, base: AttackStats = null) -> Verdict:
	var changes := _changes(found, worn, base)
	var more := changes.any(func(change: float) -> bool: return change > 0.0)
	var less := changes.any(func(change: float) -> bool: return change < 0.0)
	more = more or _has_new_skill(found, worn)
	less = less or _has_new_skill(worn, found)
	if more:
		return Verdict.MIXED if less else Verdict.BETTER
	return Verdict.WORSE if less else Verdict.SAME


## In BBCode: each change in the color of better or worse, and with its sign. More is always better.
func comparison(found: Item, worn: Item, base: AttackStats = null) -> String:
	var words: Array[String] = [tr("BETTER"), tr("WORSE"), tr("MIXED"), tr("SAME")]
	var kind := verdict(found, worn, base)
	var word := colored(words[kind], COLORS[kind])
	var changes := _changes(found, worn, base)
	var parts := PackedStringArray()
	for index in changes.size():
		if not is_zero_approx(changes[index]):
			var color := BETTER_COLOR if changes[index] > 0.0 else WORSE_COLOR
			parts.append(colored(_part(index, changes[index]), color))
	if _has_new_skill(found, worn):
		parts.append(colored("+ " + _change(found), BETTER_COLOR))
	if _has_new_skill(worn, found):
		parts.append(colored("- " + _change(worn), WORSE_COLOR))
	return word if parts.is_empty() else "%s: %s" % [word, ", ".join(parts)]


## Whether `item` changes a skill in a way that `other` does not.
static func _has_new_skill(item: Item, other: Item) -> bool:
	return item != null and item.skill != null and (other == null or other.skill != item.skill)


## The line that says what the skill of a weapon does differently.
func _change(item: Item) -> String:
	return tr("CHANGES_" + item.skill_name().to_upper())


static func colored(text: String, color: Color) -> String:
	return "[color=#%s]%s[/color]" % [color.to_html(false), text]


## One for each `Item.Stat`, in its order.
static func _numbers(item: Item) -> Array[float]:
	var numbers: Array[float] = []
	for stat: Item.Stat in Item.Stat.values():
		numbers.append(0.0 if item == null else item.total(stat))
	return numbers


## One for each `Item.Stat`, then the arc, the blast, the lunge and the speed of arrows.
static func _changes(found: Item, worn: Item, base: AttackStats) -> Array[float]:
	var changes := _numbers(found)
	var old := _numbers(worn)
	for index in changes.size():
		changes[index] -= old[index]
	changes.append_array([0.0, 0.0, 0.0, 0.0])
	if base != null and found.kind == Item.Kind.WEAPON:
		_add_attack_changes(changes, found, worn, base)
	return changes


static func _add_attack_changes(
	changes: Array[float], found: Item, worn: Item, base: AttackStats
) -> void:
	var new := found.attack if found.attack != null else base
	var old := base if worn == null or worn.attack == null else worn.attack
	changes[Item.Stat.DAMAGE] += new.damage - old.damage
	changes[Item.Stat.REACH] += new.reach - old.reach
	var faster := _speed(found, new, base) - _speed(worn, old, base)
	changes[Item.Stat.ATTACK_SPEED] = roundf(faster)
	changes[Item.Stat.size()] = new.arc_degrees - old.arc_degrees
	changes[Item.Stat.size() + 1] = new.burst_radius - old.burst_radius
	changes[Item.Stat.size() + 2] = new.step - old.step
	changes[Item.Stat.size() + 3] = new.arrow_speed - old.arrow_speed


## Percent of hits in the same time, against `base` without any bonus.
static func _speed(item: Item, attack: AttackStats, base: AttackStats) -> float:
	var bonus := 0.0 if item == null else item.total(Item.Stat.ATTACK_SPEED)
	return (100.0 + bonus) * maxi(base.cooldown_ticks, 1) / maxi(attack.cooldown_ticks, 1)


## Numbers at 0 are left out.
func _list(numbers: Array[float]) -> String:
	var parts := PackedStringArray()
	for index in numbers.size():
		if not is_zero_approx(numbers[index]):
			parts.append(_part(index, numbers[index]))
	return ", ".join(parts)


func _part(index: int, value: float) -> String:
	var stats: Array[String] = [tr("STAT_DAMAGE"), tr("STAT_HEALTH"), tr("STAT_SPEED")]
	stats.append_array([tr("STAT_ATTACK_SPEED"), tr("STAT_REACH"), tr("STAT_ARMOR")])
	stats.append_array([tr("STAT_ARC"), tr("STAT_BURST"), tr("STAT_LUNGE"), tr("STAT_ARROW_SPEED")])
	var sign_text := "+" if value > 0.0 else ""
	var units: Dictionary[int, String] = {Item.Stat.ATTACK_SPEED: "%", Item.Stat.size(): "°"}
	return "%s%s%s %s" % [sign_text, _number(value), units.get(index, ""), stats[index]]


## A whole number has no decimals.
static func _number(value: float) -> String:
	if is_equal_approx(value, roundf(value)):
		return str(roundi(value))
	return String.num(value, 2)
