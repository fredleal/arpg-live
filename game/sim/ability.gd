class_name Ability
extends Resource
## One thing an actor can do besides its attack (ADR 0046). A new ability is a class that extends
## this one and a data file that goes into `ActorStats.abilities`.


## The order of a hunter while it notices its prey. The first ability of an actor decides.
func decide(_simulation: Simulation, hunter: SimActor, prey: SimActor) -> void:
	ChaserRules.decide(hunter, prey)


## Whether an actor without an attack still acts when it has this one.
func acts() -> bool:
	return true


## Work it does also while the hunter does not notice its prey. True when it has given an order.
func tends(_simulation: Simulation, _hunter: SimActor) -> bool:
	return false


## The same ability with this much of its damage, for a floor (`FloorRules`). One that hits
## returns a copy of itself.
func scaled(_damage_percent: int) -> Ability:
	return self


## Ticks that its first use does not wait for.
func first_wait() -> int:
	return 0
