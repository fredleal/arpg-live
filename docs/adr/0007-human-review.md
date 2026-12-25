# ADR 0007: Human review, WIP limit and TDD

- **Status:** Accepted
- **Date:** 2026-12-22

## Context

Agent output without review degrades into low-quality code.

## Decision

Only Fred merges. At most 3 PRs waiting for him. Red/green TDD for game logic. PRs around 400 changed lines at most.

**Changed on 2026-12-24:** the `review` check is red while the reviewer agent asks for changes, or when it did not run.
As a required check of `develop` and `main`, it blocks the merge. A green one never merges by itself.

**Changed until 2027-01-03:** the limit is 14 instead of 3. The subscription has twice its usage until then, and with 3
the agents stop for most of a night. The cost is more to review at once and more conflicts between pull requests.

## Alternatives considered

- Auto-merge on green checks.
- A review that only adds a label: six pull requests were merged before their review ended or its problems were fixed.

## Rationale

Experienced practitioners report that agents sustain daily coding only with review and XP practices; red/green TDD is a
recommended agentic pattern. When the subscription is at its limit, merges wait until it renews: a short delay costs
less than a problem in `develop`.
