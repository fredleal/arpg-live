# Roadmap

The flow comes first, then the game. Dates of finished and started milestones are real (all 2026); the others are
estimates, reviewed at each weekly retro.

| Milestone | Period | Delivers | Done when |
| --- | --- | --- | --- |
| M0 Foundation | Done, Dec 22 – Dec 24 | Environment, repos, docs and ADRs, Godot skeleton, quality and web build lanes, cloud tasks | The Phase 7 smoke test passes without touching the PC |
| M1 Prototype v0 | Done, Dec 24 | "One room, one hero, one enemy"; screenshot lane; reviewer; daily package | v0 playable on GitHub Pages, built by agent PRs; subscription decision taken |
| M2 Replay and dungeon | Done, Dec 24 – Dec 25 | `Recording`, replay lane with GIF, procedural dungeon, 3 enemies | Every gameplay PR arrives with a GIF and a state hash |
| M3 MVP | Started early, Dec 25 (planned Feb 9 – Mar 8) | Boss, loot, versioned save, golden image, performance lane | A full run is playable; the whole pipeline is live |
| M4 Portfolio | Mar 9 – Mar 29 | Site with devlog, README case study, agent metrics, demo video | The project can be shown in a 10-minute interview |

Already in the game from M3: the boss, loot, the save of the player, a run that goes on after the page is closed, three
floors, numbers that aim at a fair run, golden images and a check that stops a slower game.

Still open from the finished milestones: the Discord notifications (M0) and the subscription decision (M1, ADR 0006).

## After the second package: a companion

Fred chose a direction on Dec 25, 2026: a dungeon with hordes and a companion that fights by itself
(`docs/companion.md`). First the rules lose what locks them to one hero against everyone (#256 to #260). Then a
prototype in a test scene (#261 to #265) answers whether the idea is fun.

Fred played it on Dec 26 and 27. The parts work, the fight is not fun yet: damage could not be avoided by walking, and
too much time went by waiting. #310 to #313 brought rooms, weapons and a second ability. All of it waits until
after the first release.

## Before the first release: three classes

On Dec 27, 2026, after playing the prototype, Fred chose to release the game without the companion first: warrior,
archer and mage, a town and a church (`docs/base-version.md`, #341 to #364). One version to play each day; the release
on `main` was expected between Jan 2 and Jan 6, 2027. The first version, with the warrior, went into `develop` on Dec
27. The second, on Dec 28, has the three classes and rooms with crowds. The third adds harder floors, an elite on each
of them (#391) and a rare weapon for each class (#375), which completes the part to play. The fourth, on Dec 29,
adds the town, the gold, the dark light and the music. The warlock, who brings the companion, is the first novelty after it.

On Dec 28 six reviews found that the fight plays itself and that nothing is left to do after about three runs. Fred chose
"The debt" (`docs/game-design.md`). On Dec 29 Fred decided that people play before more is built: three of them until
Jan 3, then two batches of work, and version 1.0 between Jan 23 and Jan 30. The dates and what each step waits for are in
that page.

## Out of scope for the MVP

- Live streaming, overlays, Twitch or Kick integration.
- Multiplayer, accounts, monetization, mobile, Steam.
- A custom engine for the game (study track only).
- A custom voice/HUD "Jarvis" front-end (after M4, as a front-end project).

## Study track (outside the critical path)

| Module | Where | Learns | When |
| --- | --- | --- | --- |
| E1 Game shaders | `game/shaders` | Godot shading language (GLSL-derived): dissolve, outline, fog of war | From M2 |
| E2 Compute in the game | `RenderingDevice` | Workgroups, buffers, sync (CUDA concepts) via a flow field for hordes | M3 or later |
| E3 Renderer lab | `Isometric-ARPG` | Port OpenGL to SDL3 + SDL GPU, CMake, C++ golden images | After M4 |
| E4 HIP/ROCm | WSL/Linux | HIP kernel on the RX 9070 XT vs compute shader | Optional |
| E5 Recompilation | Lab repo (N64) | Per the lab plan | After the MVP |
| E6 WhatsApp channel | New repo | Custom Claude Code channel plugin for the WhatsApp Agent Platform API | After M2 |
