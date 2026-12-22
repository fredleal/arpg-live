# ADR 0012: Pull request previews on Vercel

- **Status:** Accepted
- **Date:** 2026-12-22

## Context

Fred reviews every PR and needs to play the version under review and see evidence without running a local
server. The preview is temporary; the evidence is not.

## Decision

Each push to a PR deploys the web build that CI already made to the Vercel project `arpg-live-preview`,
and replaces the previous preview of that PR. Closing the PR deletes it. Production stays on GitHub Pages
(ADR 0011); the Vercel project only has a placeholder page there, because Vercel requires a production
deployment before the first preview.

CI opens the build in a browser first, inside the required `godot-build` check, so a build that does not
boot cannot be merged. The screenshot is stored on the orphan branch `evidence` and shown in a single PR
comment with the URL and the tested commit.

## Alternatives considered

A subfolder per PR on GitHub Pages; a permanent `develop` environment; local previews only.

## Rationale

Vercel previews are what Fred's other projects use. Pages has one site per repository, and the service
worker of the published game would also control the preview subfolders. A `develop` branch, used in
`shopify-headless-store` and `pomodoro-rpg`, adds a second merge to every release. It was adopted later the
same day in ADR 0013, next to these previews and not instead of them.

Each preview has its own address, so a browser never shows a build cached from an earlier one. Like Pages,
previews send no COOP/COEP headers, so they exercise the same workaround.
