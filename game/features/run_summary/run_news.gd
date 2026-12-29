class_name RunNews
extends RefCounted
## What stays after a run, in words: the items found in it that the hero wears, and what it opened.


## `before` are the items worn as the run began. `keeps` is false for a run of which nothing is
## kept, such as one of a chosen seed.
static func lines(
	before: Array[Item], hero: SimActor, keeps: bool, first_run: bool
) -> PackedStringArray:
	var news := PackedStringArray()
	var found := PackedStringArray()
	for item: Item in hero.worn_items():
		if keeps and not before.any(_same.bind(item)):
			found.append(ItemText.new().title(item))
	if not found.is_empty():
		news.append(TranslationServer.translate("YOU_KEEP") % ", ".join(found))
	if first_run and not hero.stats.skills.is_empty():
		news.append(TranslationServer.translate("SKILLS_OPENED"))
	return news


## By what it is: a kept run reads its items anew.
static func _same(one: Item, other: Item) -> bool:
	return one.title == other.title and one.bonuses == other.bonuses
