class_name ChaserRules
extends RefCounted
## What a hunter that fights from close does while it notices its prey: it goes for it.


static func decide(hunter: SimActor, prey: SimActor) -> void:
	hunter.order = SimActor.Order.ATTACK
	hunter.order_target = prey.id
