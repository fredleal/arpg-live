class_name LinkQuestion
extends MenuRows
## Asks, for a `?seed=` link opened while a run is kept: go on with that run, or play the seed of
## the link, which ends it.


## Playing the link ends the kept run: one that is hunted rolls the dice of death, and says so.
func _ready() -> void:
	var above := get_parent()
	while not above is GameMenu:
		above = above.get_parent()
	var keeper: RunKeeper = above.get_parent().get_node_or_null("RunKeeper")
	if keeper != null and keeper.is_hunted((above as GameMenu).link_class):
		_say("Hunted", "LEAVE_HUNTED", 28)
		move_child(get_node("Hunted"), get_node("PlayLink").get_index())


func _init(go_on: Callable, play_link: Callable) -> void:
	_say("Left", "RUN_LEFT", 40)
	add_button("Continue", "CONTINUE_RUN", go_on)
	_say("Warning", "LINK_ENDS_RUN", 28)
	add_button("PlayLink", "PLAY_LINK_SEED", play_link)


## `?seed=`, `?class=` and `?scene=` go straight to the run.
static func skips_title(address_query: String) -> bool:
	return ["seed", "class", "scene"].any(
		func(key: String) -> bool:
			return not BrowserAddress.parameter(address_query, key).is_empty()
	)


## The screen that the published game begins on. A link starts at once, unless a run is kept: then
## a seed asks here, and a class alone shows the title, so that neither replaces it unasked.
static func first_screen(address_query: String, is_kept: bool) -> GameMenu.Screen:
	if not skips_title(address_query):
		return GameMenu.Screen.TITLE
	var seeded := not BrowserAddress.parameter(address_query, "seed").is_empty()
	if not is_kept or not BrowserAddress.parameter(address_query, "scene").is_empty():
		return GameMenu.Screen.NONE
	if seeded:
		return GameMenu.Screen.LINK
	return GameMenu.Screen.TITLE


func _say(label_name: String, text: String, size_of_font: int) -> void:
	var said := add_text(text, size_of_font)
	said.name = label_name
	said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
