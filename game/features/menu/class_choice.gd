class_name ClassChoice
extends VBoxContainer
## The choice of class: a card for each playable class, and under them the ways to another dungeon.
## Pressing a card starts the run.

## The player wants to play as the class of this id.
signal picked(id: String)
signal new_dungeon_asked
signal seed_asked
signal back_asked

## The room left beside and between cards that are side by side.
const GAPS := 24.0

## The class to mark: the last one played.
var marked := ""

var _cards := GridContainer.new()
var _ways := GridContainer.new()


## `after` says what a card starts, when it is not the next run of the player, or is "".
func _init(classes: Array[HeroClass], last: String, after: String = "") -> void:
	name = "Choice"
	marked = last
	add_theme_constant_override("separation", 12)
	_add_heading("CHOOSE_CLASS", 48)
	if not after.is_empty():
		_add_heading(after, 28)
	_cards.size_flags_horizontal = SIZE_SHRINK_CENTER
	add_child(_cards)
	for each: HeroClass in classes:
		var card := ClassCard.new(each)
		card.pressed.connect(picked.emit.bind(each.id()))
		_cards.add_child(card)
	_add_ways()


func _ready() -> void:
	get_viewport().size_changed.connect(_arrange)
	_arrange()


## One more line under the cards, before one is pressed.
func warn(text: String) -> void:
	_add_heading(text, 24).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func cards() -> Array[Node]:
	return _cards.get_children()


## The card of the last class, or else the first one.
func marked_card() -> ClassCard:
	var named := _cards.get_node_or_null(NodePath(marked)) if marked else null
	return named if named else _cards.get_child(0)


func _add_heading(text: String, size_of_font: int) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size_of_font)
	add_child(label)
	return label


func _add_ways() -> void:
	_ways.size_flags_horizontal = SIZE_SHRINK_CENTER
	add_child(_ways)
	for way: Array in [
		["NewDungeon", "NEW_DUNGEON", new_dungeon_asked],
		["ChooseSeed", "CHOOSE_SEED", seed_asked],
		["Back", "BACK", back_asked]
	]:
		var asked: Signal = way[2]
		var button := MenuRows.add_to(_ways, way[0], way[1], asked.emit)
		button.custom_minimum_size = Vector2(200, 68)
		button.add_theme_font_size_override("font_size", 22)


func _arrange() -> void:
	var screen := get_viewport().get_visible_rect().size
	var upright := screen.y > screen.x
	var count := _cards.get_child_count()
	_cards.columns = 1 if upright else maxi(count, 1)
	# Side by side they share the width, so that they also fit a square window.
	var share := (screen.x - GAPS) / maxi(count, 1)
	for card: ClassCard in _cards.get_children():
		card.arrange(upright, minf(share, ClassCard.WIDE.x))
	# Longer or larger texts make the buttons wider, so the grid tells what it needs.
	_ways.columns = 3
	while _ways.columns > 1 and _ways.get_combined_minimum_size().x > screen.x:
		_ways.columns -= 1
