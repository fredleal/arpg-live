class_name Brightness
## How far the shadows of a dungeon are lifted, as the player chose in the options.

## The energy of the ambient light of a dungeon, as it is and for reading a screen in daylight.
const AMBIENT := 0.16
const HIGH_AMBIENT := 0.5

static var high := false


static func ambient() -> float:
	return HIGH_AMBIENT if high else AMBIENT
