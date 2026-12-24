# Releases

A release is a pull request from `develop` into `main` (ADR 0013). Only Fred merges it. ADR 0021 says why it has its
own review.

## Before opening it

1. No open pull request fixes something that is broken on `develop`, and the checks of `develop` are green.
2. Play https://arpg-live-staging.vercel.app: win, lose and restart.
3. Run what is too slow for every pull request: `task simulate RUNS=10000 SEED=<a new one>`, and `task test` five times
   in a row, to find a test that fails sometimes.

## The pull request

- Title: `chore: release develop to main`. The description says what a player gets, and lists the issues with
  `Closes #<number>`, one by one.
- If `develop` receives something while it is open, update the description: it goes along.
- The release reviewer posts one comment: risk by area, problems, what to try and how to undo.

## After the merge

1. Merge with **Create a merge commit**, never squash.
2. In **Actions**, "Godot build and web deploy" on `main` must have `deploy` green. A merge alone publishes nothing.
3. Open https://fredleal.github.io/arpg-live/ and play one fight.

To undo a release, revert its merge commit with a pull request into `main`. Before the next release, revert that
revert: otherwise git treats the changes as already merged and leaves them out.
