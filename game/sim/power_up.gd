class_name PowerUp
extends Resource
## One upgrade that lasts until the run ends, so that a new one is data.

## `STAT` changes one number of the hero. The others change how one plays (`PowerUpRules`).
enum Effect { STAT, KINDLE, SPREAD, TRAIL, TWIN }

## Its name in data, and in `texts.csv` as `POWER_<TITLE>`.
@export var title: String
@export var effect: Effect
## Only for `STAT`: which number, how much, and whether it multiplies.
@export var stat: Item.Stat
@export var amount: float
@export var multiply: bool
## Meters, for a spreading reaction and for the trail of a dash.
@export var reach: float
