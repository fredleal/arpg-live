# Recordings

A recording is one run as plain data, so that it can be repeated with exactly the same result, with or without
graphics. It is a JSON text file. `Recording` (`game/core/`) saves, loads and replays it; `World` records a live game
and plays a recording back, stopping after its last tick.

## Format

One JSON object with the run part of a scenario (`seed`, `bounds`, `actors`, `commands`: see `docs/scenarios.md`)
and `ticks`: how many ticks the run lasted, at 60 per second. All five keys are required, `developer` is optional, and no
command may come after the last tick. `ticks` is from 0 to **216000** (one hour), in scenarios too; a longer run is
refused. The limits of the other numbers are in `docs/scenarios.md`. `game/tests/recordings/hero_walk.json` is an example.

To replay it, start the run, then for each tick from 1 to `ticks` give the simulation the commands of that tick and
advance one tick.

- A recording starts at tick 0: the format cannot describe a run already in progress.
- An actor without an attack is written with `damage`, `reach` and `cooldown_ticks` at 0, and all
  zeros means no attack.
- `seed` is read as a JSON number, so it must stay between -2^53 and 2^53.
- Numbers are written with full precision.

## Copied situation

"Copy situation" in the developer panel gives a recording up to the current tick, which `Situation` (`game/core/`)
writes and reads. It has two more keys: `name`, so that it is nearly a scenario, and first of all `situation`:

- `format`: 1. Any other number is refused.
- `summary`: lines for a person to read. Nothing reads them back.
- `version` and `scene`: the commit of the game and the scene where it was copied.
- `events` and `errors`: what led to the moment, from `RunLog` (`game/core/`). The last 50 hits, deaths and ignored
  commands, and the last 20 errors and warnings of the engine and of scripts. Each line starts with its tick.
  Addresses, emails and paths of the computer are taken out. Nothing reads them back, and a text may have neither.
  In a text over the issue limit, the oldest lines go first, never the recording. When the recording alone is over
  it, the text is saved as a file and keeps all the lines.
- `hash`: the state hash at the last tick. When opening gives another one, the rules have changed.

A text that would not fit in a GitHub issue (65,536 characters) has `commands` as one string: the JSON of the list,
compressed with gzip, in base64. Recordings and scenarios both read it.

## State hash

`StateHash` (`game/sim/`) is the SHA-256, as 64 lowercase hexadecimal digits, of this text in UTF-8:

```
tick <tick count>
actor <id> <x> <y> <health>
```

- One `actor` line per actor, dead ones too, in order of id.
- `x` and `y` are the position on the ground plane in **whole millimeters**: meters times 1000, rounded to the nearest
  integer, halves away from zero. Zero has no minus sign.
- `health` is the current health.
- All numbers are decimal integers, fields are separated by one space, and every line, the last one too, ends with `\n`.

For example, the committed walk ends as `tick 120\nactor 1 3000 2000 100\n`.

A position very close to half a millimeter can round differently in an implementation that computes in another
precision: the simulation stores positions as 32-bit floats.
