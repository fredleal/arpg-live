# ADR 0019: Developer commands are commands of the simulation, off unless allowed

- Status: Accepted
- Date: 2026-12-24

## Context

The developer panel (issue #49) has to create situations: invincibility, healing, death, teleport and new actors. A
run with them must still replay to the same result, and a normal game must not obey them.

## Decision

- They are `SimCommand`s with a `kind`, applied by `DeveloperCommands` in the tick, like move and attack.
- A `Simulation` obeys them only when it was created to allow them. The choice is the optional `developer` key of a
  scenario or recording.

## Alternatives considered

- The panel changing actors directly: the change would not be in a recording, so a replay would differ.
- A separate command class and list: two queues whose order in a tick would need its own rule.

## Rationale

One path into the simulation keeps replays exact, and off by default is safe. The state hash is unchanged: it does not
include invincibility, which shows in the health that follows.
