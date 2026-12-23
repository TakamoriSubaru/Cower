class_name FuzzyNerve
extends RefCounted
## Zero-order Sugeno fuzzy inference system that answers one question:
## "how brave does this enemy feel right now?"
##
## Inputs (all 0..1)
##   vigor    how healthy it is
##   company  how many friends are close by
##   dread    how frightening the player is to it
## Output
##   nerve    0 (terrified) .. 100 (furious)
##
## The object holds no per-enemy data, so every enemy shares a single instance
## (Flyweight pattern).

const INPUTS := ["vigor", "company", "dread"]
## Translation keys, see locale/text.csv.
const LABELS := {
	"vigor": ["V0", "V1", "V2"], # dying, wounded, healthy
	"company": ["C0", "C1", "C2"], # alone, a few, a crowd
	"dread": ["D0", "D1", "D2"], # calm, uneasy, horrified
}
## Triangular sets: [left foot, peak, right foot]. Outer feet go past 0..1 so
## that the extremes have full membership. Neighbours always sum to 1.
const SETS := [
	[-0.5, 0.0, 0.5],
	[0.0, 0.5, 1.0],
	[0.5, 1.0, 1.5],
]
## RULES[vigor][company][dread] -> nerve. 3 x 3 x 3 = 27 rules.
const RULES := [
	[ # dying
		[30.0, 15.0, 4.0],
		[44.0, 28.0, 12.0],
		[62.0, 44.0, 24.0],
	],
	[ # wounded
		[50.0, 33.0, 13.0],
		[62.0, 46.0, 26.0],
		[78.0, 60.0, 40.0],
	],
	[ # healthy
		[62.0, 46.0, 22.0],
		[72.0, 56.0, 36.0],
		[90.0, 72.0, 50.0],
	],
]


static func triangle(x: float, tri: Array) -> float:
	if x <= tri[0] or x >= tri[2]:
		return 0.0
	if x <= tri[1]:
		return (x - tri[0]) / (tri[1] - tri[0])
	return (tri[2] - x) / (tri[2] - tri[1])


## Degree of membership in the low, middle and high set.
static func fuzzify(x: float) -> Array[float]:
	x = clampf(x, 0.0, 1.0)
	return [triangle(x, SETS[0]), triangle(x, SETS[1]), triangle(x, SETS[2])]


func evaluate(vigor: float, company: float, dread: float) -> float:
	var v := fuzzify(vigor)
	var c := fuzzify(company)
	var d := fuzzify(dread)
	var weighted := 0.0
	var total := 0.0
	for i in 3:
		for j in 3:
			for k in 3:
				var strength := v[i] * c[j] * d[k] # AND = product
				weighted += strength * RULES[i][j][k]
				total += strength
	return weighted / total # weighted average defuzzification


## Every rule that fired, strongest first. Only used by the Mind View overlay.
func explain(vigor: float, company: float, dread: float) -> Array[Dictionary]:
	var v := fuzzify(vigor)
	var c := fuzzify(company)
	var d := fuzzify(dread)
	var fired: Array[Dictionary] = []
	for i in 3:
		for j in 3:
			for k in 3:
				var strength := v[i] * c[j] * d[k]
				if strength > 0.0:
					fired.append({
						"labels": [LABELS.vigor[i], LABELS.company[j], LABELS.dread[k]],
						"strength": strength,
						"nerve": RULES[i][j][k],
					})
	fired.sort_custom(func(a, b): return a.strength > b.strength)
	return fired
