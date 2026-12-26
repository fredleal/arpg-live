# The film

A film of about 40 seconds of the game, wide for the README and upright for a phone, in `docs/media/`. Nobody plays
or cuts it by hand:

```bash
task film    # once before: task setup:browser. Needs ffmpeg
```

1. A careful robot (`docs/simulate.md`) plays the runs of the seeds 1 to `seeds`, down all floors.
2. One run is taken by the rule below.
3. The film scene (`game/tests/scenes/film.tscn`), which is the published game playing a recording, draws the cuts
   in the web build, and `ffmpeg` makes an animated WebP of each shape. It fails when a floor does not end as the
   robot's run did, or when a film has 10 MB or more. It has no sound.

## The rule

Only a run that is won, that has every cut and whose film lasts at least `shortest` seconds can be taken. Of those:

1. the one with the largest group of enemies around the hero (within `group_reach` meters and in view);
2. then the one in which the hero had the least health left at the end;
3. then the lowest seed.

## The cuts

The numbers above and the cuts are data: `game/features/film/film.tres`. Each cut names a moment and the seconds shown
before and after it. The cuts play in the order of the run, and a cut never shows again what the one before showed, so
a film can be a little shorter than the sum.

| Moment | When |
| --- | --- |
| `group` | the first tick with the most enemies around the hero |
| `item` | the first item the hero finds |
| `boss` | the boss dies |
| `exit` | the last tick of the run |

A change of the game changes the run that is taken, so make the films again when they should show it.
