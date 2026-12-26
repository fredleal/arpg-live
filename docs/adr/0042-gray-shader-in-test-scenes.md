# ADR 0042: A test scene shows the game in gray with a screen shader

- Status: Accepted
- Date: 2026-12-25

## Context

Issue #232 asks that every meaning with a color can also be told apart in gray, and that a test scene shows it.

## Decision

`game/tests/scenes/gray.gdshader` turns what is behind it gray. One `ColorRect` over `signs_gray.tscn` uses it.
The game itself loads no shader for this.

## Alternatives considered

- The saturation of the environment, as in `characters_gray.tscn`: it leaves texts, numbers and the small map in
  color.

## Rationale

It is the idiomatic way in Godot to filter the whole screen (`hint_screen_texture`), and it works in the
Compatibility renderer of the web build.
