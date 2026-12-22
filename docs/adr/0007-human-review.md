# ADR 0007: Human review, WIP limit and TDD

- **Status:** Accepted
- **Date:** 2026-12-22

## Context

Agent output without review degrades into low-quality code.

## Decision

Only Fred merges. At most 3 PRs waiting for him. Red/green TDD for game logic. PRs around 400 changed lines at most.

## Alternatives considered

Auto-merge on green checks.

## Rationale

Experienced practitioners report that agents sustain daily coding only with review and XP practices; red/green TDD is a recommended agentic pattern.
