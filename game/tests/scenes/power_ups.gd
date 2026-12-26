extends "res://tests/scenes/surround.gd"
## The choice of one of three power-ups, against five enemies. It opens on the first offer: choose
## by tap, click, arrow keys or gamepad. A second offer comes 10 seconds later.

const DECK: PowerUpDeck = preload("res://features/power_ups/power_ups.tres")
const REACTIONS: ReactionTable = preload("res://features/elements/reactions.tres")
## Ten seconds after the first one.
const AGAIN_TICKS := 600


func _ready() -> void:
	super()
	_world.paused = false
	_world.step()
	($PowerUpChoice as PowerUpChoice).follow(_world)


func _before_opening() -> void:
	var simulation := _world.simulation
	simulation.reactions = REACTIONS
	simulation.power_ups.deck = DECK.duplicate()
	var first := OPENING_TICKS + 1
	simulation.power_ups.deck.offer_ticks = PackedInt32Array([first, first + AGAIN_TICKS])
