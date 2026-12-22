# ADR 0011: Web deployment: GitHub Pages with cross-origin isolation

- **Status:** Accepted
- **Date:** 2026-12-22

## Context

A playable web build published automatically on every merge is the centrepiece of the portfolio goal.
The roadmap puts it in M0 and the architecture assigns it to the "Godot build + web deploy" lane,
targeting GitHub Pages.

Godot 4 web exports use threads by default. Threads require `SharedArrayBuffer`, which browsers only
expose to cross-origin isolated pages. Cross-origin isolation requires two response headers:

```
Cross-Origin-Opener-Policy: same-origin
Cross-Origin-Embedder-Policy: require-corp
```

**GitHub Pages cannot send custom response headers.** Without them the build loads to a blank screen
and hangs during initialization. No document in this repository mentioned this before this ADR, so the
first web deploy would have failed in a way that looks like a broken game rather than a hosting
mismatch.

## Decision

Keep GitHub Pages, and enable **Progressive Web App → Enable** in the web export preset, which keeps
"Enable Cross Origin Isolation Headers" on. Godot then ships a service worker that simulates the two
headers, which is the engine's supported workaround for hosts that cannot set them. Pages already
serves over HTTPS, which the service worker requires.

Separate **building the web artifact** from **deploying it** in the workflow: the build job produces
the artifact and uploads it; a deploy job consumes it. The build job must not know where the artifact
is going.

The deployed URL must be opened and confirmed to boot before the web lane is considered done. A green
export step is not evidence that the game runs.

## Alternatives considered

**Disable thread support** in the export preset — works on Pages with no service worker, at the cost of
threads. **Cloudflare Pages** — free, sets real headers through a `_headers` file. **itch.io** — has a
"SharedArrayBuffer support" toggle.

## Rationale

Pages is already in the plan, costs nothing, needs no extra account, and keeps the whole pipeline
inside GitHub where the issues, PRs and CI already live. The PWA option is the engine's own answer to
this exact constraint, so it is the smallest change that keeps the plan intact.

Disabling threads was rejected because it silently removes capability from the engine to work around a
hosting limitation, and that trade would have to be revisited the moment the game needs threads.

The build/deploy split is what makes this decision cheap to reverse. Moving to Cloudflare Pages or a
custom domain later changes the deploy job and two things only: the base path, and whether the service
worker is still needed. The build stays byte-identical. This mirrors the shape of
`deploy-storybook.yml` in `fredleal/template-saas-ecommerce`, which already separates these concerns.
