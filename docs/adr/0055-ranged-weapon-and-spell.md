# 0055: A burst radius makes a bolt and a spell

Status: Accepted
Date: 2026-12-26

## Context

The mage's staff (#312) shoots a projectile that hurts a small group, and casts a spell on the floor where the
player aims. A weapon is data that sets the attacks of the hero (ADR 0053).

## Decision

`AttackStats` gets one number, `burst_radius`. An arrow with it bursts where it stops: on an actor, at a wall, at the
edge or at the end of its flight. A strong attack with it is a spell: the `blow` command, with the same cooldown,
interruption and reactions, hits everyone around an aimed point instead of around the striker (`SpellRules`).

The command may carry the aim. Without one it goes to the enemy in reach with the most enemies around it. With no
enemy in reach it is ignored and costs no cooldown. An aim beyond reach is cut back, and one behind a wall is ignored.

A weapon also says what percent of its health the hero has with it. The staff gives 70.

The simulation gains one piece of state, `blow_at`, saved in snapshots and, only while a spell is cast, in the state
hash. The tick changes only for attacks with a burst radius, so other recordings keep their hashes.

## Alternatives considered

- A command and a cooldown of its own for the spell: the hero has one strong attack, and the controls exist.
- A slower attack to make the mage weaker up close: it would also weaken it from far away.

## Rationale

One number that means "around where it lands" covers both attacks, and reuses the arrow and the blow.

## Amendment: an aim behind a wall (2026-12-28)

An aim behind a wall is cut back to the wall, as one beyond reach is cut back to the reach. Before, the command was
ignored. A stick or a thumb gives a direction, and the game aims as far as the reach allows. Close to a wall that is
nearly always behind it, so the spell, the ice, the trap and the meteor did nothing. A skill still does nothing, and
costs nothing, while no enemy that the user sees is near enough.
