# ADR 0077: A laboratory for versions that may be thrown away

- **Status:** Accepted
- **Date:** 2026-12-29

## Context

Fred wants to play several versions of the game with a different tone, and keep what is more fun. On the way to `night`,
one idea becomes many pull requests, each with a review, about an hour of CI and tests for code that may be deleted the
next day. That price is right for the game that stays, not for a question.

## Decision

- A version of the laboratory is one branch `lab/<name>`, made from `night` by one agent from start to end.
- Every push runs `.github/workflows/lab.yml`: export, open the menu, the start and one fight in a browser, and publish at
  `https://arpg-live-lab-<name>.vercel.app`. There is no pull request, review, golden picture, speed gate or new test, and
  `task check` is not needed.
- Before it is shown to Fred, a robot plays it: `task simulate RUNS=20 DUNGEONS=4 CAREFUL=1`, without a script error.
- Each version starts with one question that playing it answers, written in the message of its first commit.
- The branch is never merged. What Fred chooses is built again on `night` in small pull requests. The branch is then
  only an example to read. Fred deletes the losers and their Vercel projects.

## Alternatives considered

- Versions chosen by the address (`?v=descent`) inside the main game: each version needs hooks in the rules, they stay
  after it is thrown away, and a version can only change what has a hook.
- A draft pull request for each version: it runs the whole pipeline.

## Rationale

A separate branch can change anything, costs the main game nothing and disappears without a trace. A separate address
also keeps the saved games of the versions apart. The price is that the winner is written twice, which is on purpose:
the second time it is known what is needed.
