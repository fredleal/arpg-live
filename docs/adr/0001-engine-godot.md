# ADR 0001: Engine: Godot 4.8

- **Status:** Accepted
- **Date:** 2026-12-22

## Context

GLFW, GLM and OpenGL are libraries, not an engine. Building an engine from scratch would take years and could not be reviewed safely by a non-specialist.

## Decision

Use Godot 4.8, pinned to the exact release `4.8-stable`. Typed GDScript for gameplay; C++ via GDExtension only where the profiler demands it; GLSL-derived shaders and RenderingDevice compute for graphics study.

## Alternatives considered

Custom engine (GLFW + OpenGL, Hazel-style); framework (SDL3 GPU, raylib, bgfx); Unity; Unreal.

## Rationale

Scenes and resources are text, so diffs are reviewable and agents can edit them. Headless editor, CLI exports and Movie Maker mode enable automated evidence. Mature MCP plugins exist (godot-ai). Unity remains more marketable for studio jobs, which is not the target here.

## Version pin

`4.8-stable` (released 2026-12-10) replaces the 4.6 line named during planning. The switch cost
nothing because no game code existed yet, while the 4.6 line stopped receiving patches at 4.6.3
(2026-05-20), two feature releases behind. The pin must be identical in three places or headless
export breaks: the Windows editor, the WSL binary, and the CI export templates folder, which must
be named exactly `4.8.stable`. If 4.8 proves unstable in CI during the first weeks, fall back to
`4.7.2-stable`, the fully patched previous feature release.
