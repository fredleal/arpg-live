# Scenarios

A scenario is one rule of the game as an example that checks itself. Together they are the contract of the simulation
(ADR 0015): code that passes all of them is correct, in any language. Each file in `game/tests/scenarios/` is one JSON
object, and `task test` runs them all. A change to a rule starts with a scenario that fails.

```json
{
  "name": "An attacker walks into reach and hits",
  "seed": 1,
  "bounds": [-10, -10, 20, 20],
  "ticks": 25,
  "actors": [
    {"position": [0, 0], "speed": 6, "max_health": 10, "detection": 0,
     "attack": {"damage": 4, "reach": 1, "cooldown_ticks": 30}},
    {"position": [3, 0], "speed": 6, "max_health": 10, "detection": 0,
     "attack": {"damage": 4, "reach": 1, "cooldown_ticks": 30}}
  ],
  "commands": [{"tick": 1, "actor": 1, "attack": 2}],
  "expect": [
    {"tick": 20, "events": [{"kind": "hit", "actor": 1, "target": 2, "damage": 4}]},
    {"tick": 25, "actor": 1, "position": [2, 0], "order": "attack"},
    {"tick": 25, "actor": 2, "health": 6}
  ]
}
```

All keys are required unless marked optional. An unknown key, a missing part, a value of the wrong kind, a tick that
the run never reaches, an empty `expect`, or a folder without scenarios is a failure.

## From a copied situation to a failing scenario

1. Save the pasted text as `game/tests/scenarios/<what_is_wrong>.json`.
2. Change `name` to say what must happen, and add `expect` with what should be true: its `summary` shows what
   happened instead. The `situation` part may stay.
3. Run `task test`: the scenario fails. Now fix the rule.

To see the moment, paste the same text in "Open situation", in the scene that `situation.scene` names.

## Run: `seed`, `bounds`, `floor`, `exit`, `actors`, `chests`, `commands`, `developer`, `loot_seed`, `reactions`, `power_ups`, `waves`, `win`, `companion`, `rewards`, `close_attackers`, `class`, `run_events`, `marks`, `beat`, `gold`

A recording is this part plus `ticks` (`docs/recordings.md`).

- Limits, for scenarios and recordings: at most **1000** actors, with the added ones, and **216000** commands. A
  packed list of commands unpacks to at most 16 MB. Only the first 100 problems of a text are reported.
- `seed`: whole number for the random source.
- `loot_seed` (optional, `seed` without it): whole number that the loot is drawn from. The lower floors of a run have their own.
- `bounds`: `[x, y, width, height]` of the walkable area, in meters; width and height above 0. Positions are `[x, y]` on the ground plane.
- `floor` (optional): walls inside the bounds, as tiles of 1 meter (ADR 0022). Without it all of the bounds is floor.
  A list of texts, one per row of tiles from the lowest `y`, each with one tile per character from the lowest `x`:
  `.` is floor and `#` is wall. With a floor, the four numbers of `bounds` are whole, there are `height` rows of
  `width` tiles (at most 256 each) and at least one tile is floor. Two floor
  tiles never touch only at a corner (`["#.", ".#"]` is refused): one of the two tiles beside both is floor too. For example `["..#", "..."]` in
  `[0, 0, 3, 2]` has a wall from `(2, 0)` to `(3, 1)`.
  - The floor includes its edges: a point on the side of a wall is on the floor.
  - A step goes first along `x`, then along `y`, each as far as the floor goes. So an actor slides along a wall,
    or stops at it.
  - An actor with a wall between it and where it goes (a `move` or a target) walks the shortest way there,
    turning at the corners of walls (ADR 0023). With a clear straight line it walks as without walls.
    With a wall between them, nothing is noticed or hit (below).
  - At most **8** ways around walls are searched in one tick, for all actors together, in the order they act. An actor
    whose turn does not come follows the way it has while its next corner is in sight, or else waits where it is.
    A new `move` to the same tile keeps the way and needs no search.
  - A `move` to a point that cannot be walked to becomes a move to the closest point that can.
  - A point in a wall (a starting position, a `move`, a `teleport`, an added actor) becomes the nearest point of
    the floor. Of several, the one in the lowest row, then the lowest column.
- Sight: two points see each other when the straight line between them stays on the floor. It may run along a wall
  or touch its corner; a part inside a wall shorter than 1 mm does not count. It is the same from both ends.
  - A hunter notices its prey only when they see each other and the prey is within `detection`.
  - An attack happens only when the target is within `reach` and they see each other. Until then the attacker walks.
  - A hunter that had noticed its prey and no longer sees it moves to where the prey was when it last noticed it
    (its order is `move`), then stops. On the way it notices the prey again as usual. A prey that only gets
    farther than `detection`, still in sight, is given up at once. A `teleport` of the hunter ends the search.
