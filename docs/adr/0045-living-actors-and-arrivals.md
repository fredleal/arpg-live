# ADR 0045: The tick goes only through the living, and an arrival waits a tick

- Status: Accepted
- Date: 2026-12-26

## Context

A tick and every search for targets walked through every actor that ever lived: 1,000 dead made a tick with
50 living 86% slower. Waves of enemies also need the rules to add an actor during a run.

## Decision

- `NearBodies.living` lists the actors that have not died, in the order they were added. The tick and the
  searches go through it. `die` takes an actor off the list and out of its cell, by replacing the list, so a
  loop over it goes on as it began. `Simulation.actor` and `actors` still give the dead, and so does the state hash.
- `ArrivalRules.arrive` adds an actor at the free spot nearest to a point, or none when there is no room.
  It first acts on the next tick (`SimActor.first_tick`), wherever in a tick it arrives.
- A developer command adds an actor as before: it acts on the same tick.

## Alternatives considered

- Skipping the dead inside one list of all actors: each tick still pays for every one of them.
- Removing the dead from the simulation: guards, drops and scenarios find them by id.
- Acting at once on arrival: whether it acts in that tick would depend on which rule added it.

## Rationale

Ids and the order of acting do not change, so every recording keeps its hash. A revive, which no rule has,
would have to put the actor back on the list.
