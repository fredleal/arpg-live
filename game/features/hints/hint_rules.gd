class_name HintRules
extends RefCounted
## Which hint is useful now. A hint is known by its id, a text: the name of its kind, and for a
## newly opened skill also the name of the skill.

enum Hint { WALK, ATTACK, DASH, DRINK, QUICK, STRIDE, SKILL, EXIT, OPENED }

## No hint.
const NONE := ""
## The share of its health below which a hero is hurt enough to drink.
const HURT := 0.6
## So many enemies within `NEAR` meters are a reason to use a skill.
const CROWD := 3
const NEAR := 6.0


## `skill` names the skill of `Hint.OPENED`.
static func id(hint: Hint, skill := "") -> String:
	var name: String = Hint.keys()[hint]
	return name if skill.is_empty() else "%s_%s" % [name, skill]


## The id of the most urgent hint of the `moment` that is not in `skipped`.
static func wanted(skipped: Dictionary, moment: HintMoment) -> String:
	var hero := moment.hero
	var hurt := hero.health.current < hero.health.maximum * HURT
	var useful: Array[String] = []
	if moment.warned and hero.stats.dash != null:
		useful.append(id(Hint.DASH))
	if hurt and hero.potions > 0:
		useful.append(id(Hint.DRINK))
	for skill: String in moment.opened:
		useful.append(id(Hint.OPENED, skill))
	if moment.ready_slot >= 0 and moment.near >= CROWD:
		useful.append(id(Hint.SKILL))
	if moment.in_view and StrideRules.strides(hero):
		useful.append(id(Hint.STRIDE))
	if moment.in_view:
		useful.append(id(Hint.ATTACK))
	if moment.exit_known:
		useful.append(id(Hint.EXIT))
	useful.append(id(Hint.WALK))
	for each: String in useful:
		if not skipped.has(each):
			return each
	return NONE


## The key of the text of a hint in `texts.csv`.
static func key(hint: Hint, device: HintDevice.Kind) -> String:
	return "HINT_%s_%s" % [Hint.keys()[hint], HintDevice.Kind.keys()[device]]
