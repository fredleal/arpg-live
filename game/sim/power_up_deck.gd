class_name PowerUpDeck
extends Resource
## The power-ups of a run and when they are offered, so that both are data.

## An offer is made at the end of each of these ticks.
@export var offer_ticks: PackedInt32Array
## Also offers when a wave of a room is over, unless it was the last one.
@export var after_waves: bool
## A choice names a card by its place here, from 1.
@export var cards: Array[PowerUp]
