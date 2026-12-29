# 0072. A beat for what is automatic

Status: accepted. Date: 2026-12-28. Issue #419.

## Context

In the marks test room, music and fight should feel like one thing, without asking the player to press on the beat.

## Decision

- A run can have a beat in ticks (`Simulation.beat_ticks`); without one nothing changes.
- Off the beat, the basic attack does not strike, no attack begins to be prepared and no wave lays a warning. They wait
  for the next beat. Commands answer in the tick of the press.
- The simulation knows nothing of music: the music is placed by the tick count and moved back when it drifts.

## Alternatives considered

- Moving the fight to the clock of the audio: the run would depend on the device and could not be replayed.
- Rounding cooldowns to whole beats: an attack that waits for reach would still start between two.

## Rationale

The tick is the only clock of a run, so the music follows it and never the other way round.
