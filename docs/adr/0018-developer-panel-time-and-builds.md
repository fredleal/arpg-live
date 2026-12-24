# ADR 0018: The developer panel controls time in `World`, and is chosen at export

- Status: Accepted
- Date: 2026-12-24

## Context

The developer panel (issue #49) has to pause and change the speed without changing the result of a run, and it must
not be in the game published from `main`.

## Decision

- `World` decides how many times it calls `Simulation.step` in a physics frame (`speed`, `paused`). The simulation
  still only sees whole ticks.
- `task export:panel` writes `game/developer_panel.flag` for pull requests, `develop` or `DEV_PANEL=1`, and removes
  it otherwise. The editor always has the panel. Without the flag the game never creates it.

## Alternatives considered

- `Engine.time_scale` or a different physics rate: it changes every tween and timer, and a slow speed would
  depend on the engine.
- A second set of export presets with a feature tag: it duplicates the web page script of each preset.

## Rationale

One place schedules ticks, and leaving the decision out is safe. The panel scripts are still inside a published
package, unused. Replay checks cover the ticks; golden images do not exist yet (ADR 0017).
