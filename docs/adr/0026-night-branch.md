# ADR 0026: The branch `night` collects the work of the agents

- **Status:** Accepted
- **Date:** 2026-12-24

## Context

An agent finishes an issue in about 11 minutes, and 6 work at once. Only Fred merges (ADR 0007), so while he is away
the queue fills up, issues that depend on another one wait, and pull requests that start from the same commit conflict.

## Decision

Agents branch from `night` and open their pull requests into it. The job `night-merge` merges one when the build, the
tests and the review passed (and, since issue #226, the speed gate of `docs/metrics.md`). Later, one pull request from `night` into `develop` is reviewed as a whole, and Fred
merges it.

- CI merges, never an agent. The job only knows the branch `night`. The rulesets keep `develop` and `main` closed to it.
- The checks of a pull request can be older than the last merge. So the job merges on its own machine, runs the linter
  and the tests on that result, and pushes exactly that.
- A pull request that changes the rules of the pipeline is never merged by it: it would judge itself.
  The job runs the script and the `Taskfile.yml` of `night`, not those of the pull request.
- The same holds for what accepts a result (`docs/growth/`, the approved pictures) and for the code that decides the
  speed gate and the golden pictures (since issue #331). Only Fred accepts a heavier game or a new look. The paths
  are `own_rules` in `scripts/night.sh`.
- `task night:retry` starts a `metrics` job again that stopped without a verdict of the speed gate, once.
- Each pull request is a merge commit, so that one can be undone alone.

## Alternatives considered

- A higher limit of waiting pull requests: dependent issues still wait, and conflicts grow.
- Agents that may merge: the same permission would open `develop`.
- Auto-merge of GitHub: somebody has to turn it on in each pull request, and it does not test the merged result.

## Rationale

`develop` stays as safe as before, and waiting costs nothing. The price is a big pull request to read, and that a
choice nobody liked can have others built on it by then.

The job guards against mistakes and shortcuts, not against an agent that wants to break in: GitHub takes the workflow
file from the pull request, and an agent that can push a branch can push to `night` too. What keeps the game safe is
that only Fred merges into `develop` and `main`, which the rulesets enforce.
