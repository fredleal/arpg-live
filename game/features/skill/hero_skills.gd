class_name HeroSkills
extends CanvasLayer
## The bar of the four skills of the hero: each with its icon, its key or gamepad button, its
## cooldown or charge and its lock. A button, a key or the gamepad asks for the skill.

const ICONS := "res://features/abilities/icons/"
## What the bar shows for each slot, by the device in use.
const KEYS: Array[String] = ["KEY_RIGHT_CLICK", "Q", "E", "R"]
const PAD: Array[String] = ["Y", "B", "RB", "RT"]
## In screen units. A finger that moved less has only tapped.
const DRAG := 32.0

@export var orders: HeroOrders
## For the aim. Without it a skill goes to the nearest group.
@export var action: ActionMove

## The slot, from 0, that shows its number on touch because a hint names it, or -1.
var numbered := -1

var _device := HintDevice.first()
## The slots whose key or button is down: a trigger sends many events for one press.
var _down := {}


func _ready() -> void:
	# Without its hero it has nothing to draw, as on the title screen, which pauses the game.
	visible = false
	for slot in range(1, get_child_count() + 1):
		_button(slot).pressed.connect(_on_pressed.bind(slot))
		_button(slot).let_go.connect(_on_let_go.bind(slot))


func _input(event: InputEvent) -> void:
	_device = HintDevice.of(event, _device)


func _unhandled_input(event: InputEvent) -> void:
	for slot in range(1, get_child_count() + 1):
		var name := "skill_%d" % slot
		if not event.is_action(name):
			continue
		if event.is_action_pressed(name) and not _down.get(slot, false):
			use(slot, _way(event))
			# B is also the way back of a test scene.
			get_viewport().set_input_as_handled()
		_down[slot] = event.is_action_pressed(name)


func _process(_delta: float) -> void:
	var hero := _usable_actor()
	visible = hero != null
	if hero == null:
		return
	for slot in range(1, get_child_count() + 1):
		_show(_button(slot), hero, slot)


## Asks for the skill of `slot`. The rules ignore it when it is locked or not ready.
func use(slot: int, way := Vector2.ZERO) -> void:
	if _usable_actor() != null:
		orders.skill(slot, way)


## Where the player points: the right stick, or with a key or the right button the mouse.
func _way(event: InputEvent) -> Vector2:
	if action == null or _usable_actor() == null:
		return Vector2.ZERO
	var stick := action.aim()
	var pointer := event is InputEventKey or event is InputEventMouseButton
	if stick != Vector2.ZERO or not pointer:
		return stick
	var mouse := action.camera.get_viewport().get_mouse_position()
	return orders.hero().position.direction_to(FloorPoint.under(action.camera, mouse))


## A skill that takes no aim has nothing to wait for.
func _on_pressed(slot: int) -> void:
	if not _takes_aim(slot):
		use(slot)


## A button that was dragged aims that way, and a tap goes to the nearest group.
func _on_let_go(drag: Vector2, slot: int) -> void:
	if not _takes_aim(slot):
		return
	var aimed := action != null and drag.length() >= DRAG
	use(slot, action.on_floor(drag.normalized()) if aimed else Vector2.ZERO)


func _takes_aim(slot: int) -> bool:
	var hero := _usable_actor()
	if hero == null or slot > hero.stats.skills.size():
		return false
	return hero.stats.skills[slot - 1].aim_reach(hero) > 0.0


func _show(button: SkillButton, hero: SimActor, slot: int) -> void:
	button.visible = slot <= hero.stats.skills.size()
	if not button.visible:
		return
	var skill := hero.stats.skills[slot - 1]
	button.icon = _icon(skill.command_name())
	button.title = str(slot)
	button.key = _key(slot)
	button.numbered = _is_numbered(slot)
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
	if _is_numbered(slot):
		return str(slot)
	return ControlKeys.of(_device, KEYS[slot - 1], PAD[slot - 1])


func _is_numbered(slot: int) -> bool:
	return _device == HintDevice.Kind.TOUCH and slot - 1 == numbered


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
