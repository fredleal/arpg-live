class_name TitleMusic
extends Node
## Plays the guitar of the town on the title, on the screens before a run and in the square, in
## place of the music of the fight.

const PIECE := preload("res://features/sound/town_theme.ogg")
const BEFORE_A_RUN: Array = [
	GameMenu.Screen.TITLE, GameMenu.Screen.CHOICE, GameMenu.Screen.SEED, GameMenu.Screen.LINK
]
## These keep what was heard where they were opened.
const EITHER: Array = [GameMenu.Screen.OPTIONS, GameMenu.Screen.ABOUT]

@export var menu: GameMenu
@export var town: Town
@export var sounds: FightSounds

var music := PlaceMusic.new(PIECE)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(music)
	sounds.music().hidden_changed.connect(music.set_hidden)


func _process(_delta: float) -> void:
	follow()


## Asks the menu and the sounds where the player is and whether they want sound.
func follow() -> void:
	# The test scenes made of the game free their menu.
	if is_instance_valid(menu) and not menu.screen in EITHER:
		music.there = menu.screen in BEFORE_A_RUN or town.is_open()
		sounds.music().set_away(music.there)
	music.on = sounds.is_on()
