# ADR 0010: Test framework: gdUnit4

- **Status:** Accepted
- **Date:** 2026-12-22

## Context

The "Godot quality" CI lane needs unit tests that run headless and emit a structured report that the
evidence contract and the reviewer agent can consume. `docs/architecture.md` already named gdUnit4 in
the lane table; this ADR records the decision properly, with the data behind it, because a test
framework shapes every future PR and should not live in a table cell.

The engine is pinned to Godot 4.8 (ADR 0001), which narrows the field.

## Decision

Use **gdUnit4** (`godot-gdunit-labs/gdUnit4` — the project moved org; it is no longer
`MikeSchulze/gdUnit4`), installed as an addon under `game/addons/gdUnit4/`.

Locally and in CI the entry point is the same: `task test`.

**Amended in T4 (2026-12-22).** The addon is fetched by `task setup:gdunit` at a pinned commit instead
of being committed, which keeps third-party code out of reviews. CI calls `task test` rather than
`gdUnit4-action`, because CI jobs contain no logic (AGENTS.md); gdUnit4 writes its own JUnit XML and HTML
reports, which CI uploads. The pin is v6.2.3, the latest release. Its compatibility table stops at Godot
4.7.1, but it was checked on 4.8: passing tests exit 0 and failing tests exit 100. Move to v7 once
released, since that line lists 4.8.

## Alternatives considered

**GUT** (`bitwes/Gut`) — the more widely adopted framework. **Plain GDScript assertion scripts** with
no framework.

## Rationale

Measured on 2026-12-22:

| | GUT | gdUnit4 |
| --- | --- | --- |
| Stars | 2,820 | 1,355 |
| Repositories using the addon | 825 | 423 |
| Contributors | 55 | 35 |
| Commits in the last 90 days | 0 | 100 |
| Issues closed in the last 90 days | 1 | 87 |
| Open issues | 86 | 35 |
| Supports Godot 4.8 | No | Yes |

GUT has the larger community — roughly twice the adoption — so this is not a popularity choice. It is
a choice driven by three project-specific requirements:

1. **Godot 4.8 support.** GUT's latest release targets 4.7.x, its main branch targets 4.6.x, it has no
   4.8 branch, and its last commit was 2026-08-18. gdUnit4 added `4.8` to its own CI matrix on
   2026-12-15.
2. **An official CI action.** The evidence contract needs structured test reports, not scraped stdout.
3. **A scene runner.** gdUnit4 can load a scene, simulate keyboard, mouse and input actions, and
   advance a given number of frames. The M2 replay lane needs exactly this; with GUT it would have to
   be built by hand.

Accepted risk: gdUnit4 is the smaller project with a narrower maintainer base. The mitigation is that
tests are ordinary GDScript and `task test` isolates the command, so if the project stalls, migrating
assertions is tedious work rather than a blocker.

Revisit if gdUnit4 goes quiet for two consecutive Godot feature releases, or if GUT ships 4.8 support
with renewed activity.
