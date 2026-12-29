class_name DeathDice
## The dice of death: what the demon who brings the hero back takes or gives. It changes only the
## save it gets, and draws from a stream of its own, so that no dungeon changes.

const TABLE: DiceTable = preload("res://features/death_dice/dice.tres")
## Keeps the stream of the dice apart from those of dungeons, which begin at their seed.
const STREAM := 1 << 40
## The results that take nothing from the hero.
const HARMLESS: Array[String] = ["escaped", "alms", "pact"]


## Whether leaving `run` now is paid for: the hero has died, or an enemy hunts it.
static func costs(run: Simulation) -> bool:
	return run.actor(Outcome.HERO).health.is_dead() or is_hunted(run)


static func is_hunted(run: Simulation) -> bool:
	return run.actors().any(
		func(each: SimActor) -> bool:
			return (
				each.prey == Outcome.HERO
				and each.memory != SimActor.Memory.NONE
				and not each.health.is_dead()
			)
	)


## The stream of the death number `death` in the dungeon of `seed_value`.
static func stream(seed_value: int, death: int) -> Rng:
	return Rng.new(STREAM + seed_value * 1000 + death)


## One result of `odds`, each as often as its weight.
static func draw(odds: Dictionary, rng: Rng) -> String:
	var weights := PackedInt32Array(odds.values())
	return odds.keys()[rng.pick_weighted(weights)]


## Counts a death of the hero of `save` and rolls for it, in the dungeon of `seed_value`.
static func die(save: PlayerSave, seed_value: int) -> void:
	save.death.deaths += 1
	var free := save.death.deaths <= TABLE.free_deaths
	var odds := TABLE.odds.duplicate()
	if free:
		for result: String in TABLE.odds:
			if result not in HARMLESS:
				odds.erase(result)
	var rng := stream(seed_value, save.death.deaths)
	apply(draw(odds, rng), save, rng)
	save.death.fate["free"] = free


## Gives `save` the result `drawn`, and keeps what happened as its fate, which the town shows. A
## result that is not possible is an escape: so are the thief and the pact, which are not built.
static func apply(drawn: String, save: PlayerSave, rng: Rng) -> void:
	var fate := {"result": "escaped", "amount": 0, "item": "", "free": false}
	match drawn:
		"purse":
			_tear(save, fate)
		"cracked":
			_crack(save, rng, fate)
		"alms":
			fate.result = drawn
			fate.amount = rng.range_int(TABLE.alms_min, TABLE.alms_max)
			save.purse.gold += fate.amount
	save.death.fate = fate


static func _tear(save: PlayerSave, fate: Dictionary) -> void:
	var lost := save.purse.gold * TABLE.purse_percent / 100
	if lost > 0:
		save.purse.gold -= lost
		fate.result = "purse"
		fate.amount = lost


## Draws one worn item: a whole one cracks, and a cracked one breaks and is lost.
static func _crack(save: PlayerSave, rng: Rng, fate: Dictionary) -> void:
	if save.worn.is_empty():
		return
	var index := rng.range_int(0, save.worn.size() - 1)
	# A copy: the item may be the one of the run, or of a drop table.
	var item: Item = save.worn[index].duplicate()
	fate.item = item.title
	if item.cracked:
		fate.result = "broken"
		save.worn.remove_at(index)
	else:
		fate.result = "cracked"
		item.cracked = true
		save.worn[index] = item
