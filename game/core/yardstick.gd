class_name Yardstick
extends RefCounted
## A fixed piece of work, timed next to the work under a time limit. A limit counted in yardsticks
## holds on a slow or busy computer, and still fails when the measured work itself gets slower.

const STEPS := 2_000_000


## Microseconds that one yardstick takes now.
static func usec() -> int:
	var start := Time.get_ticks_usec()
	var sum := 0
	for step in STEPS:
		sum = (sum + step) % 1000003
	return maxi(Time.get_ticks_usec() - start, 1)


## How many yardsticks `work_usec` is, with one timed before the work and one after it, or now.
static func count(work_usec: float, before_usec: int, after_usec := 0) -> float:
	return work_usec / ((before_usec + (after_usec if after_usec else usec())) / 2.0)
