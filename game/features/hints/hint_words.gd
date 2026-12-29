class_name HintWords
extends RefCounted
## The words of a hint in the language of the game, with the control of the device in use.


static func of(id: String, device: HintDevice.Kind, moment: HintMoment) -> String:
	var hint := HintRules.Hint.get(id.get_slice("_", 0)) as HintRules.Hint
	var words := _tr(HintRules.key(hint, device))
	if hint == HintRules.Hint.OPENED:
		var skill := id.substr(id.find("_") + 1)
		var does := _tr("HINT_DOES_" + skill)
		return words % [does, _control(device, _slot_of(moment.hero, skill))]
	if hint == HintRules.Hint.SKILL:
		return words % _control(device, moment.ready_slot)
	return words


## The number on the button, or the key or gamepad button of the slot (`HeroSkills`).
static func _control(device: HintDevice.Kind, slot: int) -> String:
	if device == HintDevice.Kind.TOUCH:
		return str(slot + 1)
	var control := ControlKeys.of(device, HeroSkills.KEYS[slot], HeroSkills.PAD[slot])
	# The short label of the button would read as an arrow key in a sentence.
	return _tr("HINT_RIGHT_CLICK" if control == "KEY_RIGHT_CLICK" else control)


static func _slot_of(hero: SimActor, skill: String) -> int:
	for slot in hero.stats.skills.size():
		if hero.stats.skills[slot].command_name() == skill:
			return slot
	return 0


static func _tr(key: String) -> String:
	return str(TranslationServer.translate(key))
