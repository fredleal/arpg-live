# The base version: three classes, one town and a church

What the first release on `main` contains. Fred approved it on Dec 27, 2026. The companion of
[game-design.md](game-design.md) comes after it and stays hidden in `?scene=companion` until then. On Dec 28 Fred added
"The debt" to that page: it says how the combat and the progress of this version go on.

## In one sentence

The player chooses a warrior, an archer or a mage, leaves a small dark town and goes down three floors of a church,
gathering enemies and finishing them with hits that take the whole group.

**Who it is for:** somebody who opens the link for the first time, on a phone, knows what to do within a minute and wants
a second run.

## A run

Title → class → town → door of the church → three floors → boss → back to the town with what was found.

- 10 to 15 minutes.
- Progress comes from items and gold. There are no levels in this version.
- Each class has its own save.

## The classes

One mould for all: a skill **gathers**, one **bursts**, one **escapes** and one **finishes**. How each class does it is
what makes it different.

| | Warrior | Archer | Mage |
| --- | --- | --- | --- |
| Basic | Cut in an arc | Arrow | Bolt that bursts |
| Charged (held) | Breaks the ground in a line | Arrow through everybody | Larger bolt, burning ground |
| 1. Gathers, 3 s | Chain that pulls | Trap that pulls and holds | Vortex |
| 2. Bursts, 6 s | Spin | Fan of arrows | Wave of ice |
| 3. Escapes, 8 s | Parry that stuns | Leap back, shooting | Blink that leaves ice |
| 4. Finishes, by defeated enemies | Earthquake | Rain of arrows | Meteor |
| Health | High | Medium | Low |

- **No energy.** Each basic hit that lands brings the skills back sooner, so whoever hits more uses more.
- In the first run, skills 1 and 2 are open, 3 opens on the second floor and 4 on the third. Later runs have all four.

## Controls

| Action | Gamepad | Mouse and keyboard | Phone |
| --- | --- | --- | --- |
| Walk | Left stick | WASD or click | Left thumb |
| Basic | X | Left button | By itself, when an enemy is in reach |
| Charged | Hold X | Hold the left button | Hold the large button |
| Skills 1 to 4 | Y, B, RB, RT | Right button, Q, E, R | Four buttons around the large one |
| Roll | A | Space | Swipe of the right thumb |
| Potion | LB | F | Tap on the flask |
| Take, open, talk | X, with no enemy near | Click | Tap |

The player points in a direction, and the hit looks for the centre of the nearest group. Areas are generous on purpose.
The gamepad sets the feel; nothing is done until it also works on a phone, wide and upright.

## Rhythm

A hit has no weight when all enemies are alike, so each room mixes roles:

- **Crowd:** 6 to 10 weak enemies that fall to one or two hits and fly back.
- **Threat:** one or two dangerous ones, with a clear warning on the ground.
- **Elite:** one on each floor, with a name and a better item.
- **Rest:** a small or empty room after a large one.

A hit that reaches three or more freezes the picture for an instant, with a deeper sound and a light shake.

| What is measured | Goal |
| --- | --- |
| Clearing a common room | 15 to 30 s |
| Longest wait without a ready skill | 1.5 s |
| Standing still in a fight | Less than 20% |
| Enemies reached by an area hit, on average | 3 or more |
| Damage that walking or rolling avoids | All of it |
| The final word | Fred, playing |

## Loot, town and events

- A weapon that drops is always of the class that plays. Armor and charm are for all. Each class starts with four
  weapons, and at least one changes a skill.
- **Town:** one square on one screen, at night. The blacksmith improves the weapon up to +3, the healer sells one more
  potion for the next run, and the door of the church starts it.
- **Events:** the seed draws two or three of six for each run: the bell, the wounded at the door, the well, the dark
  room, the missing villager and the banquet.

## Mood

- Grey, brown and dark blue. Strong colours only for danger, items and magic. The dark never hides a warning.
- Three places: nave, crypt and catacomb.
- Characters are built from 3D parts, with a shape, a weapon and colours for each class.
- Guitar in the town, low strings in the church, silence before the boss. Samples of instruments have a free license.
- The mood is inspired by the action RPGs of the nineties. **Names, words, characters, maps and melodies are ours.**

## Not in this version

The warlock and the companion (first novelty after the release), a skill tree, levels, weapons of other classes, taking
items apart, long quests, voices and an app for the stores.

## Open

**The dice of death** (#410). After a death the lesser demon brings the hero back and rolls. Leaving the run while an
enemy hunts the hero rolls too, and the pause says so before. The odds are in `features/death_dice/dice.tres`: escaped
30, torn purse 20, cracked item 20, alms 15, looted 10, pact 5. The first three rolls of each class cost nothing.

- A torn purse takes a quarter of all the gold of the class, after the gold of the run is added.
- A cracked item works as before and is lost when it is drawn again. The starting weapon and the blacksmith's work are
  never at risk.
- A run of a chosen seed keeps nothing, so it rolls nothing.
- **Not built yet:** the thief (looted) and the pact. Until then both results are an escape.

Still open: mending a cracked item.

## Order of work

Four groups that run side by side. Fred plays a new version each day, and what is found goes into the next one.

1. **Warrior and rhythm:** #341 to #349.
2. **Archer, mage and loot:** #350 to #355.
3. **Town, events and mood:** #356 to #364.
4. **Finish:** balance, the first run, speed on phones, what testers find, and the release.
