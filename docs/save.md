# The player's save

`PlayerSave` (`game/core/player_save.gd`) keeps what the player did and chose, in `user://player.json`.
In a browser, `user://` is kept in IndexedDB, so it survives a reload.

```json
{ "version": 1, "options": {}, "last_seed": 0, "dungeons_won": 0 }
```

| Key | Value |
| --- | --- |
| `version` | Required, 1 or more |
| `options` | One entry per option: true or false, a number or a text |
| `last_seed` | Seed of the last dungeon, a whole number |
| `dungeons_won` | How many dungeons were won, 0 or more |

```gdscript
var save := PlayerSave.load_file()
save.dungeons_won += 1
save.save_file()
```

Options in use: `camera_shake` (true or false; without it, the reduced motion setting of the browser decides).

A file that cannot be read, or has a newer version, is renamed to `player.json.<number>.old`, and the
game starts with empty data.

## Changing the format

1. Add a function to the list in `PlayerSave.steps()`, with its own test. It gets the data of the version
   before and returns the new one. Nothing checked that data yet, so read it with `get`.
2. The newest version follows from the number of steps.

A new part is a new key in `PARTS` with its own reading and writing. It also needs a step (one that
changes nothing), so that an older build sees a newer version instead of a broken file.

To try it: the test scene `player_save` (`?scene=player_save`) has a file of its own.
