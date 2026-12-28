# Game design

What the game wants to be, and what has to be proven first. Fred decided the points marked **decided** on Dec 25, 2026.
Where a point is from a later day, it says so.
The others are proposals. Rules that already exist are in `docs/scenarios.md`; the reasons behind the code are in
`docs/adr/`.

The first release does not have the companion: three classes come first, as `docs/base-version.md` says. "The debt" is
the direction of that release. What follows it is for later, and the prototype in `?scene=companion` keeps it alive.

## The debt

**Decided** by Fred on Dec 28, 2026, after six reviews of the prototype. It is the direction of the first release, and
wins where something below says otherwise. In one sentence: a dark ARPG with items that stay and fluid combat, in which
the basic attack prepares by itself and the player chooses the moment of the combo.

The hero sold their soul. Each power they accept raises the **debt**, one number that is always on the screen. As it
rises, enemies get stronger, rewards get better, the music gains layers, the body of the hero changes and the dice of
death get worse. One number ties difficulty, loot, music, looks and story together.

1. **Three marks and a burst.** The automatic attack leaves up to three marks, and a skill bursts them. The burst passes
   on to those close by. Each class does it in its own way.
2. **Attacking heals.** A burst leaves life on the floor. Health does not come back in full on the next floor.
3. **Down or home.** After each floor the player takes what was found home, or goes down with more debt.
4. **A church without a bottom.** After the boss it goes on.
5. **One pact for each floor:** one of three, for this run only, always with a price.
6. **Real hordes:** groups of 8 to 15 weak enemies that go in one good burst.
7. **A boss on the beat,** with a second half that changes the music.
8. **An item is one sentence,** such as "your spin pulls enemies in", and not a list of percentages.
9. **Every return to the town has a new line,** after a win and after a loss. The story moves on in chapters that count
   losses too, and a chapter opens something.

What is automatic follows a beat of 120 per minute, and so do the warnings of enemies. The player is never asked to hit
on the beat, and an input never waits for it. Walking alone must lose, and gathering and bursting must win: robots
measure both.

