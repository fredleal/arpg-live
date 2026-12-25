class_name Language
extends Node
## The language of the game: Godot takes it from the browser or the system, and `?lang=pt` or
## `?lang=en` in the address choose another. The texts are in `texts.csv`.

const CHOICES: Array[String] = ["en", "pt"]


func _ready() -> void:
	if OS.has_feature("web"):
		choose(BrowserAddress.new().query())


static func choose(address_query: String) -> void:
	var asked := BrowserAddress.parameter(address_query, "lang")
	if asked in CHOICES:
		TranslationServer.set_locale(asked)
