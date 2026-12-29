class_name DungeonLook
extends Resource
## How the place of one floor looks: its name, the colors of its floor, walls and light, its
## torches and its objects. It changes nothing in the simulation.

## The energies of the sun and the ambient light in `daylight.tscn`.
const SUN_ENERGY := 0.9
const AMBIENT_ENERGY := 0.4

## The key of its name in `texts.csv`.
@export var title: String
@export var floor_color: Color
@export var wall_color: Color
@export var background: Color
@export var sun_color: Color
@export var ambient_color: Color
## Of the flames of its torches and of their light.
@export var torch_color: Color
## Of the light that the hero carries.
@export var hero_light: Color
## Chance in percent that a wall of a room which can hold a torch has one.
@export_range(0, 100) var torch_percent := 100
@export var objects: Array[LookObject] = []


## The brightest that a surface of this color gets in this light, with `more_ambient` energy of
## ambient light on top.
func lit(albedo: Color, more_ambient: float = 0.0) -> Color:
	var light := sun_color.srgb_to_linear() * SUN_ENERGY
	light += ambient_color.srgb_to_linear() * (AMBIENT_ENERGY + more_ambient)
	var seen := albedo.srgb_to_linear() * light
	return Color(seen, 1.0).linear_to_srgb()
