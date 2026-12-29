# Recordings

A recording is one run as plain data, so that it can be repeated with exactly the same result, with or without
graphics. It is a JSON text file. `Recording` (`game/core/`) saves, loads and replays it; `World` records a live game
and plays a recording back, stopping after its last tick.

## Format

One JSON object with the run part of a scenario (`seed`, `bounds`, `actors`, `commands`: see `docs/scenarios.md`)
and `ticks`: how many ticks the run lasted, at 60 per second. All five keys are required, `floor`, `exit`, `chests`, `developer`, `loot_seed`, `waves`, `win`, `rewards`, `class`, `close_attackers`, `run_events` and `gold` are optional, and no
command may come after the last tick. `ticks` is from 0 to **216000** (one hour), in scenarios too; a longer run is
refused. The replay refuses a text over 32 million characters, and a copied situation one over 4 million. The limits of the other numbers are in `docs/scenarios.md`. `game/tests/recordings/hero_walk.json` is an example.

To replay it, start the run, then for each tick from 1 to `ticks` give the simulation the commands of that tick and
advance one tick.

- `class` is the name of the class of the hero (`features/classes/`). The stats of the hero are in `actors`, so a
  replay needs no class file. Without it the hero is a warrior.
- An actor with a side has it as `side`, also in an `add` command (`docs/scenarios.md`). The state hash does not
  hold it: it never changes.
- A recording starts at tick 0: the format cannot describe a run already in progress.
- An actor without an attack is written with `damage`, `reach` and `cooldown_ticks` at 0, and all
  zeros means no attack.
- `seed` is read as a JSON number, so it must stay between -2^53 and 2^53.
- Numbers are written with full precision.

## Committed recordings

`game/tests/recordings/` holds recordings that must keep their result. Next to each `<name>.json` is `<name>.hash`,
the state hash at its last tick. `task test`, and so `task check`, replays them all and fails with the recording,
the expected hash and the one that came out.

`task replay:gif` draws them to `build/evidence/replays/` with the web build (`task export:web` first; once before,
`task setup:browser`). It needs no GPU. `RECORDING=<file>` draws one, which needs its `.hash` file. A GIF lasts at
most 10 seconds, so a longer run plays faster. `task test:web` draws them too, and the preview comment of a pull
request shows them. `BASE=<git ref>` only draws those that changed and one whole run, as CI does on a pull request into
`night`: `task test` still replays them all there. `PART=1/2` draws every second one, so that CI can use two machines.

To add one:

1. Put the recording, or a copied situation, in `game/tests/recordings/<name>.json`.
2. Create `<name>.hash` with any text and run `task test`: the failure prints the hash that came out.
3. Watch `task replay:gif` to see that the run is what you meant, then write that hash into `<name>.hash`.

To accept a new hash on purpose, when a change of the rules is meant to change a result: run `task test`, replace the
text of `<name>.hash` with the hash that came out, and say in the pull request why the result changed. The `hash`
inside a copied situation is what the game computed when it was copied: leave it.

## Copied situation

"Copy situation" in the developer panel gives a recording up to the current tick, which `Situation` (`game/core/`)
writes and reads. It has two more keys: `name`, so that it is nearly a scenario, and first of all `situation`:

- `format`: 1. Any other number is refused.
- `summary`: lines for a person to read. Nothing reads them back.
- `version` and `scene`: the commit of the game and the scene where it was copied.
- `events` and `errors`: what led to the moment, from `RunLog` (`game/core/`). The last 50 hits, deaths and ignored
  commands, and the last 20 errors and warnings of the engine and of scripts. Each line starts with its tick.
  Addresses, emails and paths of the computer are taken out. Nothing reads them back, and a text may have neither.
  In a text over the issue limit, the oldest lines go first, never the recording; when the recording alone is
  over it, they all stay.
- `hash`: the state hash at the last tick. When opening gives another one, the rules have changed.

A text that would not fit in a GitHub issue (65,536 characters) has `commands` as one string: the JSON of the list,
compressed with gzip, in base64. Recordings and scenarios both read it.

## State hash

`StateHash` (`game/sim/`) is the SHA-256, as 64 lowercase hexadecimal digits, of this text in UTF-8:

```
tick <tick count>
class <name>
exit <x> <y> <radius>
actor <id> <x> <y> <health>
sees <id> <x> <y>
chooses <id> <prey id>
runs <id> <end x> <end y>
companion <x> <y> <last attack tick>
shield <id> <amount>
arrow <id> <x> <y> <end x> <end y>
```

- The `class` line is there only in a run that names a class.
- The `exit` line is there only in a run with an exit: its point and radius, in millimeters as below.
- One `actor` line per actor, dead ones too, in order of id.
- `x` and `y` are the position on the ground plane in **whole millimeters**: meters times 1000, rounded to the nearest
  integer, halves away from zero. Zero has no minus sign.
- `health` is the current health.
- After all the `actor` lines, one line for each hunter that remembers its prey (only on a floor with walls), in order
  of id: `sees` while it notices it, `seeks` while it walks to where it last saw it (`docs/scenarios.md`). `x` and
  `y` are that place, in millimeters.
- After those, one line `chooses <id> <prey id>` for each actor with `seeks` that has chosen a prey, in order of id.
- After those, one line `chosen <id> <enemy id>` for each actor that has chosen an enemy for its attack on the move
  (`walk_percent`), in order of id, each right after the `chooses` line of its actor.