- `exit` (optional): `{"position": [x, y], "radius": meters, "guard": actor id}`, with a radius above 0. The hero then wins by being
  alive within the radius (the edge included) of that point, also with enemies alive, and killing every enemy does
  not win. Without an exit the hero wins when it is the last one alive. A dead hero loses in both cases.
  A win is final: it is taken at the end of a tick, and from then on the winner takes hits with `damage` 0 and
  stays the winner. Without an exit, a hero who is the only actor of the run has had nothing to win yet.
  Like other points, an exit in a wall or outside the bounds becomes the nearest point of the floor.
  With `guard` (optional: the id of an actor other than the hero) the exit is shut while that actor lives: the hero
  does not win there until it dies, and then also wins if it already stands within the radius (ADR 0040).
- `waves` (optional, needs `floor`): rooms that shut and release waves of enemies (ADR 0049), each as `{"area":
  [x, y, width, height], "waves": [[enemy, ...], ...], "pause_ticks", "warning_ticks", "min_distance", "max_alive",
  "margin"}`, all required. `area` is in whole tiles; an `enemy` is written as an actor without `position`, `hunts`,
  `room` and `wears`, and hunts the hero.
  - The room shuts once the hero is `margin` meters or more inside its edges and no body touches a floor tile next
    to it. Those tiles are wall until the last enemy of the last wave is dead.
  - The first wave starts at once, each later one `pause_ticks` after the one before is dead.
  - A warning lies on the middle of a floor tile drawn from `Rng`, at least `min_distance` meters from the hero, and
    the enemy arrives there `warning_ticks` later. When the hero is then closer than that, or there is no room, a
    new warning is put down.
  - At most `max_alive` enemies of the room live or are warned of at once.
  - While a room has waves to come, killing every enemy does not win a run.
- `close_attackers` (optional, whole number, never negative; 0, as without it, is no limit): at most this many
  close attacks are prepared against one prey at once. A close attack has `prepare_ticks` and no `arrow_speed`,
  `charge_speed` or `healing`. A hunter with one and no other ability goes for its prey only when its cooldown is over
  and it is among the nearest such hunters for the turns that are free (ties go to the first in the list; farther
  than 6 m it just comes closer while a turn is free). Else it waits 2.6 m from the prey, on a side that follows from
  its id, and walks around the prey to get there. A hunter never trades places with its prey then.
