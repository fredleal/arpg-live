# Architecture Decision Records

| ADR | Title | Status |
| --- | --- | --- |
| [0001](0001-engine-godot.md) | Engine: Godot 4.8 | Accepted |
| [0002](0002-agent-runtime-claude-code.md) | Agent runtime: Claude Code (native) | Accepted |
| [0003](0003-work-queue-github-issues.md) | Work queue: GitHub Issues + Projects | Accepted |
| [0004](0004-docs-in-repo.md) | Documentation lives in the repository | Accepted |
| [0005](0005-local-environment-wsl2.md) | Local environment: WSL2 | Accepted |
| [0006](0006-subscriptions.md) | Subscriptions and token budget | Accepted |
| [0007](0007-human-review.md) | Human review, WIP limit and TDD | Accepted |
| [0008](0008-remote-channel-discord.md) | Remote channel: Discord | Accepted |
| [0009](0009-english-only.md) | English for everything public | Accepted |
| [0010](0010-test-framework-gdunit4.md) | Test framework: gdUnit4 | Accepted |
| [0011](0011-web-deployment-pages-cross-origin-isolation.md) | Web deployment: GitHub Pages with cross-origin isolation | Accepted |
| [0012](0012-pr-previews-on-vercel.md) | Pull request previews on Vercel | Accepted |
| [0013](0013-develop-and-staging.md) | `develop` branch and staging environment | Accepted |
| [0014](0014-fixed-tick-and-seeded-rng.md) | Fixed simulation tick and seeded random numbers | Accepted, partly replaced by 0015 |
| [0015](0015-simulation-without-a-scene.md) | The simulation runs without a scene | Accepted |
| [0016](0016-screen-shapes.md) | One game for any screen shape | Accepted |
| [0017](0017-enemy-decisions-in-the-tick.md) | Enemies decide inside the tick | Accepted |
| [0018](0018-developer-panel-time-and-builds.md) | Developer panel: time control and builds | Accepted |
| [0019](0019-developer-commands.md) | Developer commands, off unless allowed | Accepted |
| [0020](0020-ignored-commands.md) | The simulation reports ignored commands | Accepted |
| [0021](0021-release-review-and-metrics.md) | Review and measure each release as a whole | Accepted |
| [0022](0022-floor-with-walls.md) | A floor of 1 m tiles with walls | Accepted |
| [0023](0023-ways-around-walls.md) | Ways around walls turn at their corners | Accepted |
| [0024](0024-prepared-attacks.md) | Attacks with a preparation time | Accepted |
| [0025](0025-walls-block-sight.md) | Walls block sight, and a hunter remembers where it saw its prey | Accepted |
| [0026](0026-night-branch.md) | The branch `night` collects the work of the agents | Accepted |
| [0027](0027-items-and-drops.md) | Items on the floor and what the dead drop | Accepted |
| [0028](0028-arrows-and-kinds-of-hunter.md) | Arrows that travel, and one class per kind of hunter | Accepted |
| [0029](0029-bodies-block.md) | Bodies block, and nobody is pushed | Accepted |
| [0030](0030-sight-only-when-it-decides.md) | A hunter checks its line of sight only when the answer matters | Accepted |
| [0031](0031-boss-and-rooms.md) | A boss, a second attack and a room it keeps to | Accepted |
| [0032](0032-a-win-is-final.md) | A win is final in the simulation | Accepted |
| [0033](0033-chests.md) | Chests are not bodies, and their guards are a list of actors | Accepted |
| [0034](0034-healer.md) | A healer: a second attack that heals a friend | Accepted |
| [0035](0035-find-event.md) | An event for a found item | Accepted |
| [0036](0036-item-rarities.md) | Rarities and bonuses of items | Accepted |
| [0037](0037-dash.md) | A dash is a command, and it misses instead of being blocked | Accepted |
| [0038](0038-potions.md) | Potions are items that are carried, and drinking is a command | Accepted |
| [0039](0039-charger.md) | A charger: a prepared attack that is a run | Accepted |
| [0040](0040-guarded-exit.md) | The exit can have a guard | Accepted |
| [0041](0041-blow.md) | A blow all around is a command with its own preparation and cooldown | Accepted |
| [0042](0042-gray-shader-in-test-scenes.md) | A test scene shows the game in gray with a screen shader | Accepted |
| [0043](0043-sides.md) | An actor can have a side, and one place says who is a friend | Accepted |
| [0044](0044-actors-that-seek.md) | An actor can choose its own prey, the nearest enemy it notices | Accepted |
| [0045](0045-living-actors-and-arrivals.md) | The tick goes only through the living, and an arrival waits a tick | Accepted |
| [0046](0046-abilities-as-a-list.md) | The abilities of an actor are a list, and a new way of hunting is one class and one data file | Accepted |
| [0047](0047-element-reactions.md) | Elements leave marks, and a finisher sets off their reaction | Accepted |
| [0048](0048-power-ups.md) | Power-ups are offered by the rules, and the run stands still for the choice | Accepted |
| [0049](0049-rooms-with-waves.md) | A room is shut by turning the tiles around it into wall | Accepted |
| [0050](0050-companion.md) | The companion is not an actor | Accepted |
| [0051](0051-power-ups-after-waves.md) | A deck can offer power-ups when a wave is over | Accepted |
| [0052](0052-run-snapshot.md) | A left run goes on from a snapshot of the whole state | Accepted |
| [0053](0053-weapons-and-arcs.md) | A weapon is data that sets the attacks of the hero | Accepted |
| [0054](0054-rewards-of-cleared-rooms.md) | A cleared room rewards the hero | Accepted |
| [0055](0055-ranged-weapon-and-spell.md) | A burst radius makes a bolt and a spell | Accepted |
| [0056](0056-second-ability.md) | A weapon has a second, quick ability, and a hold leaves a break | Accepted |
| [0057](0057-attacks-walked-out-of.md) | Every attack of an enemy of the prototype can be walked out of | Accepted |
| [0059](0059-abilities-on-command.md) | Abilities on command are part of the list | Accepted |
| [0058](0058-attack-on-the-move.md) | The hero attacks while it walks | Accepted |
| [0060](0060-charged-attack.md) | Holding the basic attack makes a charged one | Accepted |
| [0061](0061-skill-bar.md) | Four skills on a bar | Accepted |
| [0062](0062-class-weapons.md) | A worn weapon can carry its own basic attack | Accepted |
| [0068](0068-rooms-that-mix.md) | Rooms mix a crowd with threats, and rests follow them | Accepted |
| [0066](0066-archer-skills.md) | The archer's arrows and skills | Accepted |
| [0063](0063-controls-on-three-devices.md) | Controls on three devices | Accepted |
| [0064](0064-chain-and-spin.md) | The chain and the spin of the warrior | Accepted |
| [0065](0065-zones-slows-and-the-mage.md) | Skills can leave zones on the floor | Accepted |
| [0067](0067-parry-and-earthquake.md) | A parry and the stun of a skill | Accepted |
| [0069](0069-weapons-that-change-a-skill.md) | A weapon can change a skill | Accepted |
| [0070](0070-run-events.md) | Events that the seed draws for a run | Accepted |
| [0071](0071-marks-that-a-spin-bursts.md) | Marks that cuts leave and a spin bursts | Accepted |
| [0074](0074-gold.md) | Gold is drawn beside the run's random source and saved when the run is over | Accepted |
| [0073](0073-the-last-input-chooses-the-layout.md) | The last input chooses the layout of the screen | Accepted |
| [0072](0072-a-beat-for-what-is-automatic.md) | A beat for what is automatic | Accepted |
| [0075](0075-the-boss-changes-at-half.md) | The boss changes at half of its health | Accepted |
| [0076](0076-a-boss-keeps-its-wounds.md) | A boss keeps its wounds for five seconds | Accepted |
| [0077](0077-the-laboratory.md) | A laboratory for versions that may be thrown away | Accepted |

New ADRs copy the structure of an existing one: Status, Date, Context, Decision, Alternatives considered, Rationale.