- After those, one line for each charger that runs or is stunned, in order of id: `runs` with the end of its lane in
  millimeters, or `stunned <id> <tick>` with the tick its stun is over. A run without either has no such lines.
- After those, one line `potions <id> <number>` for each actor that carries potions, in order of id. An actor that
  carries none has no such line.
- After those, `dash <id> <last tick> <ready tick>` for each dash that is under way or cooling down, in order of actor:
  the last tick on which blows miss, and the first on which a new dash is allowed.
- After those, `quick <id> <ready tick>` for each quick ability that is cooling down, in order of actor, each right
  before the blow line of its actor.
- After those, `blow <id> <strike tick> <ready tick>` for each blow all around that is being prepared or cooling
  down, in order of actor: the tick it lands, 0 once it has, and the first on which a new one is allowed.
  Right after it, `spell <id> <x> <y>` while that blow is a spell being cast: where it lands, in millimeters.
- With the `quick` and `blow` lines of each actor, after them, `heavy <id> <raised tick> <ready tick>` for each
  charged attack that is held or cooling down.
- With the `quick` and `blow` lines of each actor, after them, `ready <id> <name> <ready tick>` for each other ability
  on command that is cooling down (ADR 0059). Right after it, `spin <id> <start tick>` for a spin under way (ADR 0064).
- After those, for each actor in order, `filled <id> <count>` for one whose skill without a clock has any defeats, and
  `open <id> <slots>` for one with locked skills (ADR 0061). Then `snared <id> <tick>` for one held by a trap, with the
  first tick on which it moves again (ADR 0066).
- After those, for each living actor, in order of actor, what of this has not run out: `mark <id> <element> <tick>`,
  `frozen <id> <tick>`, `shocked <id> <tick>` (stunned by a reaction), `blind <id> <tick>`, each with the first tick
  on which it is over, and `burn <id> <damage> <every> <next tick> <last tick> <by>`. `steady <id> <tick>` during
  the break after a freeze, stun or blindness, with the first tick on which the next one works. A run without
  elements has none.
- A skill stun of a boss adds `steadfast <id> <tick>`, the first tick on which the next can hold it. A parry adds
  `guard <id> <last tick> <way x> <way y> <spent>` after its `ready` line, while the guard is up (ADR 0067).
- A run with `marks` then has `cuts <id> <count>` for each living marked actor, in order of id, and `life <x> <y>`
  for each drop of life, in millimeters.
- After those, `offered <number>` for each power-up card offered now, in the order drawn, and `power <number>` for each
  one taken, in the order taken. A run without an offer has none.
- A run with items has more lines after all of those: `worn <id> <kind> <name>` for each worn item, in order of actor,
  then weapon, armor and charm; then `item <x> <y> <kind> <name>` for each item on the floor, in the order they
  got there. `kind` is as in
  `docs/scenarios.md`, and `name` is the rest of the line. A run without items has no such lines. A weapon with its own attack is followed by `attack <damage> <cooldown> <arc> <walk percent> <walk ticks> <reach> <arrow speed> <burst> <step>`, lengths in millimeters. An item with bonuses is followed by one `bonus <kind> <amount>` line each, in the
  order `damage`, `health`, `speed`, `attack_speed`, `reach`, `armor`.
- A run with chests has one line `chest <id> <x> <y> <opened>` for each, in order of id, after the item lines:
  its position in millimeters, and 1 once it is open, else 0. A run without chests has no such lines.
- A run with a companion then has `companion <x> <y> <tick>`: its position in millimeters and the tick of its last
  attack or heal, and one `shield <id> <amount>` line for each actor with a shield, in order of actor.
- Then one line for each arrow in the air, in the order they were shot: the id of its archer, where it is and where
  its range ends, in millimeters. Right after it, `through <id>` for each actor it has gone through (ADR 0066).
- After the arrow lines, one line `zone <kind> <owner> <x> <y> <last tick>` for each zone on the floor, in the order
  they were left (0 burning, 1 ice, 2 vortex, 3 meteor, 4 rain of arrows), and then `slowed <id> <first free tick>
  <percent>` for each slowed actor. A run without them has no such lines.
- A run with rooms with waves ends, after the arrow lines, with a line `waves <stage> <wave> <next tick> <queued>`
  for each room, in order (stage 0 waiting, 1 shut, 2 cleared), each followed by one `warning <x> <y> <tick>` line per
  warning on its floor, in millimeters and the tick of the arrival. A run without such rooms has no such lines.
- A run with `rewards` ends with a line `rewarded <rooms>`: how many cleared rooms the hero was rewarded for.
- A run with events then has, after the `rewarded` line, one line `waits <name> <x> <y> <width> <height>` for each
  event that has not happened, its room in millimeters, then `rang <name>` for each that happened on this floor. A run without events has no such lines.
- A run with gold then has `gold <seed> <held> <forge> <more>`, and `pile <amount> <x> <y>` for each pile on the floor,
  in the order they got there, in millimeters.
- After those, `changed <id> <tick>` for each boss that has changed at half of its health, with the first tick after
  the change, in order of actor. After the line of an actor, `left <id> <tick>` if it was hurt when its prey left
  its room and the prey is still out: since when.
- All numbers are decimal integers, fields are separated by one space, and every line, the last one too, ends with `\n`.

For example, the committed walk ends as `tick 120\nactor 1 3000 2000 100\n`.

A position very close to half a millimeter can round differently in an implementation that computes in another
precision: the simulation stores positions as 32-bit floats.
