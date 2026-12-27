class_name HeroSkills
extends CanvasLayer
## The bar of the four skills of the hero: each with its icon, its key or gamepad button, its
## cooldown or charge and its lock. A button, a key or the gamepad asks for the skill.

const ICONS := "res://features/abilities/icons/"
## What the bar shows for each slot, by the device in use.
const KEYS: Array[String] = ["1", "2", "3", "4"]
const PAD: Array[String] = ["B", "LT", "L3", "R3"]

@export var orders: HeroOrders

var _device := HintDevice.first()


func _ready() -> void:
	# Without its hero it has nothing to draw, as on the title screen, which pauses the game.
	visible = false
	for slot in range(1, get_child_count() + 1):
		_button(slot).pressed.connect(use.bind(slot))


func _input(event: InputEvent) -> void:
	_device = HintDevice.of(event, _device)


func _unhandled_input(event: InputEvent) -> void:
	for slot in range(1, get_child_count() + 1):
		if event.is_action_pressed("skill_%d" % slot):
			use(slot)
			# B is also the way back of a test scene.
			get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	var hero := _usable_actor()
	visible = hero != null
	if hero == null:
		return
	for slot in range(1, get_child_count() + 1):
		_show(_button(slot), hero, slot)


## Asks for the skill of `slot`. The rules ignore it when it is locked or not ready.
func use(slot: int) -> void:
	if _usable_actor() != null:
		orders.skill(slot)


func _show(button: SkillButton, hero: SimActor, slot: int) -> void:
	button.visible = slot <= hero.stats.skills.size()
	if not button.visible:
		return
	var skill := hero.stats.skills[slot - 1]
	button.icon = _icon(skill.command_name())
	button.title = str(slot)
	button.key = _key(slot)
	button.locked = slot > hero.open_skills
	var needed := skill.kills_to_fill()
	button.fills = needed > 0
	if button.fills:
		button.show_cooldown(maxi(needed - hero.filled, 0), needed)
		return
	var ready: int = hero.ready_at.get(skill.command_name(), 0)
	var left := maxi(ready - orders.world.simulation.tick_count, 0)
	button.show_cooldown(left, skill.full_wait(hero))


func _key(slot: int) -> String:
	match _device:
		HintDevice.Kind.KEYS:
			return KEYS[slot - 1]
		HintDevice.Kind.PAD:
			return PAD[slot - 1]
	return ""


## Null for a skill without a picture: the button then shows its slot.
func _icon(skill: String) -> Texture2D:
	var path := ICONS + skill + ".svg"
	return load(path) if ResourceLoader.exists(path) else null


func _button(slot: int) -> SkillButton:
	return get_child(slot - 1) as SkillButton


## The hero, or null without one that has skills: no run yet, or a run that is over.
func _usable_actor() -> SimActor:
	if orders.world == null or orders.hero() == null or orders.is_over():
		return null
	return orders.hero() if not orders.hero().stats.skills.is_empty() else null
