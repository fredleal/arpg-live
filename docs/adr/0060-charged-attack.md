# 0060. Holding the basic attack makes a charged one

Date: 2026-12-27. Status: accepted.

## Context

A charged attack gives a choice in every fight without one more button (issue #344). The device knows when a button
goes down and up, and the rules must not.

## Decision

The charged attack is a `CommandAbility` of the weapon (`Weapon.heavy`). One command raises the weapon and one, with a
direction, lets go. The simulation counts the ticks between them and decides. A device always follows letting go with
the attack order it gave before at the press, so a short press makes the normal attack without a rule in the device.
The normal attack therefore happens when the button is let go.

## Alternatives considered

- Attack on the press as before and charge after a delay: no wait for a tap, but every charged attack starts with a
  normal one.
- The device measures the time and sends the charged attack: the rule would be outside the simulation, and a robot or
  a recording could skip the wait.

## Rationale

Two commands keep the whole rule in the tick, where the hash, recordings, the kept run and robots see it. A weapon
without `heavy`, such as the staff, keeps attacking at the press.
The first 12 ticks of a hold are neither seen nor heard, so that a tap stays quiet.