- `win` (optional): `"waves"` wins the run by living through the waves of all rooms, instead of by the exit.
- `actors`: in the order they act. An actor's id is its place in the list, from 1. A starting position outside the
  floor is moved to the nearest point of it.
  - `position`, `speed` (meters per second), `max_health` (whole number), `detection` (meters).
  - `attack`: `damage` (whole number), `reach` (meters), `cooldown_ticks` (whole number) and, optional,
    `prepare_ticks` (whole number, 0 without it), `arrow_speed` and `charge_speed` (meters per second, 0 without them), `recover_ticks`, `locks_aim`
    and `stun_ticks` (whole number, 0 without it), `arc_degrees` and `burst_radius` (see below), and `element` (`"water"`, `"lightning"` or `"fire"`, none without
    it, see "Elements").
  - An attack with `arc_degrees` (60, 90, 120, 180 or 240; 0, as without it, is none) hits everyone in an arc
    (ADR 0053): where it would hit its target, every enemy within `reach` and within half of the angle to either
    side of the direction to the target, the edges included, that no wall hides is hit once, in the order of the
    actors: a `swing` event that names the target, then the `hit` events. Friends (see `side`) are passed by and
    a dashing enemy is missed. It has no `arrow_speed`, `charge_speed`, `directions` or `healing`.
  - `volley` (optional): a second attack, written as `attack`, which makes a hunter a boss. It uses the volley when
    it is ready, sees its prey in reach of it, and the prey is out of reach of `attack` or the last prepared attack
    was `attack`. Otherwise it uses `attack`.
  - `turn` (optional, only with `volley`): `{"ticks", "attack"}`, what the boss does at half of its health. On the
    hit that first leaves it below half, it gives up what it prepared and for `ticks` ticks (at least 1) neither acts
    nor loses health. From then on it uses `attack`, written as any other, every other time it is ready and its prey is
    in reach of it. Going home takes the change back.
  - `inner_reach` (optional in an attack, meters, 0 without it): a prepared hit misses a target closer than this, so
    that the warning is a ring with a safe middle.
  - `heal` (optional): makes a hunter a healer. Written as `attack`, plus `healing` (whole number above 0): the health
    it gives its target, up to the maximum. Its `damage` and `arrow_speed` are 0, and `healing` is allowed only here.
    Its friends are the living actors on its side (see `side`), not itself.
    - It walks into `reach` of a friend that is hurt and prepares (a `prepare` event), then heals it (a `heal` event). It
      chooses the friend that lost the most health, of those it sees within `reach`, or else within `detection`. The
      first in the list wins a tie. It does this also while it does not notice its prey, as long as that one lives.
    - The preparation ends at once, without a heal, when the friend gets out of reach or behind a wall. The cooldown
      counts from there. The death of one of the two ends it too. The cooldown is shared with `attack`.
    - Closer to its prey than `keep_distance`, it steps away before anything else.
    - It uses `attack` only while it sees no friend within `detection`. With all three numbers of `attack` at 0 it then
      only keeps away.
  - `dash` (optional): `{"distance": meters, "ticks", "cooldown_ticks"}`, what a `dash` command does (ADR 0037).
    Without it the actor cannot dash. `distance` is from 0 to 100, `ticks` from 1 to 600 and `cooldown_ticks` never
    negative.
    - For `ticks` ticks, from the tick of the command, the actor covers `distance` in equal steps in the direction of
      the command. Walls stop it or let it slide, as a walk, and bodies do not.
    - Blows and arrows miss it on all of those ticks. An arrow flies on. A heal still reaches it.
    - It drops its order and what it was preparing. Orders that arrive meanwhile are obeyed afterwards.
    - On the last tick, if it would stand on a body, it ends at the first free spot back along the way it came,
      trying five per step, or else at a free spot nearby.
    - The next dash is allowed `cooldown_ticks` after the command of this one, and never while it lasts.
  - `blow` (optional): an attack that only hits, written as `attack`, without `arrow_speed`, `directions` and `arc_degrees`: what a
    `blow` command does (ADR 0041). Without it the actor cannot strike all around.
    - With a `burst_radius` it is a spell (ADR 0055): it hits every enemy within that many meters of its aim that no
      wall hides from there. The aim is that of the command, cut back to `reach`, and to the wall when one hides it.
      Without one it is the place of the enemy in `reach` with the most enemies around it, of equal ones the nearest.
      With no enemy in reach the command is ignored.
    - The actor stands for `prepare_ticks`, keeping its order, and then every enemy in `reach` that no wall hides is
      hit once (no friend, see `side`), in the order of the actors: a `blow` event, then the `hit` events. A dashing enemy is missed.
    - The next blow is allowed `cooldown_ticks` after this one lands. A dash gives it up, at no cooldown.
  - `walk_percent` (0 to 100; 0, as without it, stands), only in `attack`, `blow` and `heavy` (ADR 0058): the percent of its
    speed the actor walks at while the attack is under way.
    - A `blow` with it keeps a `move` going while it is prepared.
    - An `attack` with it has no `prepare_ticks` and goes on by itself, whatever the order: once the cooldown is over,
      it hits the enemy the actor chose while that one is in reach and in sight, else the nearest such one. An attack
      order chooses its target; one given during a `move`, on a target that can be hit now, only chooses, and the walk
      goes on. For `walk_ticks` ticks after a hit the actor walks at `walk_percent`.
    - With `step` (meters) a hit takes a short step toward its target. Walls, the room and bodies stop it. It does not
      end where an enemy's preparation, charge or arrow would hit, unless the actor walks a `move` toward that side.
  - `skills` (optional): the skills of the bar from slot 1, by name as in `abilities` (ADR 0061). `skill` uses the one of a
    slot and `use` the one of a name. `hit_refund_ticks` (optional) is what each swing of the basic `attack` that lands
    takes off their cooldowns, once a tick. A skill without a clock fills with defeated enemies, and says so with a
    `full` event. `open_skills` and `filled` (optional, only at the start of a run) are how many slots are open and
    how many enemies it has filled with.
    `chain` and `spin` are the skills of the warrior (ADR 0064), with their numbers in `res://features/abilities/`:
    - `chain` flies to its aim, else to the middle of the best group in reach, and stops before a wall: a `chain`
      event. Everybody within 4 m of that end who is seen from it is pulled to 1.5 m in front of the user, each with
      a `yank` event, and gives up what it was preparing. With more than 40 `max_health` it comes half the way; a
      boss, a dashing enemy and a charger that aims or runs do not move.
    - `spin` hits everybody within 3 m three times, 24 ticks apart, each time with a `spin` event. Its user may walk
      and starts no other strike; a dash ends it. The last hit throws those with at most 40 `max_health` back 1.5 m,
      each with a `yank` event.
  - `abilities` (optional): the names of the other abilities it can use on command (ADR 0059), each the name of a file
    in `res://features/abilities/` or `res://tests/abilities/`. No path comes from data.
  - `heavy` (optional): the charged attack, written as `attack`, with `hold_ticks` and `line_width` above 0 and
    without `arc_degrees`, `directions` and `prepare_ticks`. It is what a `heavy`
    command does (ADR 0060). `push` and `push_health` are optional.
    - With `arrow_speed` it is an arrow that flies the line instead of hitting at once, and `line_width` only aims it.
      `pierce` (optional, in any attack with an arrow) is how many weak enemies an arrow goes through, `-1` all of
      them, and `pierce_health` is the `max_health` up to which one is weak (ADR 0066).
    - With `arrow_speed` and `burst_radius`, both, it is a bolt that flies `reach` and bursts, and needs no
      `line_width`. With `burn_ticks` the ground where it burst then burns that long: every `burn_every_ticks`
      each enemy on it loses `burn_damage` (ADR 0065).
    - `"heavy": true` raises the weapon. Held for 12 ticks, more than a tap, there is a `heavy_raise` event. While it is held the actor attacks nothing,
      only goes on with a `move`, at `walk_percent`, and `hold_ticks` after it was raised there is a `heavy_ready`.
    - `"heavy": [x, y]` lets go toward that direction, `[0, 0]` toward the nearest enemy in `reach`, else `[1, 0]`.
      Held for `hold_ticks` or more, it hits every enemy within `reach` ahead, in a line `line_width` across, that no
      wall hides: a `heavy` event, then the `hit` events. Enemies with `max_health` up to `push_health` are pushed
      `push` meters. The next one may be raised `cooldown_ticks` later, and the attack waits from this tick.
      Held for less, nothing happens.
    - A `dash`, `blow` or `quick`, a `freeze`, `stun` or blindness give it up.
  - `quick` (optional): the second ability, written as `attack`, with exactly one of `arc_degrees` and `line_width`
    (meters across a line in front of the actor), and optional `push` (meters); no arrow, burst, `directions` or
    `prepare_ticks`. It is what a `quick` command does (ADR 0056). It aims itself at the nearest enemy in `reach`
    whose mark it can finish, else at the nearest one, and with no enemy in reach the command is ignored.
    - It hits at once, with a `quick` event and then the `hit` events. It finishes marks as a blow does and leaves
      none. It has its own cooldown, from the command, and `dash`, `blow`, `frozen`, `shocked` and `blind` keep the
      actor from it as from a blow.
    - `push` then moves whoever it hit straight away, as far as walls allow. A boss (with `volley`), a charger
      that aims or runs and a dashing enemy stay.
  - An attack with `arrow_speed` may have `burst_radius` (meters): its arrow bursts where it stops (on an actor, at a
    wall or edge, or at the end of its flight), with a `burst` event, and then hits every enemy within that radius that
    no wall hides.
  - `haste` (optional, never negative, 0 without it): below half of its maximum health the actor walks this many times
    as fast, and each `cooldown_ticks` is divided by it. Preparations stay as long.
  - `room` (optional, `[x, y, width, height]` in meters): the actor starts inside it and never leaves it. A hunter whose
    living prey is outside it goes back to where it started and gives up what it prepared. After 300 ticks of that it
    gets its health back; until then it keeps its wounds. No hit hurts it while the prey is out (ADR 0076).
  - An attack may have `directions` (0, 1, 2, 4 or 8, 0 without it). Above 1, it needs `arrow_speed` and
    `prepare_ticks` above 0, and shoots that many
    arrows, evenly all around, when the preparation ends, also with the target out of reach. The first flies along the
    direction to the target when the preparation began.
  - An attack with `prepare_ticks` above 0 does not hit at once. The attacker stands still for that many ticks, and
    then hits only if the target is still in reach, with no wall between; `cooldown_ticks` counts from that tick, hit or miss. Orders that
    arrive meanwhile are obeyed afterwards. The death of the attacker or of the target, or a `teleport` of the
    attacker, cancels the preparation.
  - `recover_ticks` (optional, needs `prepare_ticks`): after the preparation ends, hit or miss, the attacker stands
    for that many ticks more.
  - `locks_aim` (optional, `true` or `false`, needs `prepare_ticks`): the arrow flies along the direction to the
    target when the preparation began, also when the target is out of reach at its end.
  - An attack with `arrow_speed` above 0 shoots an arrow where it would hit. The arrow is aimed at where the target
    is at that tick and flies straight, from the next tick on, as far as `reach`. It hits the first living actor that
    comes within 0.4 m of its line with no wall between, except the archer and its friends (see `side`). It ends at that hit, at a wall, at the bounds or at the end of its range. Arrows fly after the
    commands of a tick and before the actors act, in the order they were shot, also when their archer is dead.
  - An attack with `charge_speed` above 0 is a charge (ADR 0039). It needs `prepare_ticks` above 0, and has no
    `arrow_speed` or `healing`; only it may have `stun_ticks`. When the preparation begins, its lane is set: from the
    attacker toward the target, as far as `reach`, cut where the floor or the `room` of the attacker ends. When the
    preparation ends, hit or miss, the attacker runs along the lane from the next tick on, and does nothing else.
    - It passes through bodies. Each living actor whose center it comes within the sum of the two body radii (at least
      0.4 m), with no wall between, takes the damage once, except the friends of the attacker (see `side`).
    - A dashing actor is missed, as by blows and arrows.
    - At the end of the lane the cooldown counts, and the attacker takes the nearest free spot when it is in a body.
    - A lane that was cut short ends in a `stun` event: for `stun_ticks` ticks the attacker does nothing.
  - `max_health` is at least 1; `speed`, `detection`, `damage`, `reach`, `cooldown_ticks`, `prepare_ticks`,
    `arrow_speed` and `keep_distance` are never negative.
    An `attack` with all three at 0 is no attack: the actor ignores attack orders.
  - `body_radius` (optional, meters, 0 without it): the size of the body. Living actors with a body do not overlap by
    more than 0.05 meters. A step that would come closer goes along the side of the body in the way, or else does not
    happen; a `move` that ends inside a body ends beside it, and so does a hunter's search. Where a walker cannot get around, as in a one-tile
    corridor, it trades places with the body (a `swap` event) if that shortens its way there, around walls: a commanded
    walker with a `move` order (a search too) with anybody, a hunter chasing its prey only with an actor that has no order, and nobody with one preparing an attack. No trade takes either of the two out of its `room`.
    A new or teleported actor whose spot is taken gets a free one nearby. Where there is no room, bodies start
    overlapped and never get closer. An attack with a `reach` shorter than the two radii never gets there.
  - `keep_distance` (optional, meters, 0 without it): a hunter that notices its prey closer than this steps away
    from it instead of attacking. When the step would take it less than half a step farther, it attacks.
  - `hunts` (optional): id of another actor. This actor then gives itself its orders.
  - `seeks` (optional, `true` or `false`, `false` without it): this actor chooses its own prey, and so gives itself
    its orders, as with `hunts`. A `hunts` beside it is only its first prey.
    - It chooses before it acts: the nearest living actor that is not on its own `side` (with no side, anybody else)
      that it notices, which means within `detection`, in sight and inside its `room`. The first in the list wins a tie.
    - It keeps that prey while it notices it, also when another comes closer, and while it prepares an attack.
    - When it notices nobody, it keeps the last one, and does as a hunter of that one: it searches behind a wall, and
      stands once the prey is out of `detection` or dead. Before its first prey it only obeys commands.
  - `side` (optional, whole number, never negative; 0, as without it, is no side): who the actor fights with. Two actors are friends when both have the same
    side. When one of them has none, they are friends when they hunt the same prey. Arrows, blows and charges pass
    friends by, and a healer heals only friends.
    - Friends with the same side are not targets of each other either: an attack order on one is ignored, a hunter does
      not go for one it hunts, and they do not count as enemies left for the `outcome`. Friends only by their prey can
      still be ordered to attack each other.
  - `wears` (optional): the items it has at the start, as a list like the `items` of `drops` without `weight`, at
    most one of each kind. It starts at full health, with what they add, less `hurt`.
  - `hurt` (optional, whole number below the maximum health): the health it lacks at the start, as a hero that
    came down the stairs does (`rest_percent` of `floors.tres` came back).
  - `carries` (optional): the potions it has at the start, one entry each, written as in `wears`. At most `carry`.
  - `picks_up` (optional, `true` or `false`, `false` without it): the actor picks items up (see "Items").
  - `drops` (optional): what it may drop when it dies, as `{"nothing": 4, "items": [...]}`. Each item has `weight`,
    `name`, `kind` (`"weapon"`, `"armor"`, `"charm"` or `"potion"`) and, optional, what it adds: `damage`, `max_health` (whole
    numbers) and `speed` (meters per second). A potion also needs `heals` and `carry` (see "Potions"). `nothing` and the
    weights are whole numbers, never negative, and add up to at most 1000000000. A weapon may have an `attack`, which takes the place of the basic attack while it is worn. An item may also have `bonuses`, as below, and `drops` may have `rarity`
    (see "Items").
  A weapon may also have `skill`: the name of a file in `game/features/loot/skills`, which takes the place of the skill
  of the same command while the weapon is worn (ADR 0069). No draw adds bonuses to an item that has its own.
  - `mark` (optional): how an elite looks and what it is called, as `{"title": "FOE_GNAWER", "size": 1.5,
    "tint": "bf8cff"}`. All three are required. No rule reads it.
