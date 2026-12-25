extends Control
## Draws the dungeon of one seed, and prints an error if this platform makes other dungeons than the
## unit tests expect.

const RULES: DungeonRules = preload("res://features/dungeon/dungeon.tres")
const SEED := 1
const FINGERPRINT := "f6a8c91da1da30a1121d6f1232f36b48543200e1eb870ff35c7301e8805c6ec7"
const COLORS: Dictionary[String, Color] = {
	".": Color(0.35, 0.37, 0.45),
	"S": Color(0.3, 0.85, 0.4),
	"X": Color(0.95, 0.8, 0.25),
	"e": Color(0.9, 0.3, 0.3),
	"C": Color(0.85, 0.5, 0.15),
}

var _lines: PackedStringArray


func _ready() -> void:
	_lines = DungeonGenerator.generate(RULES, SEED).text().split("\n")
	resized.connect(queue_redraw)
	var made := DungeonGenerator.fingerprint(RULES, 20)
	if made != FINGERPRINT:
		push_error("Other dungeons on this platform: %s" % made)


func _draw() -> void:
	var tile := minf(size.x, size.y) / _lines.size()
	var corner := (size - Vector2.ONE * tile * _lines.size()) / 2
	for y in _lines.size():
		for x in _lines[y].length():
			if _lines[y][x] in COLORS:
				var area := Rect2(corner + Vector2(x, y) * tile, Vector2.ONE * tile)
				draw_rect(area, COLORS[_lines[y][x]])
