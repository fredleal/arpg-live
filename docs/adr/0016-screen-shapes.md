# ADR 0016: One game for any screen shape

- Status: Accepted
- Date: 2026-12-24

## Context

The game runs in a browser on computers, tablets and phones, held sideways or upright. The camera had a fixed
height, so a tall window cut off the sides of the room.

## Decision

- One layout for every device. The interface uses a square base size of 720 by 720 with the stretch mode
  `canvas_items` and the aspect `expand`, as the Godot guide `tutorials/rendering/multiple_resolutions`
  recommends for landscape and portrait. The desktop window still opens at 1280 by 720.
- The camera shows at least a minimum width and height in meters. On a wide screen the height decides; on a
  narrow one the width does, and more ground shows above and below the room.
- Every scene must work in wide and upright screens. Gameplay reads commands, never a specific device.
- Console and handheld ports are a possible future, not a goal. Nothing is built for them now. The engine-free
  rules and the commands are what keep them possible.

## Alternatives considered

- Lock the screen to landscape: phones held upright would not be usable.
- `keep` aspect with black bars: an upright screen would be mostly bars.
- A layout per device: more work for every scene, with nothing that needs it yet.

## Rationale

It uses the engine's own settings plus one line of camera math, and it works for window resizing and phone
rotation without a reload. The cost is that the room looks small on a narrow phone.