- `chests` (optional): see "Chests". Each is `{"position": [x, y], "guards": [actor ids], "drops": {...}}`, with `drops` as
  of an actor. A position in a wall becomes the nearest point of the floor.
- `developer` (optional, `true` or `false`, `false` without it): whether the simulation obeys developer commands.
- `commands` (may be empty, or one packed string, see `docs/recordings.md`): `tick` (from 1), `actor`, and exactly one of `move` (`[x, y]`), `attack` (actor id),
  `dash` (`[x, y]`, a direction of any length; `[0, 0]` is taken as `[1, 0]`), `blow` (`true`, or `[x, y]` as the aim of a spell), `quick` (`true`), `heavy` (`true` or `[x, y]`),
  `skill` (the slot of a skill, from 1, with an optional `at` as for `use`),
  `use` (the name of another ability, see `abilities`, with an optional `at` of `[x, y]` as its aim),
  `choose` (card number, see "Power-ups"),
  `take` (item id, see "Items"), `open` (chest id, see "Chests"), `drink` (`true`, see "Potions") or a developer command. Ids of actors that do not exist are allowed. Commands of the same tick apply in the order listed.

### Developer commands

Ignored unless `developer` is `true`. Those about a dead actor, or one that does not exist, do nothing.

- `invincible` (`true` or `false`): hits still happen, with `damage` 0.
- `heal` (`true`): all the health back.
- `kill` (`true`): dies at once, invincible or not, with a `death` event.
- `teleport` (`[x, y]`): moves at once, to the nearest point inside the bounds, and cancels the order.
- `add`: an actor written as in `actors`, without `room`, with the next id. It acts from this tick on. A `hunts` that names no other
  actor is ignored. This command has no `actor`.

