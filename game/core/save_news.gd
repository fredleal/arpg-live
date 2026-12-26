class_name SaveNews
extends RefCounted
## What the player has to be told about the save. Each news is told once in a visit.

## Keys of `texts.csv`.
const SET_ASIDE := "SAVE_SET_ASIDE"
const NOT_KEPT := "SAVE_NOT_KEPT"

static var _waiting: Array[String] = []
static var _known: Array[String] = []


static func add(news: String) -> void:
	if not _known.has(news):
		_known.append(news)
		_waiting.append(news)


## The next news that nobody was told, or "".
static func take() -> String:
	return "" if _waiting.is_empty() else _waiting.pop_front()


## As at the start of a visit. For tests.
static func forget() -> void:
	_waiting.clear()
	_known.clear()
