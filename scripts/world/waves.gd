class_name Waves
extends RefCounted
## What each wave spawns, and the line shown when it starts.

const LIST: Array[Dictionary] = [
	{"spawn": {"blade": 3}, "hint": "WASD to move.  Left click to slash.  Space to dash through attacks."},
	{"spawn": {"blade": 6}, "hint": "Broken enemies run. Let them go to heal, or cut them down to spread Dread."},
	{"spawn": {"blade": 5, "bow": 2}, "hint": "Slash an arrow to send it back."},
	{"spawn": {"captain": 1, "blade": 6}, "hint": "A captain steadies the others. When one falls, they panic."},
	{"spawn": {"blade": 7, "bow": 3}, "hint": "Right click to roar. It rattles everyone nearby."},
	{"spawn": {"captain": 2, "blade": 6, "bow": 2}, "hint": "Press Tab to look inside their heads."},
	{"spawn": {"captain": 1, "blade": 9, "bow": 3}, "hint": "Too many to fight fair. Thin the crowd and the rest will crack."},
	{"spawn": {"warlord": 1, "captain": 1, "blade": 4, "bow": 2}, "hint": "The Warlord. Even he can be made to run."},
]