## Elements

`reactions` of the run (optional; without it elements do nothing) is the table:
`{"mark_ticks": 180, "boss_limit_ticks": 45, "table": [{"of": ["water", "water"], "effect": "freeze", "ticks": 90}]}`.
The table may have `hold_break_ticks` (0 without it): that many ticks after a freeze, stun or blindness ends, a
new one does nothing, and neither does one while it lasts. The mark is used up all the same.
Each entry has `of`, two elements in either order (one entry per pair at most), `effect`, and what that effect uses of
`ticks`, `reach` (meters), `damage` and `every_ticks`, never negative and 0 without them.

- A hit of an attack with an `element` leaves that mark on its target for `mark_ticks` ticks, the tick of the hit
  included. A newer mark replaces the older one. A missed or dashed attack leaves none.
- A `blow` or a `quick` with an `element` finishes: a marked actor it hits loses the mark, and the reaction of the two elements
  goes off, after all the hits of the blow, with a `reaction` event. A blow leaves no mark, and without an `element`,
  or without an entry for the two, the mark stays.
- A reaction reaches the enemies of the striker within `reach` of the marked actor that no wall hides from it.
  - `freeze` and `stun`: the marked actor does nothing for `ticks` ticks, counting the tick of the blow. It gives up
    what it was preparing (a blow too), ends its dash, whose cooldown stays, and the run of a charge, and ignores
    `dash` and `blow` commands (orders are kept, and `drink` and developer commands are obeyed). The wall stun of a
    charger goes on.
  - `blind` (steam): for `ticks` ticks, every actor reached notices, attacks and heals nobody. It gives up what it
    was preparing (a blow too) and ignores `blow` commands. It only finishes a walk, a dash or the run of a charge.
    An actor that `seeks` chooses no new prey while blind, frozen or stunned.
  - `jump`: `damage` to every actor reached but the marked one. `explode`: to the marked one too. Dashes miss both.
  - `burn`: `damage` to the marked actor every `every_ticks` ticks (at least 1), for `ticks` ticks. A newer burn
    replaces the older one. With `every_ticks` above `ticks` it never bites.
