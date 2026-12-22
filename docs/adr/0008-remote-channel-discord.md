# ADR 0008: Remote channel: Discord

- **Status:** Accepted (revised on 2026-12-22: Discord replaces Telegram)
- **Date:** 2026-12-22

## Context

Fred needs to talk to a running local session and receive the daily package and CI alerts on his phone.

## Decision

A private Discord server `ARPG Live`. Notifications (daily package, failed `main` builds) arrive through
Discord webhooks called from GitHub Actions in `#agent-diary` and `#ci-alerts`. Conversations with a running
local Claude Code session go through the official Discord channel plugin (research preview), as bot DMs
allowlisted to Fred. A custom WhatsApp channel (WhatsApp Agent Platform API) is a later portfolio project.

## Alternatives considered

Telegram (official plugin, simpler, but no server/channels structure); WhatsApp via Baileys (unofficial, ban risk);
WhatsApp Business Cloud API (needs Meta Business account and public webhook).

## Rationale

Official channels support Telegram, Discord and iMessage, not WhatsApp. Discord adds a server with separate
channels for the diary, CI alerts and future bots, uses widely documented webhooks and bot APIs, and is the
usual home for game-dev communities, which makes the setup reusable if the project gains contributors.
