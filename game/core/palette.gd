class_name Palette
## The colors of a body, which are one row of pixels made from a gradient.


## A copy of `own` with `colors`. `own` stays as it is, as other bodies share it.
static func recolored(own: GradientTexture1D, colors: PackedColorArray) -> GradientTexture1D:
	var palette: GradientTexture1D = own.duplicate()
	palette.gradient = own.gradient.duplicate()
	palette.gradient.colors = colors
	return palette
