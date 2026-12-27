# 0052: A left run goes on from a snapshot of the whole state

Status: Accepted
Date: 2026-12-26

## Context

A player who leaves the page must be able to go on with the run (#223). Replaying the commands rebuilds it exactly,
but a run of 10 minutes takes about half a minute to replay in a browser, and the limit is 2 seconds.

## Decision

`Snapshot` (`game/core/`) saves everything the simulation holds and builds it again. Every object goes into one
table, so that two names for one object stay one object. A resource of a file is saved as its path, one made during
the run by its values. `SnapshotFields` names the saved variables of each class of `game/sim/`, and a test fails for
a variable that no list names. The bytes start with their hash, and only the build that wrote them may read them.

`Rng` gained `saved` and `restore`, because its place in the draws is state too.

## Alternatives considered

- Replay the commands: exact with no extra code, but far too slow.
- Save every variable found by reflection: nothing to list, but what is only a cache would be saved too, and a new
  variable of a kind that cannot be saved would be found late.
- A `save` and a `load` function in each class: more code, and as easy to forget.

## Rationale

A new variable needs one word in a list, and a test says when it is missing. The simulation itself stays as it was.

## Consequences

A kept run is dropped by a new build. Every new state of the rules has to be listed in `SnapshotFields`.
