# 0051: A deck can offer power-ups when a wave is over

Status: Accepted
Date: 2026-12-26

## Context

The companion prototype (#265) offers a choice between waves. Waves last as long as the player needs, so the fixed
ticks of a deck (ADR 0048) would fall in the middle of them.

## Decision

`PowerUpDeck.after_waves` makes an offer when a wave of a room is over and another one is to come. The wave rules call
`PowerUpRules.wave_over`, inside the tick, so that replays and robots see the same offer without a new command.

## Alternatives considered

- The scene calls `PowerUpRules.offer`: the scene would change the state, and a replay would not make the offer.
- Ticks guessed in the deck: an offer would come early or late.

## Consequences

It is off by default and is not written then, so other runs and recordings keep their hashes.
