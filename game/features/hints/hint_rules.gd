class_name HintRules
extends RefCounted
## Which hint of the first run is useful now. A set of hints is a number with one bit for each.

enum Hint { WALK, ATTACK, DASH, DRINK, QUICK, STRIDE }

## No hint.
const NONE := -1
const ALL := 63
## In meters. An enemy this close is a reason to use the quick ability.
const NEAR := 2.0
## In meters. An enemy this close is a reason to dash.
const DANGER := 3.5
## The share of its health below which a hero is hurt enough to drink.
const HURT := 0.6


static func bit(hint: Hint) -> int:
	return 1 << hint


## `closest` is how far the closest enemy is, in meters, and `in_view` whether one is on screen.
static func wanted(done: int, hero: SimActor, closest: float, in_view: bool) -> int:
	var hurt := hero.health.current < hero.health.maximum * HURT
	var useful := {
		Hint.DRINK: hurt and hero.potions > 0,
		Hint.STRIDE: in_view and StrideRules.strides(hero),
		Hint.ATTACK: in_view,
		Hint.QUICK: hero.stats.quick != null and closest <= NEAR,
		Hint.DASH: hero.stats.dash != null and closest <= DANGER,
		Hint.WALK: true,
	}
	for hint: Hint in useful:
		if useful[hint] and not done & bit(hint):
			return hint
	return NONE


## The key of the text of a hint in `texts.csv`.
static func key(hint: Hint, device: HintDevice.Kind) -> String:
	return "HINT_%s_%s" % [Hint.keys()[hint], HintDevice.Kind.keys()[device]]
