# Browsers

| Check | Browsers | Scenes | Blocks a merge |
| --- | --- | --- | --- |
| `task test:web` | Chromium | every test scene | yes, in `godot-build` |
| `task test:browsers` | Firefox and WebKit | the game, `start` and `melee` | no, job `browsers` |

Both open the web build wide and upright, and fail if a scene does not show or the page prints an error. The
versions are those that the Playwright of `tools/web/package.json` pins.

```bash
task setup:browsers   # once; asks for sudo
task export:web
task test:browsers    # screenshots in build/browsers
```

**WebKit on Linux is close to Safari, but not the same.** It is the same engine, with other code for graphics, sound
and input, and without the limits of iOS on memory. A pass here does not prove that the game opens on an iPhone:
only a real device does. A failure here is still worth a look.

Without a graphics card, Firefox needs a screen to draw WebGL: the task gives it a virtual one (`xvfb-run`, which
`task setup:browsers` installs). It also hides the reason of the harmless service worker error (ADR 0011).
