class_name Shop
extends RefCounted
## What the two villagers sell for the gold of a class. Each purchase is one write of the save, so
## that closing the page loses neither the gold nor what it bought.

const TABLE: GoldTable = preload("res://features/gold/gold.tres")
const POTION: Item = preload("res://features/potion/healing_potion.tres")
## The villagers, by their place in `TownSquare.VILLAGERS`.
const SMITH := 0
const HEALER := 1


## The price of what `villager` sells now, or 0 when there is nothing to sell.
static func price(villager: int, save: PlayerSave) -> int:
	if villager == HEALER:
		return 0 if save.purse.potion else TABLE.potion_price
	return (
		TABLE.forge_prices[save.purse.forge] if save.purse.forge < TABLE.forge_prices.size() else 0
	)


## Returns false, and changes nothing, when there is nothing to sell or too little gold.
static func buy(villager: int, path: String) -> bool:
	var save := PlayerSave.load_file(path)
	var asked := price(villager, save)
	if asked == 0 or save.purse.gold < asked:
		return false
	save.purse.gold -= asked
	if villager == HEALER:
		save.purse.potion = true
	else:
		save.purse.forge += 1
	return save.save_file(path) == OK


## What the player reads before paying: the effect, the price and the gold, translated.
static func offer(villager: int, save: PlayerSave) -> String:
	var asked := price(villager, save)
	var have := _say("SHOP_HAVE") % save.purse.gold
	if asked == 0:
		var done := "SHOP_POTION_WAITING" if villager == HEALER else "SHOP_WEAPON_DONE"
		return "%s\n%s" % [_say(done), have]
	var effect := _say("SHOP_POTION") % asked
	if villager == SMITH:
		var level := save.purse.forge + 1
		effect = _say("SHOP_WEAPON") % [level, level * TABLE.forge_damage, asked]
	var lack := "" if save.purse.gold >= asked else " " + _say("SHOP_TOO_EXPENSIVE")
	return "%s\n%s%s" % [effect, have, lack]


static func _say(key: String) -> String:
	return String(TranslationServer.translate(key))
