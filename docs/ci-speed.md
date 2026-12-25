# How long CI takes

Report of issue #194, measured on 2026-12-25. Times are minutes:seconds. "Ends at" counts from the push.

## What a person waits for

| A pull request into `night` | Before ([build][b], [tests][q], [review][r]) | After ([build][nb], [tests][nq], [review][nr]) |
| --- | --- | --- |
| `godot-quality` ends at | 3:55 | 3:05 |
| `godot-build` ends at | 8:56 | 4:45 |
| `review` ends at | 10:26 | 4:20 |
| Preview comment with the link and the pictures | 15:13 | 5:52 |
| Numbers in the comment | 15:13 | 10:44 |

Before, the longest chain was: build the game, open all scenes one by one, and only then review. The preview comment
waited for the numbers, which nobody needs before playing. Now the longest chain is build, open the scenes, preview.

The same job can take a third longer on another machine of GitHub, so one run says little about a few seconds.

## Each job

| Job | Before | After | What changed |
| --- | --- | --- | --- |
| `godot-quality` | 2:16 to 3:52 | 3:03 | Two machines, and on each several checks at the same time |
| `godot-build` | 6:21 to 8:53 | 4:45 | One job builds, three open the build at the same time |
| `review` | 10:23 to 13:53 | 4:17 | It waits for the tests, not for the build |
| `screens` | 8:05 to 8:24 | 2:27 to 3:25 | One job for each screen shape; it draws only the frames it needs |
| `metrics` | 10:30 to 17:00 | 6:38 to 10:31 | Its benchmark no longer runs twice |
| `preview` | 0:20 to 0:47 | 1:01 | It compares the pictures and does not wait for `metrics` |

## What was changed and why

1. **The browser test runs on three machines** (`web scenes-1`, `web scenes-2`, `web app`). Without a graphics card, one
   browser already uses all cores, so more browsers on one machine hardly help: with 1, 2, 3 and 4 of them the scenes
   took 205, 180, 165 and 145 seconds ([experiment][e]). A new scene adds about 7 seconds of work, shared by two
   machines. When they get slow, change `1/2, 2/2` to thirds in `godot-build-web.yml`.
2. **The review starts after `godot-quality`.** It reads code and never used the build. If the build is already red, there is
   still no review.
3. **The preview comes before the numbers.** `preview-numbers` adds them to the same comment later.
4. **The probe draws only the last frames.** Each scene ran 30 ticks and drew all of them, but only the last picture is used.
   Pictures and numbers stay the same, apart from one pixel of one scene.
5. **`metrics` measured the time per tick twice**: each version alone, and then both in turns. Only the second result was shown.
6. **A new push stops the run of the last one** in the same pull request. Before, both ran to the end.

## What still blocks a merge

`godot-build` and `godot-quality` are now small jobs that run at the end, always, and fail unless every part passed. A
part that is skipped or cancelled counts as failed, because GitHub would count a skipped check as passed. `night-merge`
waits until `godot-build`, `godot-quality` and `review` have all ended, and refuses anything but three passes
(`tools/scripts/night.test.mjs`).

What was broken on purpose, in #203, which was closed: [a scene that prints an error][rb] made `web scenes-1` and
`godot-build` red, and [a failing test][rq] made `godot-quality` red and stopped the review.

The review can now approve a pull request whose build turns red a moment later. Look at all three checks before merging.

## Many pull requests at once

GitHub runs at most 20 jobs of this account at the same time.

| One push | Before | After |
| --- | --- | --- |
| Jobs in total | 9 | 17 |
| Jobs at the same time, at most | 5 | 9 |
| Machine time | about 50 min | about 36 min |

One or two pushes at once get the times above. With 12 at once, some jobs wait: all of them together keep
the 20 machines busy for about 22 minutes, instead of 30. So the last one is ready earlier than before, but not within
six minutes. In a test with two pushes in the same minute and others running, some jobs already waited 90 seconds.

## What was not worth it

- **Several browsers on one machine:** see above.
- **Keeping the browser of Playwright in the cache:** its download takes 3 of the 8 to 13 seconds; the rest is `npm ci`.
- **Fewer export templates:** restoring all of them takes 10 to 24 seconds. The jobs that only open the build no longer need
  Godot at all, which saves more.
- **Building once for `metrics` and `screens` too:** an export takes 3 to 5 seconds, and they need other builds, with the probe.
- **`task dungeon` next to the tests and simulations:** it has a limit of 60 seconds and went over it, which made
  `godot-quality` red. It now runs only next to light checks.

## What to do next

1. **Take the draw calls from the pictures.** `metrics` and `screens` open the same scenes of the same two versions. One job could do
   both and save about 4 minutes of machine time for each push.
2. **Skip the browser test when only documents changed.** The required checks must still report, so this needs care.
3. **A higher or relative limit for `task dungeon`.** A slow machine already took 47 of its 60 seconds.
4. **Fewer jobs per push if many agents work at once**, for example `metrics` only before a merge into `develop`.

[b]: https://github.com/fredleal/arpg-live/actions/runs/51766234637
[q]: https://github.com/fredleal/arpg-live/actions/runs/51766234619
[r]: https://github.com/fredleal/arpg-live/actions/runs/51766234640
[nb]: https://github.com/fredleal/arpg-live/actions/runs/51776547002
[nq]: https://github.com/fredleal/arpg-live/actions/runs/51776546923
[nr]: https://github.com/fredleal/arpg-live/actions/runs/51776546910
[e]: https://github.com/fredleal/arpg-live/actions/runs/51767481728
[rb]: https://github.com/fredleal/arpg-live/actions/runs/51776557000
[rq]: https://github.com/fredleal/arpg-live/actions/runs/51776556973
