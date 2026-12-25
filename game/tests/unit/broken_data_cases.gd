class_name BrokenDataCases
extends RefCounted
## The cases of `broken_data_test`: each file has its own seeds, made from its name, so that an
## added file changes no case of another.


## Each case as [file, seed].
static func of(files: PackedStringArray, per_file: int) -> Array:
	var cases := []
	for file in files:
		for number in per_file:
			cases.append([file, ("%s#%d" % [file, number]).hash()])
	return cases
