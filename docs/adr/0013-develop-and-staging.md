# ADR 0013: `develop` branch and staging environment

- **Status:** Accepted
- **Date:** 2026-12-22

## Context

Cloud agents will soon open several PRs a day. Each PR has its own preview (ADR 0012), but two PRs that
work alone can break together, and every merge into `main` goes straight to the public game.

## Decision

Work branches start from `develop` and are merged into `develop`. Each merge updates one fixed address,
https://arpg-live-staging.vercel.app. A release is a PR from `develop` into `main`, merged by Fred, and
only that updates GitHub Pages. `hotfix/` branches start from `main` and are merged back into `develop`.

Since #104 staging is published only when the game changed. It serves `game.txt`, which names its game, so a deployment
that Vercel refused is made up for by the next merge.

`main` stays the default branch. Both branches have the same ruleset.

| Environment | Address | Updated by |
| --- | --- | --- |
| Preview | One per PR, deleted when it closes | A push that changes the game of the PR |
| Staging | https://arpg-live-staging.vercel.app | Merge into `develop` that changes the game |
| Production | https://fredleal.github.io/arpg-live/ | Merge into `main` |

## Alternatives considered

Previews only, with every merge published; `develop` as the default branch.

## Rationale

This is the flow of `shopify-headless-store` and `pomodoro-rpg`. It costs one extra merge per release and
is cheapest to adopt before the agents start. Keeping `main` as the default means visitors see the released
code, and that an issue closes when its change is released, not when it reaches staging.

Staging is public, so it can be opened on a phone without a Vercel login. The repository is public too, so
nothing new is exposed.
