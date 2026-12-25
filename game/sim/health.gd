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
## Health that a lower maximum could not take, because it does not kill.
var _owed := 0


func _init(max_health: int) -> void:
	_maximum = max_health
	_current = max_health


func apply_damage(amount: int) -> void:
	if amount <= 0:
		return
	_current = maxi(_current - amount, 0)


func restore() -> void:
	_current = _maximum
	_owed = 0


## The damage taken stays the same, so changing back and forth does not heal. It never kills.
func set_maximum(value: int) -> void:
	var kept := _current - _owed + value - _maximum
	_maximum = value
	if is_dead():
		return
	_current = maxi(kept, 1)
	_owed = _current - kept


func is_dead() -> bool:
	return _current == 0
