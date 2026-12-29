# 0073. The last input chooses the layout of the screen

Status: Accepted

Date: 2026-12-28

## Context

A computer showed the large round buttons made for thumbs, and every readout at once (issue #417). The game has
two layouts now: one for mouse, keys and gamepad, and one for touch. It has to know which to show, also on a
laptop with a touch screen or a phone with a gamepad.

## Decision

The last input chooses, as `HintDevice` already tells it: a touch gives the layout for touch, a key, the mouse or
a gamepad the other one. A loose stick and the click that a touch also sends do not count. Before any input, a
screen that takes touch starts with touch. The option "Screen" can fix either layout.

`ScreenLayout` only places and hides the buttons that are there. It sends no command and changes no rule
(ADR 0063).

## Alternatives considered

- **Ask what the machine is** (the browser's user agent, or whether it has a touch screen). A laptop with a touch
  screen would get large buttons, and a phone with a gamepad would keep them.
- **Two scenes of the game**, one per layout. Every new control would be added twice.
- **A setting only.** A new player would have to find it before the screen made sense.

## Rationale

What the player just used is what they use next, and it needs no choice from them. Who holds both at once, and
does not want the screen to change, fixes it in the options.
