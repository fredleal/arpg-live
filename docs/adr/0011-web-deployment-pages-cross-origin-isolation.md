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

## Amendment: service worker gaps (T4, 2026-12-22)

The PWA option alone is not enough. Both gaps below are closed by a script in the preset's
`html/head_include`, and `task export:web` fails if either part is missing.

**Blank first visit.** Godot 4.8 registers the service worker and reloads the page before
the worker is active, then gives up because the worker "already exists". Served locally without the two
headers, the stock threaded export booted on 0 of 5 first visits in headless Chromium and needed a manual
reload. The script waits for the worker and reloads once; with it, 5 of 5 first visits booted.

**Stale build after a deploy.** The worker serves the game from its cache, and a new worker is not
activated. After a new build was published, a returning visitor still saw the old one on all three visits
tested. The script checks for a new worker on load and activates it, which reloads the page.

The Context section is also wrong on one point: in Godot 4.8 a new web preset has threads **off** by
default. This project turns them on explicitly. A build without threads booted on 5 of 5 first visits with
no service worker, so it remains the simplest fallback: it needs neither workaround.

## Amendment: installing on a phone (#134)

The web build has its own page (`game/features/phone_app/shell.html`), manifest and icons. Godot's export
offers only part of what a phone asks for, so `scripts/export-web.sh` copies them over the export. It also
changes two things in Godot's service worker, and fails if it cannot: a failed answer is no longer kept, and
without the network every page address opens the cached game. `task test:web` checks both.
