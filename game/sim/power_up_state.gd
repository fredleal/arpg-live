class_name PowerUpState
extends RefCounted
## The power-ups of one run: what can be offered, what is offered now and what was taken.

## Without it there are no power-ups.
var deck: PowerUpDeck
## Places of cards in the deck, from 1. While there are any, the run stands still.
var offered: Array[int] = []
## In the order they were taken.
var taken: Array[int] = []
