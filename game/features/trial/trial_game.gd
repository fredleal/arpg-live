extends Node
## The companion prototype: one tap for the weapon when there is more than one, one for the
## companion, one for the element of the hero, the run, and then how it went with a button to play
## again.

const RUN: PackedScene = preload("res://features/trial/trial_run.tscn")
const COMPANIONS: Array[String] = ["fairy", "robot", "healer"]
const ELEMENTS: Array[String] = ["water", "lightning", "fire"]

var weapons := Weapons.all()
## Where the hints of the prototype are remembered, apart from the game. Empty shows none.
var hints_path := "user://trial_hints.json"

var _weapon: Weapon = Trial.SWORD
## Goes up with every run, so that no two are the same and a robot can tell them apart.
var _seed := 0
var _run: TrialRun

@onready var _shade: Control = $Layer/Shade
@onready var _rows: MenuRows = $Layer/Shade/Center/Rows


func _ready() -> void:
	choose_weapon()


## With only one weapon there is nothing to ask.
func choose_weapon() -> void:
	if _run != null:
		_run.queue_free()
		_run = null
	if weapons.size() == 1:
		_choose_companion(weapons[0])
		return
	_open("TRIAL_WEAPON")
	for weapon: Weapon in weapons:
		var name := weapon.resource_path.get_file().get_basename().capitalize()
		_rows.add_button(name, weapon.title, _choose_companion.bind(weapon))
	_focus_first()


func _choose_companion(weapon: Weapon) -> void:
	_weapon = weapon
	_open("TRIAL_COMPANION")
	for name: String in COMPANIONS:
		var choose := _choose_element.bind(name)
		_rows.add_button(name.capitalize(), "TRIAL_" + name.to_upper(), choose)
	_focus_first()


func _choose_element(companion: String) -> void:
	_open("TRIAL_ELEMENT")
	for index in ELEMENTS.size():
		var element := (index + 1) as ElementState.Element
		var choose := _play.bind(companion, element)
		_rows.add_button(
			ELEMENTS[index].capitalize(), "TRIAL_" + ELEMENTS[index].to_upper(), choose
		)
	_focus_first()


func _play(companion: String, element: ElementState.Element) -> void:
	_shade.hide()
	_seed += 1
	_run = RUN.instantiate()
	add_child(_run)
	(_run.get_node("Hints") as Hints).path = hints_path
	_run.ended.connect(_show_end)
	var stats: CompanionStats = load("res://features/companion/%s.tres" % companion)
	_run.begin(stats, element, _weapon, _seed)


func _show_end(result: Outcome.Result, ticks: int, reactions: int) -> void:
	_open("YOU_WON" if result == Outcome.Result.WON else "YOU_LOST")
	_rows.add_text(tr("RUN_TIME") % RunText.time(ticks))
	_rows.add_text(tr("TRIAL_REACTIONS") % reactions)
	# A player still attacking would not read the end, so its button comes a moment later.
	await get_tree().create_timer(DeafTime.SECONDS).timeout
	_rows.add_button("Again", "TRIAL_AGAIN", choose_weapon)
	_focus_first()


func _open(title: String) -> void:
	_rows.clear()
	_rows.add_text(title)
	_shade.show()


func _focus_first() -> void:
	(_rows.find_children("*", "Button", false, false)[0] as Button).grab_focus()
