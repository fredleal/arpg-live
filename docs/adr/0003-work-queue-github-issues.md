# ADR 0003: Work queue: GitHub Issues + Projects

- **Status:** Accepted
- **Date:** 2026-12-22

## Context

Agents need a queue that links directly to branches, PRs and CI.

## Decision

GitHub Issues and a GitHub Project with state labels (agent:ready, agent:working, waiting-for-fred, pre-approved, blocked, needs-info) and an 'Agent task' issue form.

## Alternatives considered

Notion board; Linear.

## Rationale

Issue events trigger cloud scheduled tasks; agents use gh without extra connectors; everything is visible in one place.
