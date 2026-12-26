class_name ElementState
extends RefCounted
## What the elements have left on one actor: its mark, and what a reaction does to it. Each lasts
## until its tick, without that tick (`ElementRules`).

enum Element { NONE, WATER, LIGHTNING, FIRE }

var mark := Element.NONE
var mark_until: int
var frozen_until: int
## Stunned by a reaction. The stun of a charger is in `Charge`.
var shocked_until: int
var blind_until: int
## The reaction that burns it, or null. Only with the next three.
var burn: Reaction
var burn_by: int
var burn_next: int
var burn_until: int
