# ADR 0005: Local environment: WSL2

- **Status:** Accepted
- **Date:** 2026-12-22

## Context

Local work needs Linux parity with CI and safe command execution.

## Decision

Ubuntu 24.04 on WSL2 with a dedicated user; Claude Code installed inside WSL; VS Code connected to WSL. Native Windows Claude Code only for bootstrap and WSL repair.

## Alternatives considered

Native Windows only; a full VM.

## Rationale

Same toolchain as CI (Godot headless, xvfb). Claude Code sandboxing is supported on WSL2 and not on native Windows.
