class_name Health
extends RefCounted
## Health of anything that can be damaged. Zero means dead.

var current: int:
	get:
		return _current
var maximum: int:
	get:
		return _maximum

var _current: int
var _maximum: int


func _init(max_health: int) -> void:
	_maximum = max_health
	_current = max_health


func apply_damage(amount: int) -> void:
	if amount <= 0:
		return
	_current = maxi(_current - amount, 0)


func restore() -> void:
	_current = _maximum


func is_dead() -> bool:
	return _current == 0
