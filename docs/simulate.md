# Robot fights and dungeons

Robots play random fights without graphics and check the rules of the game after every tick.

```bash
task simulate                  # 1000 fights, and 20 runs of each class from seed 1
task simulate RUNS=50 SEED=300 # fights with the seeds 300 to 349, 20 runs of each class from seed 300
task simulate DUNGEONS=1 SEED=7 # 1000 fights and the dungeon of seed 7, with each class
```

The same values give exactly the same report, printed and saved as `build/simulate/report.json`. `state_hash` sums up
the final states of all fights. Actor 1 is the hero; the others hunt it or stand still. Fights of even seeds are on a floor with random walls
(`fights_with_walls`). Each enemy is of a kind: enemy, archer, brute, healer, charger or boss
(`game/features/simulate/random_kinds.gd`). The kind sets what makes it that kind, with random numbers, and a boss is
kept in a room. `fights_with_kind` counts the fights that have each. A fight ends when one side
wins or after 20 seconds of game time. The checks are in `game/features/simulate/fight_check.gd`.

The report also counts what happened: wins of each side, fights that reached the time limit, hits, damage, deaths,
commands sent, commands ignored by reason (`game/sim/command_rules.gd`), and the shortest, average and longest fight
in ticks (60 per second). A command to an actor that hunts counts as obeyed, although its own decision replaces it
in the same tick.

## Whole dungeons

A run goes down the floors of `game/features/dungeon/floors.tres` while the robot wins them, with what the hero wears.
Each floor has its own limit of ticks and its own recording, and a broken rule names its floor. `lost_on_floor` counts
the lost runs by the floor the robot died on, and `lengths` are of the whole run.

The room of the last exit holds a boss. The run also checks that nobody wins while the exit is shut and that nobody leaves
its room.

A robot also plays generated dungeons from the start to the exit, at the same time as the fights.
`scripts/simulate-dungeons.sh` shares the dungeons among one Godot per processor and then adds them up: the report does
not depend on how many there were. Threads of one Godot get in each other's way and were several times slower.
Each one prints to `build/simulate/<class>/dungeons-<robot>-<part>.log`. The robot gives only the
orders of a player: it attacks the nearest enemy that it sees within 8 m, and otherwise walks to the exit
(`game/features/simulate/dungeon_robot.gd`). Each run is checked after every tick and replayed from its recording.

The report is saved as `build/simulate/<class>/dungeons.json`: the dungeons won and lost, what killed the hero (the kind that
struck last), the lengths in ticks of all runs and of the won ones, the average health left in the won ones, and for
each kind of enemy the dungeons in which the hero fought it, how many of those were won and how many of that kind it
killed. `potions` has how many the heroes found, drank and had left in all runs. `skills` has, for the chain and the spin of the warrior, how often the robot used it, how many enemies all uses reached
(pulled by the chain, hit by the spin) and `enemies_per_use`. When the charged attack is not ready, the simple robot spins with two around it, and else
throws the chain at two or more. A run that is still going after 3 minutes of
game time is stopped and its seed is listed in `stopped_seeds`. That does not fail the task, a broken rule does: the
recording is then saved as `build/simulate/<class>/failure-dungeon-seed-<seed>.json`, to be used as below.

### The careful robot

A second robot plays the same dungeons as a person who dodges does (`game/features/simulate/careful_robot.gd`). It
leaves the area of a warning, steps off the line of an arrow or the lane of a charge,
rolls when walking cannot get it out in time and the game allows it, goes back from a group to the last corridor it walked
through, takes better items and drinks a potion when badly hurt, like the first robot. It only knows what is in view, after a reaction time, and only gives the orders of a
player, but it knows the moment of a hit that it parries better than a person would. Its habits, the reaction time among them, are in `careful_habits.tres`. Its report is saved as
`build/simulate/<class>/careful-dungeons.json`. `task simulate` plays it on 6 runs of each class, `CAREFUL=<dungeons>` on others. Its runs are checked and
replayed too: only it uses the skills of the mage.

It plays each class with its skills: the warrior as the simple robot does (`WarriorSkills` and the group rules of
`DungeonRobot`), the archer (`CarefulArcher`) and the mage (`MageRobot`) walking around the enemies and using a skill
when it reaches three. `HERO_CLASS=archer task simulate` plays only the archer.

### The walking robot

The careful robot without its other tricks, rolls, potions and skills (`game/features/simulate/walking_robot.gd`): it only walks out of warnings
and arrows, and attacks. `task simulate` plays it on the same dungeons as the careful robot and saves
`build/simulate/<class>/walking-dungeons.json`. To save time its runs are not checked or replayed. Both reports say the reaction time as `reaction_seconds`.

One row of a comparison, with any reaction time in ticks (60 per second):

```bash
godot --headless --path game -s res://features/simulate/robot_table.gd -- 40 mage walking 30
```

## Balance

```bash
task balance               # 16 dungeons from seed 1, in under two minutes on 4 processors
task balance DUNGEONS=200  # the full table, about 12 times as long
```

The careful robot plays the dungeons as they are, then with the health and the damage of each kind of enemy in turn 25%
lower and higher, on copies of the data. The table of wins is printed and saved as `build/balance/table.md`. The boss is
left out: its numbers are not changed. The table is of one dungeon with all the numbers of `dungeon.tres`, not of a
run down the floors.

## From a broken rule to a failing scenario

The command fails and names the seed, the tick, the actor and the rule. It saves the recording, cut at that tick, as
`build/simulate/failure-seed-<seed>.json`. In CI, download it from the `simulate` artifact of the run.

1. Run that fight alone: `task simulate SEED=<seed> RUNS=1`.
2. Copy the recording to `game/tests/scenarios/<what_must_happen>.json`.
3. Add `name` and `expect` with what should happen at the broken tick
   (`docs/scenarios.md`). Remove the actors and commands that play no part.
4. `task test` must fail. Then fix the rule.
