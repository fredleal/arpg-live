class_name DungeonLook
extends Resource
## How one kind of dungeon looks: the colors of its floor, walls, light and decorations, and how
## many decorations it has. It changes nothing in the simulation.

## The energies of the sun and the ambient light in `daylight.tscn`.
const SUN_ENERGY := 0.9
const AMBIENT_ENERGY := 0.4

@export var floor_color: Color
@export var wall_color: Color
@export var background: Color
@export var sun_color: Color
@export var ambient_color: Color
@export var stone_color: Color
@export var cloth_color: Color
@export var bone_color: Color
## Chances in percent that a place gets this decoration.
@export_range(0, 100) var columns: int
@export_range(0, 100) var banners: int
@export_range(0, 100) var rubble: int
@export_range(0, 100) var bones: int


## The brightest that a surface of this color gets in this light, with `more_ambient` energy of
## ambient light on top.
func lit(albedo: Color, more_ambient: float = 0.0) -> Color:
	var light := sun_color.srgb_to_linear() * SUN_ENERGY
	light += ambient_color.srgb_to_linear() * (AMBIENT_ENERGY + more_ambient)
	var seen := albedo.srgb_to_linear() * light
	return Color(seen, 1.0).linear_to_srgb()


func color_of(kind: Decoration.Kind) -> Color:
	match kind:
		Decoration.Kind.BANNER:
			return cloth_color
		Decoration.Kind.BONES:
			return bone_color
	return stone_color


func chance_of(kind: Decoration.Kind) -> int:
	return [columns, banners, rubble, bones][kind]
