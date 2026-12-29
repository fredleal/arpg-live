class_name ScreenLayout
extends CanvasLayer
## Gives the screen of the published game the layout of the last input, or the one chosen in the
## options: one for mouse, keys and gamepad, and one for touch (ADR 0073). It only places and hides.

## "" follows the last input. `GameOptions.apply` sets it.
static var choice := ""

var _device := HintDevice.first()
var _places := ComputerPlaces.new()
var _touch := TouchPlaces.new()

@onready var _game := get_parent()
@onready var _health: HeroHealth = $Health
@onready var _edge: LowHealthEdge = $Edge
@onready var _stick: TouchStick = $Stick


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
	var screen := get_viewport().get_visible_rect().size
	# The other layout lets go first, so that each one remembers where the scene had a control.
	if computer:
		_touch.restore()
		_places.place(_game, screen)
	else:
		_places.restore()
		_touch.place(_game, screen)
	_show_extras(computer)
	_show_health(computer, fight)
	_stick.follow(null if computer else _game.get_node("TouchMoves"))
	($PickupLine as PickupLine).listens = fight


## The attack button is for touch. What left the screen of the fight is in the pause.
func _show_extras(computer: bool) -> void:
	(_game.get_node("Attack/Button") as Control).visible = not computer
	for path: String in [
		"FightSounds/Buttons/Sound",
		"LootView/Hud/Panel",
		"Hud/HeroHealth",
		"Hud/Seed",
		"Hud/Shake",
	]:
		(_game.get_node(path) as Control).visible = false
	for child: Node in _game.get_node("World").get_children():
		if child is DeveloperPanel:
			(child.get_node("Toggle") as Control).visible = false
	var potion: PotionButton = _game.get_node("PotionButton")
	potion.slot = true
	potion.rounded = not computer
	# Also while the pause is open, when the potion does not look for itself.
	potion.refresh()


func _show_health(computer: bool, fight: bool) -> void:
	var orders: HeroOrders = _game.get_node("HeroOrders")
	var hero := orders.hero() if fight and orders.world != null else null
	var screen := get_viewport().get_visible_rect().size
	var place := ComputerPlaces.health(screen) if computer else TouchPlaces.health()
	_health.show_health(hero.health if hero else null, place)
	_edge.low = hero != null and HeroHealth.is_low(hero.health) and not orders.is_over()
