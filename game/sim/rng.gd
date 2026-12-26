class_name Rng
extends RefCounted
## The only source of randomness for gameplay: the same seed gives the same sequence of draws.

var _generator := RandomNumberGenerator.new()


func _init(seed_value: int = 0) -> void:
	# A new generator is seeded from the clock, which would make runs differ.
	reseed(seed_value)


func reseed(value: int) -> void:
	_generator.seed = value


## The value that the draws began from.
func seeded_with() -> int:
	return _generator.seed


## Both ends are included.
func range_int(from: int, to: int) -> int:
	return _generator.randi_range(from, to)


## One index of `weights`, each as often as its weight. Their sum is above 0, and none is negative.
func pick_weighted(weights: PackedInt32Array) -> int:
	var total := 0
	for weight in weights:
		total += weight
	var left := range_int(0, total - 1)
	var index := 0
	while left >= weights[index]:
		left -= weights[index]
		index += 1
	return index


## Both ends are included.
func range_float(from: float, to: float) -> float:
	return _generator.randf_range(from, to)
