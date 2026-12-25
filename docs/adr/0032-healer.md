# ADR 0032: A healer: a second attack that heals a friend

- Status: Accepted
- Date: 2026-12-25

## Context

The healer (issue #182) helps the other enemies, so that the player has to choose whom to attack first. Until now an
actor could only hurt others, and a hunter looked only at its prey.

## Decision

- A kind with a `heal` is a healer, decided in `HealerRules`. The heal is a second attack, as the volley of the boss
  (ADR 0031): the actor holds the attack it uses now, and `healing` above 0 gives health instead of taking it. So it
  has the reach, the cooldown and the preparation of any attack (ADR 0024).
- Friends are the actors that hunt the same prey, as for arrows (ADR 0028). There are still no factions.
- A heal needs its friend in reach and in sight during the whole preparation, and not only at the end as a blow does.
  Losing it counts as a miss: the cooldown starts there.
- The healer does its work also while it does not notice its prey. Its weak attack is only for when it is alone,
  because both share one cooldown.
- A `heal` event says how much health the friend really got.
- In the dungeon it takes the last place of a group of at least `healer_group`. No random number is drawn for it, so
  the dungeons of all seeds keep their rooms and places.
- The state hash is unchanged: a heal shows in it through health.

## Alternatives considered

- A cooldown of its own for the heal: one more number in the state, only for a healer that heals and shoots at once.
- The friend with the lowest share of health: a small enemy would take the heal from a brute that lost more.
- The healer as one more enemy in the room: rooms would get fuller, which is another change of difficulty.

## Rationale

The smallest rule that meets the issue. Runs without a healer behave and hash as before.
