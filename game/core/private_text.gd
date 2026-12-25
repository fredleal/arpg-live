class_name PrivateText
extends RefCounted
## Takes out of a message what could tell who or where the player is: addresses, emails and paths
## of the computer. `res://` and `user://` paths are of the game, so they stay.

## What to find, and what replaces it. A path may have spaces, so the rest of the line goes.
const RULES: Dictionary[String, String] = {
	"\\b(?!res:|user:)[A-Za-z][A-Za-z0-9+.-]*://[^\\s'\"]+": "<address>",
	"[\\w.+-]+@[\\w-]+(\\.[\\w-]+)+": "<address>",
	"\\b(\\d{1,3}\\.){3}\\d{1,3}(:\\d+)?\\b": "<address>",
	"\\b([0-9A-Fa-f]{0,4}:){3,7}[0-9A-Fa-f]{0,4}": "<address>",
	# A short IPv6 address, with `::`. It needs a digit, so that `Face::add` stays.
	(
		"(?<!\\w)(?<![0-9A-Fa-f:]:)(?=[0-9A-Fa-f:]*\\d)"
		+ "([0-9A-Fa-f]{1,4}(:[0-9A-Fa-f]{1,4})*)?::"
		+ "([0-9A-Fa-f]{1,4}(:[0-9A-Fa-f]{1,4})*)?(?![\\w:])"
	):
	"<address>",
	# A path of Windows, of a share or of Unix.
	"(\\b[A-Za-z]:[\\\\/]|\\\\\\\\" + "|(?<![\\w/.<])~?/(?=[\\w.])).*": "<path>",
}


## Also puts the message on one line.
static func hide(text: String) -> String:
	var clean := " ".join(text.split("\n", false))
	for pattern: String in RULES:
		clean = RegEx.create_from_string(pattern).sub(clean, RULES[pattern], true)
	return clean
