# Metrics

## The numbers of a version

```bash
task setup:browser   # once
task measure         # about 2 minutes
```

It writes `build/metrics.json`. A number that cannot be read fails the command and no file is written. Measuring the
same commit twice gives the same values, except for the times.

"Any machine" means that the values can be compared between computers and over months, with the same Godot version.

| Number | Unit | What it is | Comparable on |
| --- | --- | --- | --- |
| `format` | version | The shape of this file. It changes when a number is renamed or changes meaning | - |
| `commit`, `date` | git hash, ISO 8601 | The commit that was measured, and its date | - |
| `modified` | true or false | The working tree had changes that are not in `commit` | - |
| `size.raw.engine`, `size.gzip.engine` | bytes | The engine in the web build: `.wasm` and its scripts | any machine |
| `size.raw.game`, `size.gzip.game` | bytes | Everything else in the web build: the game package, page, icons, service worker | any machine |
| `drawing.<scene>.objects` | count | Objects drawn in one frame | any machine |
| `drawing.<scene>.draw_calls` | count | Draw calls in one frame | any machine |
| `drawing.<scene>.primitives` | count | Triangles and other shapes drawn in one frame | any machine |
| `drawing.<scene>.nodes` | count | Nodes in the scene tree, autoloads included | any machine |
| `code.lines.<area>` | lines | All lines, blank ones included (areas below) | any machine |
| `code.unit_tests` | count | `test_` functions in `game/tests/unit/` | any machine |
| `rules.<actors>.average`, `.p95`, `.slowest` | µs | Time per tick, with its spread: the result of `task bench` | same machine |
| `rules.<actors>.hash` | text | The final state of that fight. It changes when the rules do | any machine |
| `start_time.median_ms` | ms | From opening the page to the game on the screen, median of 5 first visits | same machine |

The areas of `code.lines`: `rules` is `game/sim/`, `core` is `game/core/`, `features` is `game/features/` (GDScript
only), `tests` is `game/tests/` (GDScript and JSON), `scenes` is every `.tscn` of the game, `scripts` is `scripts/`
and the code in `tools/`, and `docs` is the Markdown in `docs/`.

**Size and start time** are of the web build as published from `main`, without the developer panel. Gzip is level 9,
file by file. The time and random number that the export writes in the service worker are read as zeros. Nodes
without an id in a scene file get a fixed one, because Godot would give them a random one.

**Drawing** is read for the game (`main`) and each test scene, at 640x360, 30 ticks after it opens, then paused: the
same shape and counts as 1280x720, but quicker to draw without a graphics card. Two scenes are open at a
time. It uses a temporary copy of the game with a probe (`tools/measure/probe.gd`), so the published game does not have it.
The copy has the developer panel, which some test scenes show. The game itself (`main`) is read without the panel.
The times that the panel shows are replaced by a fixed text.

## Every merge and pull request

After each push to `develop` and `main`, CI runs `task measure` and saves the file on the branch `metrics`, which has
only data: `merges/<date>-<commit>.json`, with `pull_request` and `branch` added. CI writes the `README.md` of that
branch: the last 20 merges with their download size, draw calls, nodes and code lines, and the change from the merge
before. It shows no times, because each merge runs on another machine.

The README starts with one chart per number, of the last 50 merges into `develop`: `charts/*.svg`, drawn by
`tools/measure/chart.mjs`. The biggest change from one merge to the next is marked with its pull request, and a merge
without a number leaves a gap. To draw them from a folder of saved files:
`node tools/measure/report.mjs charts <folder> <out folder>`.

On a pull request, CI measures the base and the head in one job, and adds what changed to the preview comment, a few
minutes after the link. A time per
tick changed when `task bench` would not call the difference "no measurable change" (below), and the start time when it
is above 10%. If the base cannot
be measured (it is older than `task measure`, for example), the comment says that there are no numbers.

No deploy waits for the `metrics` jobs. On a pull request, a failed `metrics` job stops `night-merge`. It is not in
the branch rulesets, so on `develop` it is red and Fred decides.

`task night:retry` starts a `metrics` job of a pull request into `night` again, once, if it failed, was cancelled or
took too long without a verdict of the speed gate. It never does after the gate failed.

