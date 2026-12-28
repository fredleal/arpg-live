# Sources of the music

## `town_theme.ogg`

The piece is ours: its notes are in `town_theme.json`. The sound is made from single notes of a real classical guitar.

| Samples | Source | License |
| --- | --- | --- |
| Spanish classical guitar, version 2019-06-18, recorded by roberto@zenvoid.org for the FreePats project | <https://github.com/freepats/spanish-classical-guitar> at commit `6f4eb1b092acc88f5448cea1a0001bd07b971af8` | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/), public domain: may be used in a game that is sold |

The samples are not in this repository. No login and no payment is needed for them.

## Making the file again

After a change of the notes (a test fails until then), with `ffmpeg` installed:

```bash
git clone https://github.com/freepats/spanish-classical-guitar /tmp/guitar
git -C /tmp/guitar checkout 6f4eb1b092acc88f5448cea1a0001bd07b971af8
python3 tools/music/render.py game/features/sound/town_theme.json /tmp/guitar/samples
```
