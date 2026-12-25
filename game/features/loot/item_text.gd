class_name ItemText
extends RefCounted
## What an item adds, in words, and how one on the floor compares with the worn one of its kind.

enum Verdict { BETTER, WORSE, MIXED, SAME }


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


static func _numbers(item: Item) -> Array[float]:
	if item == null:
		return [0.0, 0.0, 0.0]
	return [float(item.damage), float(item.max_health), item.speed]


static func _changes(found: Item, worn: Item) -> Array[float]:
	var changes := _numbers(found)
	var old := _numbers(worn)
	for index in changes.size():
		changes[index] -= old[index]
	return changes


## Numbers at 0 are left out.
func _list(numbers: Array[float]) -> String:
	var stats: Array[String] = [tr("STAT_DAMAGE"), tr("STAT_HEALTH"), tr("STAT_SPEED")]
	var parts := PackedStringArray()
	for index in numbers.size():
		if not is_zero_approx(numbers[index]):
			var sign_text := "+" if numbers[index] > 0.0 else ""
			parts.append("%s%s %s" % [sign_text, _number(numbers[index]), stats[index]])
	return ", ".join(parts)


## A whole number has no decimals.
static func _number(value: float) -> String:
	if is_equal_approx(value, roundf(value)):
		return str(roundi(value))
	return String.num(value, 2)
