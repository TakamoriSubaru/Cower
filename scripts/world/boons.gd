class_name Boons
extends RefCounted
## Rumours the player can pick between waves. Each id is also a translation key.
## World and Player ask `world.has_boon(id)` where the effect applies.

const ALL: Array[String] = ["LUNGS", "BREATH", "MEMORY", "MERCIFUL", "HEAVY", "FEET", "COAT", "GHOST", "EXAMPLE", "CORNER"]
## These need more than one life to mean anything.
const NOT_WITH_ONE_LIFE: Array[String] = ["MERCIFUL", "COAT", "CORNER"]
const OFFER_AFTER: Array[int] = [2, 4, 6, 8, 10] ## Waves that end with a choice.


static func offer(owned: Array[String], one_life: bool) -> Array[String]:
	var pool := ALL.filter(func(id): return id not in owned and not (one_life and id in NOT_WITH_ONE_LIFE))
	pool.shuffle()
	var picked: Array[String] = []
	picked.assign(pool.slice(0, 3))
	return picked
