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

**Changed on 2026-12-24:** a push deploys only when the game changed (#104). `scripts/preview.sh` names the game by a
hash of the files that the web export reads, the tasks and the script that export, and the version of Godot, without
the commit. A new file that changes the build must be added to `game_id` there.

| The game is the same as | The comment links to |
| --- | --- |
| The base branch of the PR, or staging | That address, with no deployment. If staging has another game, it says so |
| The last preview of the PR | That preview, with the commit it was made from |
| Neither | A new preview |

When Vercel refuses because of its daily limit, the job passes with a warning and the comment says that the link is out
of date. The screenshots are always new.

## Alternatives considered

A paid plan; a preview only after the review approves, which would come too late to help the review. A subfolder per
PR on GitHub Pages; a permanent `develop` environment; local previews only.

## Rationale

The free plan allows 100 deployments a day, and on Dec 24 they ran out: 7 jobs failed. In 73 builds of that day, 26
had a game that was already online.

Vercel previews are what Fred's other projects use. Pages has one site per repository, and the service
worker of the published game would also control the preview subfolders. A `develop` branch, used in
`shopify-headless-store` and `pomodoro-rpg`, adds a second merge to every release. It was adopted later the
same day in ADR 0013, next to these previews and not instead of them.

Each preview has its own address, so a browser never shows a build cached from an earlier one. Like Pages,
previews send no COOP/COEP headers, so they exercise the same workaround.
