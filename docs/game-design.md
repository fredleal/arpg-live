# Game design

Where the first release of the game goes, and the world after it. Points marked **decided** are from Fred, with their
day. Rules that already exist are in `docs/scenarios.md`; the reasons behind the code are in `docs/adr/`.

- [base-version.md](base-version.md): what the first release contains.
- [companion.md](companion.md): the companion that fights by itself. It is for after the first release.

## What is in the game today

A direction that is written here is not always in the game yet. On Dec 29, 2026:

| Part | Where it is |
| --- | --- |
| Three classes, town, church of three floors, boss, gold, blacksmith, healer, the bell | In the game |
| Wounds that stay from one floor to the next | In the game |
| Marks and burst, a fight on a beat | Only in the test room `?scene=marks` |
| Debt, pacts, "down or home", the church that collects, a church without a bottom | Not built |
| The approved look of the characters | Not in the game: the current look is the old one |

## The debt

**Decided** by Fred on Dec 28, 2026, after six reviews of the prototype. It is the direction of the first release, and
wins where something below says otherwise. In one sentence: a dark ARPG with items that stay and fluid combat, in which
the basic attack prepares by itself and the player chooses the moment of the combo.

The hero sold their soul. Each power they accept raises the **debt**, one number that is always on the screen. As it
rises, enemies get stronger, rewards get better, the music gains layers, the body of the hero changes and a
death costs more. One number ties difficulty, loot, music, looks and story together.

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

### The order of work

**Decided** on Dec 29, 2026: people play first, and what they do decides what is built.

| When | Work | Goes on if |
| --- | --- | --- |
| Until Jan 3, 2027 | Fred and three people play the version of Dec 29 | Somebody starts another run without being asked |
| From Jan 3 | A panel to tune the fight, a safe save, a faster start, a report of a run, updated tools, one room in the new look | The fight with marks is one that Fred wants to repeat |
| Until Jan 14 | Marks in the game, down or home, the church collects, debt and pacts, a boss that is fair for the mage | The same people want one more run |
| Jan 15 to 30 | Look, animation, story, a new test, then version 1.0 | |

A new idea enters only if another one leaves. If the people do not find the exit, the way to it comes first; if they do
not know what killed them, the warnings do; if the marks do not make anybody want to repeat, they are tuned before
anything is built on them.

### The church collects

**Decided** on Dec 29, 2026, in a simple form without dice. It takes the place of the dice of death.

- A hero who goes home, or who wins, keeps everything.
- A hero who dies chooses **one** of the three worn items to keep. The others melt into gold.
- The first three deaths of each class cost nothing.
- Gold is never lost. A melted item is worth much less than an improvement of the blacksmith, so that dying is never a
  way to get rich.

So every run leaves something, and going home is a real choice. Dice, a thief and a bribe can come after 1.0.

### After 1.0

One at a time: the necromancer, who keeps the companion; two paths for each class, one that deepens its style and one
with another weapon; and a town for each class, whose region suits it by how its enemies behave and not by a bonus on
damage.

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
place of a death changes its price.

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
