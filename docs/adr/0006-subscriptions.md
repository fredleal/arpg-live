# ADR 0006: Subscriptions and token budget

- **Status:** Accepted
- **Date:** 2026-12-22

## Context

Unattended agents consume more usage than interactive work; cloud scheduled tasks draw from the same subscription.

## Decision

January: Claude Pro (+ optional ChatGPT Plus for Codex as a second executor). Decide on Jan 18 with data: if review is the bottleneck, keep; if limits are hit before noon and at least 70% of PRs merge, move to Claude Max; below 50% merge rate, improve issues instead of upgrading.

## Alternatives considered

Max or Ultra from day one.

## Rationale

Measure before paying 5x more. Usage credits can cover a peak week.