- Damage of a reaction is its `damage`, less armor. Worn weapons add nothing to it.
- A boss (an actor with `volley`) is frozen, stunned or blind for at most `boss_limit_ticks`, and while it is frozen
  or stunned a new freeze or stun does nothing. The same for blindness.
- A boss that goes home loses its mark and everything a reaction left.

## Companion

`companion` of the run (optional) is the one companion of the hero, actor 1 (ADR 0050):
`{"speed": 7, "stay": 1.5, "leash": 10, "attack": {"damage": 3, "reach": 6, "cooldown_ticks": 20}}`, with `attack`
written as that of an actor, and optional `position` (that of the hero without it), `hits_all` (`true` or `false`,
`false` without it) and `shield_limit` (whole number, 0 without it).

- It is not an actor: nothing targets it, hits it or is blocked by it, and it does not count for the `outcome`. It
  has no health. In events its id is **0**.
- It acts after the arrows and before the actors, while the hero lives. Farther than `leash` meters from the hero it
  jumps to where the hero is. Else, farther than `stay`, it walks toward it, around walls.
- When its cooldown is over it attacks the nearest enemy of the hero within `reach` that it sees (the first in the
  list wins a tie), or with `hits_all` each of them. It hits at once and leaves the mark of its `element`. A dashing
  enemy is missed. The cooldown does not start without an enemy in reach. `prepare_ticks` and `arrow_speed` do nothing.
- Of the power-ups, `kindle`, `trail` and `twin` count it as a companion.
- Without a way to the hero, such as out of a room that shut, it jumps to the hero.
- With `healing` above 0 it instead heals the hero, within `reach` and in sight, while the hero is hurt or its
  shield is below `shield_limit`. What the health does not take adds to the shield, up to `shield_limit`.
- A shield takes damage before the health does, after armor. The `damage` of a `hit` is what the health lost.
- A `blow` adds the whole shield to the damage of every enemy it hits, and the shield is then gone. A blow that hits
  nobody keeps it.

