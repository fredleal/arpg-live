# 0061: A worn weapon can carry its own basic attack

Status: Accepted
Date: 2026-12-27

## Context

The weapon that drops must be one the class can use, and one of each class changes how it plays (#353). Until now
a worn item only added numbers, and the basic attack was that of the class (ADR 0053).

## Decision

An `Item` may have an `attack`. While it is worn, it takes the place of the basic attack of the actor. It is in the
state hash, in recordings and in the save. A `ClassWeapons` file for each class names the weapons that drop for
it: when a floor is filled, they replace the weapons in the drop tables of its enemies and chests, so the
simulation knows nothing of classes and draws from `rng` as before.

## Alternatives considered

- Choosing the weapon after the draw, inside the simulation: it needs one more draw and the class in the rules.
- Weapons as part of `HeroClass`: the archer and the mage have weapons before they have a class file.

## Rationale

Recordings already hold whole drop tables, so they replay without reading any class file.
