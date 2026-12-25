# Releases

A release is a pull request from `develop` into `main` (ADR 0013). Only Fred merges it. ADR 0021 says why it has its
own review.

## Before opening it

1. No open pull request fixes something that is broken on `develop`, and the checks of `develop` are green.
2. Play https://arpg-live-staging.vercel.app: win, lose and restart.
3. Run what is too slow for every pull request: `task simulate RUNS=10000 SEED=<a new one>`, and `task test` five times
   in a row, to find a test that fails sometimes.

## The pull request

- Raise `config/version` in `game/project.godot` (`major.minor.patch`), in a pull request into `develop` if need be.
  `godot-quality` fails while the version already has a tag. A hotfix needs a new version too.
- Title: `chore: release develop to main`. The description says what a player gets, and lists the issues with
  `Closes #<number>`, one by one.
- If `develop` receives something while it is open, update the description: it goes along.
- The release reviewer posts one comment: risk by area, problems, what to try and how to undo.

## After the merge

1. Merge with **Create a merge commit**, never squash.
2. In **Actions**, "Godot build and web deploy" on `main` must have `deploy` green. A merge alone publishes nothing.
3. Open https://fredleal.github.io/arpg-live/ and play one fight.
4. CI then creates the tag `v<version>` and the release page: the pull requests since the last version, the numbers
   next to those of that version, and who changed them the most. Running it again changes nothing. To see the page
   before, run `task setup:browser` once and then `task release:notes`.

## To undo a release

1. From `main`, make a `hotfix/` branch, run `git revert -m 1 <merge commit of the release>` and open a pull request into
   `main`. The old version is published again.
2. From `develop`, make a branch, run `git merge origin/main` and then `git revert <commit of step 1>`, and open one pull
   request into `develop`. Both in the same pull request: the merge alone would remove the work of the release from
   `develop`, and without them the next release would leave that work out. It shows no changed files, which is right.
   Merge it with **Create a merge commit**, never squash or rebase: `develop` needs the history of `main`.
3. Fix the problem on `develop` and make a new release.
