class_name Waves
extends RefCounted
## What each wave spawns. Names and hints are WAVE_n and HINT_n in locale/text.csv.

const LIST: Array[Dictionary] = [
	{"blade": 3},
	{"blade": 6},
	{"blade": 5, "bow": 2},
	{"executioner": 1},
	{"shield": 2, "blade": 4},
	{"captain": 1, "blade": 6, "bow": 1},
	{"zealot": 2, "blade": 5, "bow": 2},
	{"preacher": 1, "zealot": 1},
	{"captain": 1, "shield": 3, "blade": 4, "bow": 2},
	{"zealot": 3, "blade": 6, "bow": 3},
	{"captain": 2, "shield": 3, "blade": 6, "bow": 2},
	{"warlord": 1, "shield": 1, "blade": 3},
]
const BOSSES := {4: "executioner", 8: "preacher", 12: "warlord"}
