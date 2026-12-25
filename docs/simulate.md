# Robot fights and dungeons

Robots play random fights without graphics and check the rules of the game after every tick.

```bash
task simulate                  # 1000 fights and 200 dungeons from seed 1
task simulate RUNS=50 SEED=300 # fights with the seeds 300 to 349, 200 dungeons from seed 300
task simulate DUNGEONS=1 SEED=7 # 1000 fights and the dungeon of seed 7
```

The same values give exactly the same report, printed and saved as `build/simulate/report.json`. `state_hash` sums up
the final states of all fights. Actor 1 is the hero; the others hunt it or stand still. Fights of even seeds are on a floor with random walls
(`fights_with_walls`). A fight ends when one side
wins or after 20 seconds of game time. The checks are in `game/features/simulate/fight_check.gd`.

The report also counts what happened: wins of each side, fights that reached the time limit, hits, damage, deaths,
commands sent, commands ignored by reason (`game/sim/command_rules.gd`), and the shortest, average and longest fight
in ticks (60 per second). A command to an actor that hunts counts as obeyed, although its own decision replaces it
in the same tick.

## Whole dungeons

The room of the exit holds a boss. The run also checks that nobody wins while the exit is shut and that nobody leaves
its room.

A robot also plays generated dungeons from the start to the exit, at the same time as the fights. It gives only the
orders of a player: it attacks the nearest enemy that it sees within 8 m, and otherwise walks to the exit
(`game/features/simulate/dungeon_robot.gd`). Each run is checked after every tick and replayed from its recording.

The report is saved as `build/simulate/dungeons.json`: the dungeons won and lost, what killed the hero (the kind that
struck last), and the lengths in ticks of all runs and of the won ones. A run that is still going after 3 minutes of
game time is stopped and its seed is listed in `stopped_seeds`. That does not fail the task, a broken rule does: the
recording is then saved as `build/simulate/failure-dungeon-seed-<seed>.json`, to be used as below.

## From a broken rule to a failing scenario

The command fails and names the seed, the tick, the actor and the rule. It saves the recording, cut at that tick, as
`build/simulate/failure-seed-<seed>.json`. In CI, download it from the `simulate` artifact of the run.

1. Run that fight alone: `task simulate SEED=<seed> RUNS=1`.
2. Copy the recording to `game/tests/scenarios/<what_must_happen>.json`.
3. Add `name` and `expect` with what should happen at the broken tick
   (`docs/scenarios.md`). Remove the actors and commands that play no part.
4. `task test` must fail. Then fix the rule.
