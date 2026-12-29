class_name ScreenLayout
extends CanvasLayer
## Gives the screen of the published game the layout of the last input, or the one chosen in the
## options: one for mouse, keys and gamepad, and one for touch (ADR 0073). It only places and hides.

## "" follows the last input. `GameOptions.apply` sets it.
static var choice := ""

var _device := HintDevice.first()
var _places := ComputerPlaces.new()

@onready var _game := get_parent()
@onready var _health: HeroHealth = $Health
@onready var _edge: LowHealthEdge = $Edge


static func is_computer(chosen: String, device: HintDevice.Kind) -> bool:
	if chosen.is_empty():
		return device != HintDevice.Kind.TOUCH
	return chosen == "computer"


func _input(event: InputEvent) -> void:
	_device = HintDevice.of(event, _device)


func _process(_delta: float) -> void:
	var menu := _game.get_node_or_null("Menu")
	# The test scenes made of the game have no menu, and keep what they show and hide.
	if menu == null or menu.is_queued_for_deletion():
		return
	var computer := is_computer(choice, _device)
	var fight := not (_game.get_node("Town") as Town).is_open()
	if computer:
		_places.place(_game, get_viewport().get_visible_rect().size)
	else:
		_places.restore()
	_show_extras(computer, fight)
	_show_health(computer and fight)
	($PickupLine as PickupLine).listens = computer and fight


## What the touch layout has on the screen and the computer one keeps in the pause.
func _show_extras(computer: bool, fight: bool) -> void:
	for path: String in ["Attack/Button", "FightSounds/Buttons/Sound", "LootView/Hud/Panel"]:
		(_game.get_node(path) as Control).visible = not computer
	for path: String in ["Hud/HeroHealth", "Hud/Seed", "Hud/Shake"]:
		(_game.get_node(path) as Control).visible = not computer and fight
	for child: Node in _game.get_node("World").get_children():
		if child is DeveloperPanel:
			(child.get_node("Toggle") as Control).visible = not computer
	var potion: PotionButton = _game.get_node("PotionButton")
	potion.slot = computer
	# Also while the pause is open, when the potion does not look for itself.
	potion.refresh()


func _show_health(shown: bool) -> void:
	var orders: HeroOrders = _game.get_node("HeroOrders")
	var hero := orders.hero() if shown and orders.world != null else null
	var screen := get_viewport().get_visible_rect().size
	_health.show_health(hero.health if hero else null, ComputerPlaces.health(screen))
	_edge.low = hero != null and HeroHealth.is_low(hero.health) and not orders.is_over()