## Marks

`marks` of the run (optional, issue #419) is `{"max_marks": 3, "damage_per_mark": 12, "pass_damage": 30,
"pass_radius": 2, "life_health": 6, "life_reach": 1.2}`, none below 0.

- Each hit of the basic attack of actor 1 leaves one mark on a target that lives through it, up to `max_marks`.
- Each hit of its `spin` first uses up the marks of the enemies it reaches, for `damage_per_mark` each, with a `hit`
  event. A dashing enemy keeps its marks.
- Then each enemy that had `max_marks` gives a `burst` event, leaves a drop of life where it stands and hurts the other
  enemies within `pass_radius` of it by `pass_damage`. That damage bursts nothing.
- At the end of a tick the hero, while hurt, takes each drop within `life_reach`: `life_health` back, a `heal` event.

## Beat

`beat` of the run (optional, ticks, issue #419): on a tick that is not a multiple of it, no basic attack strikes,
no attack begins to be prepared and no wave lays a warning. Commands answer as always.

## Power-ups

`power_ups` of the run (optional) is `{"offer_ticks": [600], "table": [{"name": "kindle", "effect": "kindle"}]}`.
Cards are named by their place in `table`, from 1. Actor 1 is the hero, and its companions are the other actors on its
`side`.

- At the end of each tick of `offer_ticks`, while the outcome of the hero is `ongoing`, up to three different cards
  that were not taken yet are drawn from the run's random source.
- With `"after_waves": true`, such an offer is also made when a wave of a room is over and another one of that room is
  to come.
- While cards are offered no tick goes by. A `{"actor": 1, "choose": 4}` command takes an offered card; it belongs to
  the next tick, which then runs, with the commands listed after it. Every other command, and a card that was not
  offered, is ignored.
- A taken card lasts until the run ends. `effect` is one of:
  - `stat`: adds `amount` to `stat` of the hero (`damage`, `health`, `speed`, `attack_speed`, `reach` or `armor`), or
    multiplies it with `"multiply": true`, as a modifier.
  - `kindle`: a mark that a companion leaves is fire.
  - `spread`: each reaction of a blow of the hero also goes off on the nearest other enemy within `reach` of its target.
  - `trail`: a dash of the hero marks the enemies within `reach` of it, on every step, with the element of the first
    companion whose attack has one.
  - `twin`: a companion whose attack is allowed also attacks the nearest other enemy it reaches. Heals are not doubled.

## Rooms that reward

`rewards` (optional): `{"heal_percent": 20, "rooms": [[2, 3], [4]]}`. Each room is the ids of the enemies in it, and
`heal_percent` is above 0 (ADR 0054). A room is cleared when all of them are dead, and so is a room with waves after
its last wave. For each cleared room the hero gets `heal_percent` of its most health back, with a `heal` event, and
is offered a power-up of the deck. Both wait while a room is shut, while an enemy sees the hero or searches for it,
and while an offer is open. One room is rewarded a tick. A dead hero gets nothing.

## Events of a run

`run_events` (optional): `{"waiting": [{"name": "bell", "room": [x, y, width, height]}]}`. Each event
in `waiting` is one of `game/features/events/` and happens when the hero, actor 1, is in its room, once, with a
`run_event` event.
In the game the seed draws the events of a run (`events.tres`), and the floor below one gets what it says.

## Gold

`gold` (optional): `{"seed": 1, "held": 0, "forge": 0, "more": 0}`, none below 0. The numbers are those of
`game/features/gold/gold.tres`.

- An actor that dies, but the hero, can leave a pile where it died; the boss and the elite always do, and so does a
  chest that opens. The amount follows from `seed` and who drops, not from the run's random source. `more` adds that
  many percent to each pile (the bell).
- After the items, a living actor 1 takes every pile within `reach` of it into `held`.
- `forge` adds `forge_damage` for each level to the damage of every attack of actor 1.

## Items

- An actor with `drops` that dies draws from the run's random source once, unless all the weights are 0. The chance of
  each item is its weight over the sum of `nothing` and all the weights. The item lies where the actor died.
- After all actors have acted, each living actor with `picks_up` takes the items at most **0.5 meters** from it, in the
  order they got to the floor.
- It wears one item of each kind, and takes by walking over it only one of a kind it does not wear. Others stay on the
  floor.
- Items have ids from 1, in the order they get to the floor. A `take` order walks the actor to the item and, within
  0.5 meters, swaps it with the worn one of its kind: the old one lies where the new one was, with a new id. The order
  ends there, or when the item is no longer on the floor. An actor without `picks_up`, or an item that is not on the
  floor, makes the command ignored.
- `bonuses` of an item: at most two, as `{"damage": 3, "reach": 20}`. The kinds are `damage`, `health`, `speed`
  (centimeters per second), `attack_speed` (percent), `reach` (centimeters) and `armor`; amounts are whole, from 1.
  Attack speed divides the cooldown by 1 + percent / 100. Armor takes from each hit, which still does at least 1.
- `rarity` of `drops` (optional): `{"weights": [60, 30, 10], "bonuses": {"damage": [1, 4], ...}}`, with the weights
  of common, magic and rare (0, 1 and 2 bonuses) and the range of at least two kinds. After an item is drawn, the
  random source draws its rarity, then for each bonus a kind among those left and an amount. Without `rarity`,
  nothing more is drawn.
- Worn items add to the numbers of the actor. `damage` and `speed` never go below 0, nor `max_health` below 1.
- A change of maximum health keeps the damage taken, so swapping back and forth does not heal. It never kills: health
  stays at least 1, and the rest of the damage counts again when the maximum grows.

## Potions

- A potion is an item of the kind `potion`, dropped like any other, but it never draws a rarity. `heals` is the health that drinking it gives back
  and `carry` the most that an actor can carry, both whole numbers above 0. It is never worn.
- An actor with `picks_up` takes it by walking over it, or with a `take` order, while it carries fewer than `carry`.
  Otherwise it stays on the floor.
- The hero takes its potions down to the next floor of a run, and its wounds, less the part that comes back. A new
  run starts without them.
- A `drink` command uses one potion up and gives back `heals` health, up to the maximum, at once. It is not an order:
  the actor goes on with what it does. With no potion, or with full health, it is ignored.

## Chests

- Chests have ids from 1, in the order listed. A chest is not a body: actors walk over it.
- An `open` order walks the actor to the chest until it is at most **1 meter** from it. There the chest opens if all its
  `guards` are dead, and stays shut otherwise; the order ends either way, and also when the chest is already open. An
  actor without `picks_up`, an unknown chest or an open one makes the command ignored.
- A chest that opens draws once from the run's random source, unless all the weights of its `drops` are 0, and the item
  lies where the chest is (see "Items").

## Checks: `name`, `ticks`, `expect`

- `name`: says in plain English what must happen.
- `ticks`: how many ticks to run, at 60 per second, from 0 to 216000.
- `expect` (not empty): each entry has a `tick` from 0 to `ticks` and is checked after that tick ran; tick 0 is the
  start. It has one of:
  - `actor` and at least one of `position`, `health`, `max_health`, `potions` (the number carried), `shield`, `marks` (how many it has), `order` (`"none"`, `"move"`, `"attack"`, `"take"` or
    `"open"`) or `wears` (the names of its items, weapon first, then armor and charm);
  - `companion`: where the companion is, as `[x, y]`;
  - `living`: how many actors have not died, the hero too;
  - `offer`: the cards offered now, as their numbers in the order drawn; `[]` means none;
  - `gold`: the gold that actor 1 holds;
  - `piles`: all the piles of gold on the floor, as `{"amount": <gold>, "position": [x, y]}`, in the order they got
    there;
  - `floor`: all the items on the floor, as `{"item": <name>, "position": [x, y]}`, in the order they got there;
  - `events`: everything that happened in that tick, in order; `[]` means nothing. An event is
    `{"kind": "blow", "actor"}`, `{"kind": "run_event", "actor"}` (the hero walked into the room of an event), `{"kind": "quick", "actor"}`, `{"kind": "heavy_raise", "actor"}`, `{"kind": "heavy_ready", "actor"}`, `{"kind": "heavy", "actor"}`, `{"kind": "burst", "actor"}`, `{"kind": "spell", "actor"}` (a skill of the mage, or the ground it left, acted), `{"kind": "full", "actor"}` (a skill has filled), `{"kind": "guard", "actor"}`, `{"kind": "parry", "actor"}` (a hit was stopped), `{"kind": "quake", "actor"}`, `{"kind": "snare", "actor"}`, `{"kind": "volley", "actor"}`, `{"kind": "leap", "actor"}`, `{"kind": "rain", "actor"}` (the skills of the archer), `{"kind": "hit", "actor", "target", "damage"}`, `{"kind": "prepare", "actor", "target"}`,
    `{"kind": "heal", "actor", "target", "healing"}` (what the target really got back, above 0),
    `{"kind": "death", "actor"}`, `{"kind": "swing", "actor", "target"}`,
    `{"kind": "reaction", "actor", "target", "reaction"}` (the effect, such as `"freeze"`), `{"kind": "stun", "actor"}`, `{"kind": "swap", "actor", "target"}` or
    `{"kind": "find", "actor", "target"}` (the id of the item, worn for the first time: taking back one that was
    left behind in a swap is no find);
  - `outcome`: `"ongoing"`, `"won"` or `"lost"`, for actor 1 as the hero.

A position matches when it is at most **0.001 meters** from the expected one. Everything else must be equal.

## A runner

Start the run, then for each tick from 1 to `ticks` give the simulation the commands of that tick, advance one tick and
check the expectations of that tick. A failure says the scenario's name, the tick, what was expected and what happened.
