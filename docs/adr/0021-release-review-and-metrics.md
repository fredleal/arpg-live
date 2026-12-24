# ADR 0021: Review and measure each release as a whole

- **Status:** Accepted
- **Date:** 2026-12-24

## Context

The first release had 78 commits and more than 6,000 lines, and got the same review as a small pull request. Nobody
looked at how the changes work together, and there were no numbers to tell later when the game became heavy.

## Decision

- Pull requests into `main` have their own reviewer (`release-review.yml`), with a stronger model. It gets the diff by
  area, the criteria of the issues, and the problems that earlier reviews reported. It cannot block or merge.
- Every merge will save its numbers, and every release will have a version and a page that compares it with the last
  one (issues #70 to #73).
- Numbers that do not depend on the machine (download size, draw calls, lines) are compared over time. Times are only
  compared between two versions measured on the same machine in the same job.
- A worse number is a warning. Blocking a merge because of it stays in M3.

## Alternatives considered

One reviewer for everything; several reviewers per release, one for each area; a target for the number of lines.

## Rationale

A review of one change cannot see two changes that fail together. One reviewer that reads everything can, and costs one
long run per release instead of several. Comparing times from different machines would show changes that do not exist.
A target for lines would be met by removing tests or comments.
