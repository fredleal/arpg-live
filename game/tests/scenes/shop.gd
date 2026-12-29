extends "res://tests/scenes/town.gd"
## The offer of a villager: the hero stands by one, with gold in a save of its own, and has talked.
## Talking again buys. It is for screenshots and for trying the two shops.

const SAVE := "user://shop_scene.json"

## The place of the villager in `TownSquare.VILLAGERS`.
@export var villager := Shop.SMITH


func _ready() -> void:
	var save := PlayerSave.new()
	save.purse.gold = 200
	save.save_file(SAVE)
	super()
	_town.shop_path = SAVE
	var side := Vector2(1, 0) if villager == Shop.SMITH else Vector2(-1, 0)
	_world.simulation.actor(_hero_id).position = TownSquare.VILLAGERS[villager] + side
	var talk: TownTalk = _town.get_node("Talk")
	talk.refresh()
	talk.talk()