| Until | Work | Goes on if |
| --- | --- | --- |
| Jan 4, 2027 | Combat: points 1, 2, 6 and 7, and the repairs of the reviews (#419 to #430) | Fred wants to play again |
| Jan 11 | Debt, pacts, down or home, shapes of floors | 3 of 5 testers start another run without being asked |
| Jan 23 | Art, animation and story, then version 1.0 | |

**After 1.0**, one at a time: the necromancer, who keeps the companion; two paths for each class, one that deepens its
style and one with another weapon; and a town for each class, whose region suits it by how its enemies behave and not by
a bonus on damage.

## The companion in one sentence

An isometric ARPG in which **the companion prepares and you finish**: it fights without a pause and leaves enemies wet,
charged or burning, and your abilities turn that into a reaction.

## A run

**Decided** on Dec 26, after playing the prototype: the player explores rooms with groups of enemies in them, and where
to fight is a choice. A room that shuts and releases waves is the exception, one per floor. A boss waits at the end.

- The groups stand in their rooms until they notice the hero. Pillars and walls stop walking and sight.
- A cleared room gives back some health and offers a power-up, never in the middle of a fight.
- The waves of the room that shuts are data, and their places come from the seed. A warning on the floor shows where an
  enemy will arrive.
- Everything must be readable on a phone held upright, with one thumb to walk and one for the abilities.

## The companion

**Decided:** one companion, chosen before the run. It attacks by itself, is never a target and never dies.

| Companion | What it does alone | What it asks of the player |
| --- | --- | --- |
| Water fairy | Quick shots at the nearest enemy | Pick the wet enemy and finish it |
| Lightning robot | Hits several enemies close to it | Pull a group together, then finish it |
| Healer | Heals the hero; healing above full health becomes a shield | Stand in the middle and spend the shield in a blow |

A companion is worth having when it changes **how one plays**, not only how much damage is done. If each hero has one
perfect partner, there is no choice left, so every pair must have a use.

The healer is the exception on purpose: it never attacks and leaves no mark. What it prepares is the shield, and the
blow that spends it is the finish.

## The hero and the weapon

**Decided** on Dec 26, 2026: there is one hero, and the weapon decides how it fights. The warrior and the mage are
weapons, not classes, so that a new way to fight is a data file and fits the loot later. A weapon has a normal attack,
a strong attack and its texts (ADR 0053). It is chosen before the run.

The first one is the sword: its normal attack hits everyone in an arc in front of the hero, so that standing against a
group pays, and its strong attack is the blow all around.

The second one is the mage's staff: its normal attack is a bolt that bursts where it hits, and its strong attack is a
spell on the floor where the player aims, which lands after a moment and carries the element of the run (ADR 0055).
The mage has 70% of the health, so that standing among enemies ends sooner.

The hero attacks while it walks (ADR 0058): the player walks with one thumb and uses the abilities with the other, and
taps an enemy only to choose it.

Each weapon also has a second ability on a short cooldown that uses up marks: the sword thrusts through a line, and
the staff pushes a cone of enemies away (ADR 0056). It is weaker and shorter than the strong attack.

## Elements and reactions

A hit of the companion leaves a mark for a short time. An ability of the hero that has an element uses up the mark and
sets off the reaction. Normal hits never do, so the player decides when.

| | Water | Lightning | Fire |
| --- | --- | --- | --- |
| **Water** | Freezes | Shock that jumps to others | Steam that blinds |
| **Lightning** | Shock that jumps to others | Stuns | Explodes |
| **Fire** | Steam that blinds | Explodes | Burns strongly |

The order does not matter. No companion of the prototype has fire. It comes from the hero, whose element is chosen
before the run, and from a power-up that turns the marks of the companion into fire. Only that power-up makes fire and
fire possible in the prototype. Bosses feel a reaction for a shorter time, so none can be held still for good.

## Loot

**Decided:** two layers.

1. **In the run:** the player chooses one of three power-ups. They last until the run ends, and most of them change the
   companion or the reactions.
2. **Outside the run:** items that are kept, with few prefixes and suffixes, short enough to read on a phone. Rare
   items change a rule, such as "your dash spreads the element of the companion".

## The world

Fred's direction of Dec 28, 2026, for **after the first release**: the map is the root of a tree turned upside down. The
hero starts on the surface, goes down and to the sides, and one way leads back up to a second city. From there the next
branch goes deeper, down to hell. The first release has only the town and the church (`docs/base-version.md`).

```text
Town by the river
 `- Church and crypts
     |- side branches, optional
     `- a way up -> City of the desert, a sea that dried up
                     `- Mangrove under the ground, roots and water
                         `- Sunken city
                             `- Hell
```

| Place | Idea | Part in the story |
| --- | --- | --- |
| Town and church | Night, stone, few lights | The town belongs to the lesser demon |
| City of the desert | Ships stranded in the sand | The world outside belongs to the dominant demon: here the hero is the monster |
| Mangrove | Roots, black water, mud that slows | The water that is missing above |
| Sunken city | Forgotten machines of an advanced people | They made the pact first, so that nobody would die. Nobody did: they are still there |
| Hell | Under the first town | The hero has walked in a circle, and chooses a side at the root of their own home |

- The root is the pact. It shows in the walls, more with each place.
- Each region is a run of its own of about three floors and a boss, short enough for a phone. Reaching a city lets the
  next run start there.
- The people of the sunken city are ours. No real gods, and nothing taken from the lost cities of other games. A
  church, a desert, a jungle and hell in that order is a known path of the genre, so the dried sea and the circle back
  home have to carry the difference.
- Each region needs a look, enemies, a boss and music of its own, so they come one at a time.

**Open:** what the side branches give, whether the hero can go back to an earlier city, and how the demon who rules the
place of a death changes the dice.

## Four versions of an enemy

**Decided** by Fred on Dec 28, 2026: one model makes four enemies (#415). The more armor, the stronger, and
in the story the armor is what the demon paid: whoever wears more has sold more.

| Version | Looks | In the fight |
| --- | --- | --- |
| Normal | No armor | As today |
| Magic | One piece | One power |
| Rare | More pieces and a glow | Two powers and an escort |
| Legendary | Full armor and a name | An attack of its own and a better item |

A version changes how one fights it, and not only how long it takes. The silhouette tells it apart, because on a phone
a color alone gets lost. Its color is on the armor, the eyes and the glow, never red or orange, which warn of danger.

## What comes first

A prototype in a test scene (`?scene=companion`, #265) with three companions, the six reactions, one floor and power-ups.
The published game does not change. Fred plays five minutes with each companion and answers:

1. Did it feel like a different game with each one?
2. Did I want one more run?

If an answer is no, the prototype changes before anything below is built.

## What waits for that answer

- **Collecting companions**, and a **base** where they live: first a simple screen, not a place to walk in.
- **Expeditions:** companions that stay home bring material to improve items, never finished items. The time away
  feeds the game and does not replace it.
- **Prefixes and suffixes** for the kept items, and the rare ones that change a rule.
- The enemies, traps, shrines and items of #233 to #238.

## Open questions

- Does the hero have an element, does the weapon give it, or does each ability have its own?
- How long is a run on a phone? The first guess is 10 to 15 minutes.
- How does a player find a new companion: from a boss, with materials, or by finishing a goal?

## The base it needs

The rules took one hero against everyone for granted. Each lock goes in its own pull request, and the recordings prove
that nothing else changed: sides (#256), modifiers (#257), enemies that arrive and leave (#258), choice of target
(#259), a list of abilities (#260). On top of them: elements (#261), waves (#262), the companion (#263) and power-ups (#264).
