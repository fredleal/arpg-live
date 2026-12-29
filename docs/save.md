# The player's save

`PlayerSave` (`game/core/player_save.gd`) keeps what the player did and chose, in `user://player.json`.
In a browser, `user://` is kept in IndexedDB, so it survives a reload. The published game writes the progress when a
dungeon is won or lost: either way `last_seed` moves on to the next dungeon, and "The same church again", after a
loss, moves it back. A loss, "Leave to the town", and leaving an unfinished run by Play, "New dungeon" or "Choose a seed"
keep what the hero wears, for the town (`town_game.gd`). A run that is only closed or reloaded does not write it.
`?seed=<number>` neither reads nor writes that progress, and the test scenes do not either (`DungeonProgress`).
The option of the shake is read and written everywhere. Best times are kept by the published game, also with
`?seed=`.

The choice of class, after Play, also writes it: "New dungeon" moves `last_seed` on, and "Choose a seed" does what `?seed=` does.
The options screen keeps `volume` (0 to 100), `language` (`en`, `pt` or empty for the one of the browser),
`full_screen`, `large_text` and `bright` (true or false) and `screen` (`computer`, `touch` or empty to follow the
last input) in `options` (`GameOptions`).
The published game also sets `played_a_run` there once a run is won or lost: until then the third and fourth skills
are locked on the floors above theirs (`SkillLocks`).

```json
{ "version": 8, "options": {}, "last_seed": 0, "dungeons_won": 0, "worn": [], "best_times": {}, "run_times": {},
  "gold": 0, "forge": 0, "potion": false, "deaths": 0, "fate": {} }
```

| Key | Value |
| --- | --- |
| `version` | Required, 1 or more |
| `options` | One entry per option: true or false, a number or a text |
| `last_seed` | Seed of the dungeon to play next, a whole number. While it is 0 and nothing was won, the class begins in the dungeon of its `first_seed` (`features/classes/`) |
| `dungeons_won` | How many dungeons were won, 0 or more |
| `worn` | The items of the hero, as in `drops` (`docs/scenarios.md`) without `weight`, at most one of each kind |
| `run_times` | For each seed, as text, the ticks of its shortest won run of all floors, 1 or more |
| `gold` | What the class can pay with in the town, 0 or more |
| `forge` | The level of the weapon place, 0 or more |
| `potion` | Whether a potion was bought for the next run |
| `deaths` | How often the dice of death were rolled for the class, 0 or more (`SaveDeath`) |
| `fate` | The result the player has not seen yet: `result`, `amount`, `item` and `free`, or `{}` |
| `best_times` | Times from before version 5, in the same form: kept as they are, never compared or shown |

Version 1 had no `worn` and version 2 no `best_times`; their steps add them empty. Version 3 had no `bonuses` on items; its step changes nothing.
The `best_times` of version 4 can be of one floor or of a whole run, so its step adds `run_times` empty. Version 5 had no
`attack` on weapons; its step changes nothing. Version 6 had no `gold`, `forge` or `potion`. Version 7
had no `deaths` or `fate`; its step adds them. A worn item can have `"cracked": true`.

The dice are rolled in the write that ends the run, so a reload neither rolls again nor loses more.

The gold found in a run is added when the run is over (won, lost or left), in the same write that uses up the
bought potion. The potion leaves the save on the first tick of the run it was bought for. A kept run has the gold in its `state`, so it is not paid twice: a run left for another class
stays kept and pays when it is over, or when another run replaces it. Before a run of a chosen seed the town sells nothing. A purchase in the town is one write.

```gdscript
var save := PlayerSave.load_file()
save.dungeons_won += 1
save.save_file()
```

Options in use: `camera_shake` (true or false; without it, the reduced motion setting of the browser decides);
`hints_done` (which hints of the first run are over, one bit each, `HintMemory`; 0 shows all again);
`wide_tip_done` (true once the player was told that the game can be played wide, `TurnGuard`); `class` (the
class chosen last, which the choice of class marks: the name of a file in `game/features/classes/`);
`story_last` (`death` or `win`, the last run that ended, which the villagers talk about) and `demon_spoke`
(true once the demon has said why the hero comes back, `StoryMemory`).

A file that cannot be read, is larger than 1 MB or has a newer version is renamed to
`player.json.<number>.old`, and the game starts with empty data. A save is written to `player.json.new`
first and then renamed, so that a full storage leaves the old one whole.

The player is told about a refused save, and once per visit about a save that cannot be kept (`SaveNews`,
`SaveNotice`). In a browser the write itself succeeds when the storage is blocked or full, so
`BrowserStorage` asks the engine and listens for its message about a failed copy to IndexedDB.

## Classes

Each class has its own file for the progress and for the kept run (`ClassSave`). The warrior has `player.json`
and `kept_run.json`, the files from before the classes, so an old save is the warrior's without being moved.
Another class adds its name, as in `player_mage.json` and `kept_run_mage.json`. Items, the next seed, wins,
times and `played_a_run` are of the class. The other options are always read from `player.json`. Each file is
checked and set aside on its own.

The options screen, opened from the title, erases one class: its progress and its kept run, after asking twice.
The options stay.

## The kept run

When the page is hidden or closed, the published game keeps the run that is going on (`RunKeeper`), and
the title offers to go on with it. It is one JSON object (`KeptRun`), in `localStorage` in a browser and in
`user://kept_run.json` elsewhere (`KeptStore`). A browser may never write `user://` of a tab being closed.

| Key | Value |
| --- | --- |
| `format` | 1 |
| `version` | The commit of the build. Another one is refused |
| `seed` | Seed of the run |
| `chosen` | Whether the player chose the seed, so that a win leaves the progress alone |
| `worn` | What the hero wore when the run began |
| `floor` | The floor that was left, from 1 |
| `tally` | What `RunTally` counted. A run of more than one hour is refused |
| `places` | x and y of each tile of the floor the hero was on, for the minimap |
| `hash` | The state hash (`docs/recordings.md`) |
| `state` | The snapshot of the floor (`Snapshot`, ADR 0052), in Base64 |

Going on builds the state again, without running any tick. A run that is broken, too long, from another
version or gives another hash is refused with a message and deleted. Dying, winning the last floor, and choosing a
class on its card, also for a new dungeon or a typed seed, delete the kept run of that class. The runs of the
other classes stay, also the one that was left behind for the title.

A `?seed=` link opened while a run is kept asks first (`LinkQuestion`): go on with that run, or play the
seed of the link, which deletes it.

## Changing the format

1. Add a function to the list in `PlayerSave.steps()`, with its own test. It gets the data of the version
   before and returns the new one. Nothing checked that data yet, so read it with `get`.
2. The newest version follows from the number of steps.

A new part is a new key in `PARTS` with its own reading and writing. It also needs a step (one that
changes nothing), so that an older build sees a newer version instead of a broken file.

To try it: the test scene `player_save` (`?scene=player_save`) has a file of its own.
