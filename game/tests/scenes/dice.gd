extends "res://tests/scenes/town.gd"
## The screen of the dice of death over the square, with a save of its own. `&fate=` in the address
## chooses the result, such as `purse`; a second `cracked` shows the item break.

const SAVE := "user://dice_scene.json"


func _ready() -> void:
	super()
	var result := BrowserAddress.parameter(address_query, "fate")
	var save := PlayerSave.new()
	save.purse.gold = 200
	save.worn.append(load("res://features/loot/padded_coat.tres") as Item)
	DeathDice.apply(result if result in DeathDice.TABLE.odds else "cracked", save, Rng.new(1))
	save.save_file(SAVE)
	# After the town, which has no save to show here and would hide the screen.
	($FateScreen as FateScreen).show_fate.call_deferred(SAVE)
