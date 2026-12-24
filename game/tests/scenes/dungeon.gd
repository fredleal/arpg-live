extends Control
## Draws the dungeon of one seed, and prints an error if this platform makes other dungeons than the
## unit tests expect.

const RULES: DungeonRules = preload("res://features/dungeon/dungeon.tres")
const SEED := 1
const FINGERPRINT := "614bc91ad6d0e5f2e427c4bfceb3a424a4580c5ab8a5bced04c692d3e6680516"
const COLORS: Dictionary[String, Color] = {
	".": Color(0.35, 0.37, 0.45),
	"S": Color(0.3, 0.85, 0.4),
	"X": Color(0.95, 0.8, 0.25),
	"e": Color(0.9, 0.3, 0.3),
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
