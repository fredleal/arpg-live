class_name Rng
extends RefCounted
## The only source of randomness for gameplay: the same seed gives the same sequence of draws.

var _generator := RandomNumberGenerator.new()


func _init(seed_value: int = 0) -> void:
	# A new generator is seeded from the clock, which would make runs differ.
	reseed(seed_value)


func reseed(value: int) -> void:
	_generator.seed = value


## Both ends are included.
func range_int(from: int, to: int) -> int:
	return _generator.randi_range(from, to)


## Both ends are included.
func range_float(from: float, to: float) -> float:
	return _generator.randf_range(from, to)
