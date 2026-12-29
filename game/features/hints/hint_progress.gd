class_name HintProgress
extends RefCounted
## Tells from the state of the hero which things of the hints the player has just done.

## In meters. A shorter walk may be a slip of the finger.
const WALK := 2.0

var _hero: SimActor
var _at: Vector2
var _walked := 0.0
var _potions := 0
var _since := 0
var _chosen := 0
var _filled := 0
var _ready_at: Dictionary[String, int] = {}
## The same for the quick ability.
var _quick_ready := 0
## The dash from before the watching began, which does not count.
var _dash: Dash


## The ids of the hints (`HintRules`) whose thing the hero does now, or did since the last call.
func done_by(hero: SimActor) -> Array[String]:
	if hero != _hero:
		_begin(hero)
	if hero.order == SimActor.Order.MOVE:
		_walked += _at.distance_to(hero.position)
	var done := {
		HintRules.Hint.STRIDE: _struck_on_the_move(hero),
		HintRules.Hint.WALK: _walked >= WALK,
		HintRules.Hint.ATTACK: hero.order == SimActor.Order.ATTACK or hero.chosen != _chosen,
		HintRules.Hint.DASH: hero.dash != _dash,
		HintRules.Hint.QUICK: hero.quick_ready != _quick_ready,
		# Only a drink takes a potion away.
		HintRules.Hint.DRINK: hero.potions < _potions,
	}
	_at = hero.position
	_potions = hero.potions
	_chosen = hero.chosen
	var result: Array[String] = []
	for hint: HintRules.Hint in done:
		if done[hint]:
			result.append(HintRules.id(hint))
	for skill: String in _used_skills(hero):
		result.append(HintRules.id(HintRules.Hint.SKILL))
		result.append(HintRules.id(HintRules.Hint.OPENED, skill))
	return result


## A use starts a wait, or empties the charge.
func _used_skills(hero: SimActor) -> Array[String]:
	var used: Array[String] = []
	for skill: CommandAbility in hero.stats.skills:
		var name := skill.command_name()
		var waits: int = hero.ready_at.get(name, 0)
		var emptied := skill.kills_to_fill() > 0 and hero.filled < _filled
		if waits > _ready_at.get(name, 0) or emptied:
			used.append(name)
	_ready_at = hero.ready_at.duplicate()
	_filled = hero.filled
	return used


func _struck_on_the_move(hero: SimActor) -> bool:
	var walks := hero.order == SimActor.Order.MOVE
	var struck := walks and hero.last_attack_tick > _since
	_since = maxi(_since, hero.last_attack_tick)
	return StrideRules.strides(hero) and struck


## Watches another hero from here on.
func _begin(hero: SimActor) -> void:
	_hero = hero
	_at = hero.position
	_walked = 0.0
	_potions = hero.potions
	_dash = hero.dash
	_quick_ready = hero.quick_ready
	_since = hero.last_attack_tick
	_chosen = hero.chosen
	_filled = hero.filled
	_ready_at = hero.ready_at.duplicate()