## The speed gate

The `metrics` job of a pull request fails when a number grew past its limit. The log and the preview comment say what
grew, by how much and where to look. The limits are data: `tools/measure/limits.json`. A number may grow by `percent`
of the base, and always by `at_least` (in the unit of the number), so that 4 draw calls may become 9.

Limited are draw calls and triangles of each scene, the compressed download, and the average and 95th percentile of
the time per tick. Times are only compared within one job, where `task bench` runs both versions in turns. The
`slowest` tick is not limited, because one pause of the machine changes it. A new or removed scene or size has nothing
to compare. A change that only makes the two versions do other work (another state hash) is limited too.

To accept a growth, add a file `docs/growth/<branch>.json` to the pull request. It stays in the history, and it only
counts for the pull request that adds or changes it:

```json
{ "reason": "The boss arena has 40 more pillars.", "metrics": ["drawing.boss.draw_calls", "drawing.boss.primitives"] }
```

`*` stands for any text. Without a reason the gate fails.

CI does not merge an accepted growth into `night`: that waits for Fred, and so does every change to what decides the
gate. The list is `own_rules` in `scripts/night.sh`.

```bash
task metrics:noise          # the commit against itself, 10 times, about 30 minutes on 4 processors
```

It fails if a run would not pass. Run it on the machine of CI before you make a time limit narrower.

## The numbers of the agents

```bash
node tools/measure/agents.mjs > agents.md   # needs `gh`, signed in; several minutes
```

One row for each finished day (UTC), from the pull requests of GitHub and their checks. The page itself says what is
counted and which numbers cannot be known. It reads the whole history each time, with several requests for each commit
of a pull request (at least 4 for each), and writes nothing if one of them fails, also at GitHub's hourly limit. `GITHUB_REPOSITORY` names another repository.

## Time per tick

How long one tick of the simulation takes, without scene, drawing or file reading.

```bash
task bench                        # the current code, about 15 seconds
task bench BASE=origin/develop    # that version and the current one, in turns
```

Sizes of 2, 50 and 200 actors run 1200 ticks each, 7 times, always from the same seed. The actors are invincible and
hunt each other in a ring. **50 walled** is 50 such actors on a floor of 60 by 60 tiles
with blocks of walls, where they have to find ways around them (ADR 0023). They have attack orders instead of
hunting, since a hunter does not notice its prey through a wall (ADR 0025). **50 shut** is the same floor with a
closed part: all go for one actor that stands in it, so none can get there. The results are printed and saved as `build/bench/result.json`.

- **average** and **p95** (95 % of the ticks took at most this) are in microseconds: 1000 µs are 1 ms, and a tick has
  16 667 µs at 60 per second.
- **slowest** is the longest tick of a repetition, the first one included. What is done when the floor is set up,
  such as joining the corners of the walls, is not part of a tick.
- **spread**, in parentheses, is the highest minus the lowest of the repetitions.
- **no measurable change** means that the difference is within the larger spread, or within the 1 µs step of the clock.
- **state hash** is the final state. If two versions have different hashes, they did not do the same work, and their
  times cannot be compared directly.

`BASE` takes any git ref. The working tree is not touched: the version is copied to `build/bench/base/`, and it is
measured with the current benchmark code. A version whose simulation that code cannot drive fails with an error.

### What the numbers do not say

The times of `task bench` are from this computer and the desktop build of Godot. A phone's processor is slower, the web
build runs through WebAssembly, and a phone slows down as it gets hot. The benchmark does not draw, so this is not the
frame time. Use the numbers to compare two versions on one machine, not as what a player gets. Other programs running
at the same time widen the spread and can hide a small change.

### On a phone

The developer panel shows the time per frame and per tick on the device where the game runs, for the last 5 seconds,
with the same average and 95th percentile. A frame is the time from one frame to the next, so vsync keeps it at the
screen's refresh time or more. A browser may round its clock, which makes very short ticks show as 0.

The test scene `crowd` (`?scene=crowd`) measures a crowd instead: 20, 50, 100 or 200 enemies in the fight of
`task bench`, with hits that take health, so that numbers and health bars are drawn. One tap picks the size. After
10 seconds, the first not counted, it shows the frame times and copies them as text.
