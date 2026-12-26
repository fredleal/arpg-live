extends Control
## The notice of a refused save, as the game shows it.


func _ready() -> void:
	SaveNews.forget()
	SaveNews.add(SaveNews.SET_ASIDE)
