# Time per tick

How long one tick of the simulation takes, without scene, drawing or file reading.

```bash
task bench                        # the current code, about 15 seconds
task bench BASE=origin/develop    # that version and the current one, in turns
```

Sizes of 2, 50 and 200 actors run 1200 ticks each, 7 times, always from the same seed. The actors are invincible and
hunt each other in a ring. **50 walled** is 50 such hunters on a floor of 60 by 60 tiles
with blocks of walls, where they have to find ways around them (ADR 0023). The results are printed and saved as `build/bench/result.json`.

- **average** and **p95** (95 % of the ticks took at most this) are in microseconds: 1000 µs are 1 ms, and a tick has
  16 667 µs at 60 per second.
- **spread**, in parentheses, is the highest minus the lowest of the repetitions.
- **no measurable change** means that the difference is within the larger spread, or within the 1 µs step of the clock.
- **state hash** is the final state. If two versions have different hashes, they did not do the same work, and their
  times cannot be compared directly.

`BASE` takes any git ref. The working tree is not touched: the version is copied to `build/bench/base/`, and it is
measured with the current benchmark code. A version whose simulation that code cannot drive fails with an error.

## What the numbers do not say

They are from this computer and the desktop build of Godot. A phone's processor is slower, the web build runs through
WebAssembly, and a phone slows down as it gets hot. Drawing is not measured, so this is not the frame time. Use the
numbers to compare two versions on one machine, not as what a player gets. Other programs running at the same time
widen the spread and can hide a small change.

## On a phone

The developer panel shows the time per frame and per tick on the device where the game runs, for the last 5 seconds,
with the same average and 95th percentile. A frame is the time from one frame to the next, so vsync keeps it at the
screen's refresh time or more. A browser may round its clock, which makes very short ticks show as 0.
