# ADR 0004: Documentation lives in the repository

- **Status:** Accepted
- **Date:** 2026-12-22

## Context

Agents and humans need one source of truth that is versioned and reviewed.

## Decision

Markdown in the repository is canonical. AGENTS.md holds the rules for any agent; CLAUDE.md imports it. Obsidian keeps Fred's personal study notes; Notion only for sharing outside GitHub.

## Alternatives considered

Migrating everything to Notion.

## Rationale

AGENTS.md is an open standard under the Linux Foundation's Agentic AI Foundation. Repo docs are read offline at zero token cost and change through PRs.
