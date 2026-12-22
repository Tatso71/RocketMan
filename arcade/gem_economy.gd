extends RefCounted
## Gems are physical pickups. Their blue-diamond equivalents pay for purchases and count towards goals.
## Gem colour probabilities depend on the planet, independently of blob species.
const TIERS := {
	"blue":{"name":"Diamante blu","rarity":"Comune","value":1,"pieces":3},
	"green":{"name":"Diamante verde","rarity":"Non comune","value":2,"pieces":4},
	"red":{"name":"Diamante rosso","rarity":"Raro","value":3},
	"violet":{"name":"Diamante viola","rarity":"Molto raro","value":4},
	"gold":{"name":"Diamante giallo","rarity":"Rarissimo","value":5},
}
const VALUE_PER_100 := 24 # Per mined colour, excluding loose diamonds and blobs.
const STARTER := 4
const TRAIL := 2
const BLOB_CHANCE := .5
# Conditional percentages when a family carries a gem (blue, green, red, violet, gold).
const PLANET_WEIGHTS := {
	"Cenere": [100,0,0,0,0],
	"Ocra": [90,10,0,0,0],
	"Viridia": [76,20,4,0,0],
	"Ferrum": [70,23,7,0,0],
	"Nox": [65,24,9,2,0],
	"Fulmen": [62,25,10,3,0],
	"Brina": [60,24,12,4,0],
	"Pelagia": [58,24,13,4,1],
	"Vulcania": [56,25,13,5,1],
	"Duna": [54,25,14,6,1],
	"Prismara": [52,25,14,7,2],
	"Nimbo": [50,25,15,8,2],
	"Concordia": [48,25,16,8,3],
	"Ombra": [46,25,17,9,3],
}

static func amount(count: int) -> String:
	return "1 diamante blu" if count==1 else "%d diamanti blu"%count

static func missing(count: int) -> String:
	return ("Ti manca " if count==1 else "Ti mancano ")+amount(count)

static func roll(rng: RandomNumberGenerator, planet: String) -> String:
	if rng.randf()>=BLOB_CHANCE:
		return ""
	var weights: Array = PLANET_WEIGHTS["Nox" if planet=="Abisso" else planet]
	var ticket := rng.randi_range(1,100)
	var colours := TIERS.keys()
	for i in weights.size():
		ticket -= weights[i]
		if ticket<=0:
			return colours[i]
	return ""

static func veins(kind: String, eligible: int) -> int:
	var tier: Dictionary = TIERS[kind]
	return roundi(eligible*VALUE_PER_100/(100.*tier.pieces*tier.value))

static func value(counts: Dictionary) -> int:
	var total := 0
	for kind in counts:
		total += counts[kind]*TIERS[kind].value
	return total

## Both offline guides read the actual draw and mining rules.
static func catalogue() -> Dictionary:
	var tiers := []
	for kind in TIERS:
		var row: Dictionary = TIERS[kind].duplicate()
		row.kind = kind
		row.weight = PLANET_WEIGHTS.Ocra[tiers.size()]
		row.chance = BLOB_CHANCE*row.weight/100.
		if row.has("pieces"):
			row.veins_per_100 = veins(kind,100)
		tiers.append(row)
	return {"tiers":tiers,"weight_sum":100,"gem_chance":BLOB_CHANCE,"planet_weights":PLANET_WEIGHTS,
		"value_per_100_per_ore":VALUE_PER_100,"starter":STARTER,"trail":TRAIL}
