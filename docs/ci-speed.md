# How long CI takes

Report of issue #194, measured on 2026-12-25. Times are minutes:seconds. "Ends at" counts from the push.

## What a person waits for

| A pull request into `night` | Before ([build][b], [tests][q], [review][r]) | After ([build][nb], [tests][nq], [review][nr]) |
| --- | --- | --- |
| `godot-quality` ends at | 3:55 | 2:25 |
| `godot-build` ends at | 8:56 | 4:32 |
| `review` ends at | 10:26 | 3:54 |
| Preview comment with the link to play | 15:13 | 5:13 |
| Pictures and numbers in that comment | 15:13 | 7:05 |

Before, the longest chain was: build the game, open all scenes one by one, and only then review. The preview comment
waited for the numbers, which nobody needs before playing. Now the longest chain is build, open the scenes, preview.

The same job can take a third longer on another machine of GitHub, so one run says little about a few seconds. The
"after" run did not change the game. When the game changes, `screens` photographs two versions and takes 5 to 7 minutes,
so the pictures come after about 8 to 10 minutes. The link does not wait for them.

## Each job

| Job | Before | After | What changed |
| --- | --- | --- | --- |
| `godot-quality` | 2:16 to 3:52 | 2:25 | Two machines, and on each several checks at the same time |
| `godot-build` | 6:21 to 8:53 | 4:32 to 4:45 | One job builds, three open the build at the same time |
| `review` | 10:23 to 13:53 | 3:46 to 4:17 | It waits for the tests, not for the build |
| `screens` | 8:05 to 8:24 | 2:11 to 7:25 | One job for each screen shape; it draws only the frames it needs |
| `metrics` | 10:30 to 17:00 | 6:24 to 10:31 | Its benchmark no longer runs twice |
| `preview` | 0:20 to 0:47 | 0:39 to 1:01 | It only publishes the link; `preview-details` adds the rest later |

## What was changed and why

1. **The browser test runs on four machines** (`web scenes-1`, `web scenes-2`, `web app`, `web replays`). Without a
   graphics card, one browser already uses all cores, so more browsers on one machine hardly help: with 1, 2, 3 and 4 of
   them the scenes took 205, 180, 165 and 145 seconds ([experiment][e]). A new scene adds about 7 seconds of work, shared
   by two machines. When they get slow, change `1/2, 2/2` to thirds in `godot-build-web.yml`.
   Since Dec 28, 2026 the recordings are shared out in the same way: all 50 took 13 minutes on one machine and more than
   22 on a slower one, which stopped a deploy at the limit of 25 minutes.
2. **The review starts after `godot-quality`.** It reads code and never used the build. If the build is already red, there is
   still no review.
3. **The link to play comes first.** `preview-details` adds the pictures and the numbers to the same comment later.
4. **The probe draws only the last frames.** Each scene ran 30 ticks and drew all of them, but only the last picture is used.
   Pictures and numbers stay the same, apart from one pixel of one scene.
5. **`metrics` measured the time per tick twice**: each version alone, and then both in turns. Only the second result was
   shown.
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
| Machine time | about 50 min | 32 to 38 min |

One or two pushes at once get the times above. With 12 at once, some jobs wait: all of them together keep the 20
machines busy for 19 to 23 minutes, instead of 30. So the last one is ready earlier than before, but not within six
minutes. With five pushes in five minutes, jobs waited up to 1:36 for a machine and `godot-build` still ended 5:20 and
5:33 after its push ([one][l1], [the other][l2]).

## What was not worth it

- **Several browsers on one machine:** see above.
- **Keeping the browser of Playwright in the cache:** its download takes 3 of the 8 to 13 seconds; the rest is `npm ci`.
- **Fewer export templates:** restoring all of them takes 10 to 24 seconds. The jobs that only open the build no longer need
  Godot at all, which saves more.
- **Building once for `metrics` and `screens` too:** an export takes 3 to 5 seconds, and they need other builds, with the
  probe.
- **`task dungeon` next to the tests and simulations:** it has a limit of 60 seconds and went over it. #199 was merged with
  this mistake, and `godot-quality` was red in several pull requests until #202. It now runs only next to light checks, and
  its limits are counted in yardsticks, a fixed piece of work timed in the same run (`game/core/yardstick.gd`, #218).

## Later changes

- **`metrics` counts the drawing on a small screen (2026-12-27).** With 82 scenes, opening each one for the base and the
  head took 15 of its 19 minutes. The counts do not depend on the number of pixels, so the scenes now open at 640x360
  instead of 1280x720, two at a time. On 4 cores a scene takes about 3 seconds instead of 5.6. 320x180 is hardly faster and
  draws less in the menus. Four at a time is hardly faster either, and each game starts more slowly.

## What to do next

1. **Take the draw calls from the pictures.** `metrics` and `screens` open the same scenes of the same two versions. One
   job could do both and save about 4 minutes of machine time for each push.
2. **Skip the browser test when only documents changed.** The required checks must still report, so this needs care.
3. **Fewer jobs per push if many agents work at once**, for example `metrics` only before a merge into `develop`.

[b]: https://github.com/fredleal/arpg-live/actions/runs/51766234637
[q]: https://github.com/fredleal/arpg-live/actions/runs/51766234619
[r]: https://github.com/fredleal/arpg-live/actions/runs/51766234640
[nb]: https://github.com/fredleal/arpg-live/actions/runs/51778281594
[nq]: https://github.com/fredleal/arpg-live/actions/runs/51778281621
[nr]: https://github.com/fredleal/arpg-live/actions/runs/51778281606
[e]: https://github.com/fredleal/arpg-live/actions/runs/51767481728
[l1]: https://github.com/fredleal/arpg-live/actions/runs/51778829521
[l2]: https://github.com/fredleal/arpg-live/actions/runs/51778880498
[rb]: https://github.com/fredleal/arpg-live/actions/runs/51776557000
[rq]: https://github.com/fredleal/arpg-live/actions/runs/51776556973
