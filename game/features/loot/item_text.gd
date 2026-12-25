class_name ItemText
extends RefCounted
## What an item adds, in words, and how one on the floor compares with the worn one of its kind.

enum Verdict { BETTER, WORSE, MIXED, SAME }

## Of a common, a magic and a rare item.
const RARITY_COLORS: Array[Color] = [
	Color(0.95, 0.95, 0.95), Color(0.55, 0.7, 1), Color(1, 0.8, 0.25)
]


## The name with the rarity, which is how many bonuses it has.
func title(item: Item) -> String:
	var rarities: Array[String] = [tr("RARITY_COMMON"), tr("RARITY_MAGIC"), tr("RARITY_RARE")]
	return "%s · %s" % [tr(item.title), rarities[item.bonuses.size()]]


static func color(item: Item) -> Color:
	return RARITY_COLORS[item.bonuses.size()]


## Not static, like the others that write words: `tr` needs an object.
func adds(item: Item) -> String:
	var text := _list(_numbers(item))
	return tr("NO_BONUS") if text.is_empty() else text


## `worn` is null when nothing of that kind is worn.
static func verdict(found: Item, worn: Item) -> Verdict:
	var changes := _changes(found, worn)
	var more := changes.any(func(change: float) -> bool: return change > 0.0)
	var less := changes.any(func(change: float) -> bool: return change < 0.0)
	if more:
		return Verdict.MIXED if less else Verdict.BETTER
	return Verdict.WORSE if less else Verdict.SAME


func comparison(found: Item, worn: Item) -> String:
	var words: Array[String] = [tr("BETTER"), tr("WORSE"), tr("MIXED"), tr("SAME")]
	var word := words[verdict(found, worn)]
	var text := _list(_changes(found, worn))
	return word if text.is_empty() else "%s: %s" % [word, text]


## One for each `Item.Stat`, in its order.
static func _numbers(item: Item) -> Array[float]:
	var numbers: Array[float] = []
	for stat: Item.Stat in Item.Stat.values():
		numbers.append(0.0 if item == null else item.total(stat))
	return numbers


static func _changes(found: Item, worn: Item) -> Array[float]:
	var changes := _numbers(found)
	var old := _numbers(worn)
	for index in changes.size():
		changes[index] -= old[index]
	return changes


## Numbers at 0 are left out.
func _list(numbers: Array[float]) -> String:
	var stats: Array[String] = [tr("STAT_DAMAGE"), tr("STAT_HEALTH"), tr("STAT_SPEED")]
	stats.append_array([tr("STAT_ATTACK_SPEED"), tr("STAT_REACH"), tr("STAT_ARMOR")])
	var parts := PackedStringArray()
	for index in numbers.size():
		if not is_zero_approx(numbers[index]):
			var sign_text := "+" if numbers[index] > 0.0 else ""
			var unit := "%" if index == Item.Stat.ATTACK_SPEED else ""
			var amount := sign_text + _number(numbers[index]) + unit
			parts.append("%s %s" % [amount, stats[index]])
	return ", ".join(parts)


## A whole number has no decimals.
static func _number(value: float) -> String:
	if is_equal_approx(value, roundf(value)):
		return str(roundi(value))
	return String.num(value, 2)
