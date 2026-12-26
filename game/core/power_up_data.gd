class_name PowerUpData
extends RefCounted
## The power-ups of a run as plain data, in both directions. The format is in `docs/scenarios.md`.

const EFFECTS: Array[String] = ["stat", "kindle", "spread", "trail", "twin"]
const OPTIONAL_KEYS: Array[String] = ["stat", "amount", "multiply", "reach"]


static func read_into(simulation: Simulation, data: Dictionary, check: DataCheck) -> void:
	if data.has("power_ups"):
		simulation.power_ups.deck = read(data["power_ups"], check)


static func read(value: Variant, check: DataCheck) -> PowerUpDeck:
	var data := check.object(value, "power_ups", ["offer_ticks", "table"], ["after_waves"])
	var deck := PowerUpDeck.new()
	deck.after_waves = data.has("after_waves") and check.boolean(data, "after_waves", "power_ups")
	for tick: Variant in check.list(data, "offer_ticks", "power_ups"):
		if tick is float or tick is int:
			deck.offer_ticks.append(int(tick))
		else:
			check.fail("power_ups", "'offer_ticks' must be ticks")
	for entry: Variant in check.list(data, "table", "power_ups"):
		deck.cards.append(_read_card(entry, check))
	return deck


static func write(deck: PowerUpDeck) -> Dictionary:
	var data := {"offer_ticks": Array(deck.offer_ticks), "table": deck.cards.map(_write_card)}
	# Left out when off, so that older recordings are written as before.
	if deck.after_waves:
		data["after_waves"] = true
	return data


static func _read_card(value: Variant, check: DataCheck) -> PowerUp:
	var data := check.object(value, "power-up", ["name", "effect"], OPTIONAL_KEYS)
	var card := PowerUp.new()
	card.title = str(data.get("name"))
	var effect := EFFECTS.find(str(data.get("effect")))
	if effect < 0:
		check.fail("power-up", "unknown effect")
	card.effect = maxi(effect, 0) as PowerUp.Effect
	if card.effect == PowerUp.Effect.STAT:
		_read_stat(card, data, check)
	card.reach = check.number(data, "reach", "power-up")
	check.at_least(data, "reach", 0, "power-up")
	return card


static func _read_stat(card: PowerUp, data: Dictionary, check: DataCheck) -> void:
	var names := Item.Stat.values().map(Item.stat_name)
	var stat := names.find(str(data.get("stat")))
	if stat < 0:
		check.fail("power-up", "'stat' must be one of %s" % ", ".join(names))
	card.stat = maxi(stat, 0) as Item.Stat
	card.amount = check.number(data, "amount", "power-up")
	card.multiply = data.has("multiply") and check.boolean(data, "multiply", "power-up")


static func _write_card(card: PowerUp) -> Dictionary:
	var data := {"name": card.title, "effect": EFFECTS[card.effect]}
	if card.effect == PowerUp.Effect.STAT:
		data["stat"] = Item.stat_name(card.stat)
		data["amount"] = card.amount
		if card.multiply:
			data["multiply"] = true
	if card.reach > 0.0:
		data["reach"] = card.reach
	return data
