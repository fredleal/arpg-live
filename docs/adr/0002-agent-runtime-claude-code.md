# ADR 0002: Agent runtime: Claude Code (native)

- **Status:** Accepted
- **Date:** 2026-12-22

## Context

The agent must work unattended during Fred's work hours, pick issues, open PRs and report back.

## Decision

Use Claude Code natively: cloud scheduled tasks with GitHub triggers for the issue worker and a daily package task; local Claude Code sessions in WSL2 for interactive work. Hermes Agent is deferred (optional after M2).

## Alternatives considered

Hermes Agent as orchestrator with a local model brain; OpenClaw; a custom orchestrator.

## Rationale

Claude Code now ships cloud scheduled tasks (schedule, API and GitHub triggers), background sessions and channels. It runs with the PC off, has fewer moving parts and is the same tool Fred uses at work and that appears in job postings. The Claude Code team's own workflow (parallel sessions, CLAUDE.md learnings from PRs, verification loops) is the reference.
