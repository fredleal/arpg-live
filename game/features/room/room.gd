class_name Room
extends Node3D
## One room. It stays at the origin, so `bounds` is also in world coordinates.

## Walkable area on the ground plane: the Rect2's x and y are the world's x and z, in meters.
var bounds := Rect2(-8, -8, 16, 16)
