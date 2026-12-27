# What changed on the screen

```bash
task setup:browser                        # once
task screens                              # the working tree against origin/develop, about 3 minutes
task screens BASE=HEAD^1                  # against any git ref
task screens:compare BEFORE=a AFTER=b     # two folders of screenshots, upright ones in upright/
```

It lists the scenes that changed, are new or are gone, with the share of pixels that changed, and writes
`build/screens/changes/`: `result.json` and one picture per changed scene, with before, after and the difference
(changed pixels in magenta) for each screen shape that changed.

Both versions are built on the same machine, in a copy of the game with the probe of `task measure`
([metrics.md](metrics.md)): one tick per frame, and each scene paused 30 ticks after it opens. So a moving scene
stands at the same place in both, and any different pixel counts. The times that the developer panel shows are
replaced by a fixed text.

On a pull request into `develop` or `main`, two `screens` jobs take the pictures of the base and the head, one for each screen shape
(`task screens BASE=HEAD^1 SHAPE=wide`). The `preview-details` job compares them, and the preview comment shows the
changed scenes first and only names the unchanged ones. The loading page and the screens in Portuguese are not
compared, so it always shows them. The jobs never make a check red: if one fails, the comment shows all screenshots and
says that they were not compared. Pull requests into `night` skip the comparison, because it takes too long for each
of them; the golden pictures ([golden.md](golden.md)) still guard the chosen scenes there.
