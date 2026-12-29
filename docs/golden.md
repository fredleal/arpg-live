# Golden pictures

```bash
task setup:browser     # once
task golden            # fails if a chosen scene looks different, about 3 minutes
task golden:accept     # the change is on purpose: then commit tools/web/golden
```

`tools/web/golden/` has the approved pictures of eight test scenes (`scripts/golden.sh`), wide and upright, at half
size: about 800 KB together. Git keeps every old version, so accept only real changes and add a scene only if it shows
something that the eight do not.

On a pull request, the `golden` job takes new pictures and compares them. More than 5 different pixels of a half-size
picture fail it, and so the required check `godot-build`: the same game can differ by one or two pixels between machines. The log names each scene, and the artifact `golden` has one picture per changed scene
with before, after and the difference (changed pixels in magenta). A red `golden` job also means no preview: it
comes, with its pictures of the changes ([screens.md](screens.md)), once the new look is accepted.

Only Fred accepts a picture. CI does not merge a pull request into `night` that changes `tools/web/golden/` or what
decides the comparison (`own_rules` in `scripts/night.sh`): it says that the pull request waits for him.

The pictures are taken as in `task screens`: one tick per frame, paused 30 ticks after the scene opens, and drawn
without a graphics card, so the same commit gives the same pixels but for a stray one.

If `task golden` fails on a branch that did not change the game, the approved pictures are out of date: two pull
requests changed the same scene. Accept in a pull request of its own.
