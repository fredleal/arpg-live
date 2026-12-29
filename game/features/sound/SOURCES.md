# Sources of the music

## `town_theme.ogg` and `church_*.ogg`

The piece is ours: its notes are in `town_theme.json`. The town and the church play the same piece in two mixes, so that
one can turn into the other: the town has the guitar in front, and the church adds a distorted guitar, more strings and
more drums. The other files are more mixes of the same notes, so they need no other sources or licenses:

| File | When it is heard |
| --- | --- |
| `church_theme.ogg`, `church_floor_2.ogg`, `church_floor_3.ogg` | The first, second and third floor, each darker |
| `church_drums.ogg` | Over a floor, while five or more enemies hunt the hero |
| `church_boss.ogg` | With the boss, after about three seconds of silence: eight bars of the piece |
| `church_win.ogg`, `church_death.ogg` | The end of a run: two bars that die away |

The sound is made from single notes of real instruments.

| Samples | Source | License |
| --- | --- | --- |
| Spanish classical guitar, version 2019-06-18, recorded by roberto@zenvoid.org for the FreePats project | <https://github.com/freepats/spanish-classical-guitar> at commit `6f4eb1b092acc88f5448cea1a0001bd07b971af8` | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/), public domain: may be used in a game that is sold |
| Contrabass, cellos, timpani, bass drum and gong of VSCO 2 Community Edition, by Versilian Studios | <https://github.com/sgossner/VSCO-2-CE> at commit `52ceb8232052f43e60090dbdccc6eff7d0252ac2` | CC0 1.0, as above |

The samples are not in this repository. No login and no payment is needed for them.

## How it gets its sound

- **Heavy, not hopeful:** low notes over a bass that stays on A, half steps and the tritone, and few major chords. A is
  also the note of the music of a fight.
- **An old game:** 22,050 samples a second and fewer steps of loudness (`bits`), a guitar with doubled strings that are a
  little out of tune, an echo in time with the beat and a stone hall.
- **Not tiring:** the melody plays in about half of the 85 seconds, and the end leads into the start.

## Making the files again

After a change of the notes (a test fails until then), with `ffmpeg` installed:

```bash
tools/music/samples.sh /tmp/samples
python3 tools/music/render.py game/features/sound/town_theme.json /tmp/samples
```
