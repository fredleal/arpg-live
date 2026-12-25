extends Control
## Seen from above: the ways three actors take around walls, to the closest point they can reach.

const FLOOR := [
	"................",
	".####.......#...",
	"....#.......#...",
	"....#...##..#...",
	"....#...##..#...",
	".####.......#...",
	"............####",
	"............#...",
]
## Where each actor starts and where it is sent. The last destination is shut in by walls.
const WALKS := [
	[Vector2(2.5, 3.5), Vector2(6.5, 3.5)],
	[Vector2(0.5, 7.5), Vector2(11.5, 1.5)],
	[Vector2(10.5, 6.5), Vector2(14.5, 7.5)],
]
const COLORS: Array[Color] = [Color.LIME_GREEN, Color.DEEP_SKY_BLUE, Color.TOMATO]
const TICKS := 600

## The points each actor went through, one per tick.
var ways: Array[PackedVector2Array] = []


func _ready() -> void:
	var simulation := _start()
	var commands: Array[SimCommand] = []
	for index in WALKS.size():
		commands.append(SimCommand.move(index + 1, WALKS[index][1]))
		ways.append(PackedVector2Array([WALKS[index][0]]))
	for tick in TICKS:
		simulation.step(commands)
		commands.clear()
		for index in WALKS.size():
			ways[index].append(simulation.actor(index + 1).position)
	resized.connect(queue_redraw)


func _draw() -> void:
	var room := Vector2(FLOOR[0].length(), FLOOR.size())
	var side := minf(size.x / room.x, size.y / room.y)
	draw_set_transform((size - room * side) / 2.0, 0.0, Vector2(side, side))
	for y in FLOOR.size():
		for x in FLOOR[y].length():
			var shade := Color.DIM_GRAY if FLOOR[y][x] == FloorMap.WALL else Color(0.13, 0.15, 0.2)
			draw_rect(Rect2(x, y, 1, 1), shade)
	for index in ways.size():
		draw_polyline(ways[index], COLORS[index], 0.08)
		draw_circle(ways[index][-1], 0.3, COLORS[index])
		draw_arc(WALKS[index][1], 0.3, 0, TAU, 24, COLORS[index], 0.06)


func _start() -> Simulation:
	var simulation := Simulation.new(1, Rect2(0, 0, FLOOR[0].length(), FLOOR.size()))
	simulation.floor_map = FloorMap.new(Vector2i.ZERO, PackedStringArray(FLOOR))
	var stats := ActorStats.new()
	stats.speed = 6.0
	stats.max_health = 10
	stats.attack = AttackStats.new()
	for walk: Array in WALKS:
		simulation.add_actor(stats, walk[0])
	return simulation
