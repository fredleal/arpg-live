class_name PowerUpDeck
extends Resource
## The power-ups of a run and when they are offered, so that both are data.

## An offer is made at the end of each of these ticks.
@export var offer_ticks: PackedInt32Array
## A choice names a card by its place here, from 1.
@export var cards: Array[PowerUp]
