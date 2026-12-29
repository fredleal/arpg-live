class_name HeroColors
extends RefCounted
## The colors of what the hero does: cold and light, a shade for each class. Orange and yellow are
## only for the warnings of enemies, red for health, blood and a shut exit, green for healing.

const WARRIOR := Color("cfe3f2")
const ARCHER := Color("c6eef2")
const MAGE := Color("dcd6fa")
## Deeper shades, for what has to differ from the ones above without turning warm.
const DEEP := Color("8fc4f5")
const VIOLET := Color("b7a6fa")


## The shade of the class named `id`: of the warrior in a run without one.
static func of(id: String) -> Color:
	match id:
		"archer":
			return ARCHER
		"mage":
			return MAGE
	return WARRIOR
