class_name EnemyStats
extends Resource
## One .tres file per enemy type (see res://data). Tweak them in the Inspector.

enum Style { MELEE, RANGED, BOSS }
enum Gear { NONE, BANNER, SHIELD, FLAIL, AXE, STAFF, HORNS }
enum Attack { SWING, SHOT, SWEEP, CHARGE, LEAP, FAN, RING }

@export var title := "BLADE" ## Translation key.
@export var style := Style.MELEE
@export var gear := Gear.NONE
@export var attacks: Array[Attack] = [Attack.SWING] ## Bosses pick between several.
@export var second_wind: Array[String] = [] ## Who a boss calls at half health.
@export var feeds_on_fear := false ## Dread makes this one braver.
@export var max_hp := 3
@export var speed := 135.0
@export var courage := 0.0 ## Added on top of the fuzzy result.
@export var presence := 1.0 ## How many friends this one counts as.
@export var reach := 74.0
@export var windup := 0.55
@export var recover := 0.7
@export var size := 1.0
@export var cloak := Color("4a4550")
@export var score := 100
