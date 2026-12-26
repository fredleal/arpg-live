class_name SimulateReport
extends RefCounted
## Plays many robot fights and sums them up as plain data: the same seeds give the same report.


## Fight `n` uses the seed `first_seed + n`. It stops at the first broken rule, and then
## `failure` also has the `recording`.
static func run(first_seed: int, runs: int) -> Dictionary:
	var report := {"seed": first_seed, "runs": runs, "fights": 0, "ticks": 0, "failure": {}}
	report["fights_with_walls"] = 0
	report["fights_with_kind"] = {}
	for kind in RandomKinds.ALL:
		report["fights_with_kind"][kind] = 0
	var hashes := ""
	var total := FightTally.new()
	for index in runs:
		var fight := RobotFight.new(first_seed + index)
		var result := fight.play()
		total.add_fight(result)
		report["fights"] += 1
		report["fights_with_walls"] += int(result["walls"])
		report["ticks"] += result["ticks"]
		for kind: String in result["kinds"]:
			report["fights_with_kind"][kind] += 1
		hashes += result["hash"]
		if not result["failure"].is_empty():
			report["failure"] = result["failure"].merged({"recording": fight.recording})
			break
	report["counts"] = total.summary()
	report["state_hash"] = hashes.sha256_text()
	return report
