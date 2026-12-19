extends RefCounted
## Gems are physical pickups. Their blue-diamond equivalents pay for purchases and count towards goals.
## A gem worth twice as much is half as common in a blob of any species.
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
const WEIGHT_SCALE := 60 # Common multiple of the five diamond values.
static var weights := _weights()
static var total_weight: int = weights.values().reduce(func(a,b): return a+b,0)

static func amount(count: int) -> String:
	return "1 diamante blu" if count==1 else "%d diamanti blu"%count

static func missing(count: int) -> String:
	return ("Ti manca " if count==1 else "Ti mancano ")+amount(count)

static func _weights() -> Dictionary:
	var result := {}
	for kind in TIERS:
		var price: int = TIERS[kind].value
		assert(price>0 and WEIGHT_SCALE%price==0)
		result[kind] = WEIGHT_SCALE/price
	return result

static func roll(rng: RandomNumberGenerator) -> String:
	if rng.randf()>=BLOB_CHANCE:
		return ""
	var ticket := rng.randi_range(1,total_weight)
	for kind in weights:
		ticket -= weights[kind]
		if ticket<=0:
			return kind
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
		row.weight = weights[kind]
		row.chance = BLOB_CHANCE*row.weight/total_weight
		if row.has("pieces"):
			row.veins_per_100 = veins(kind,100)
		tiers.append(row)
	return {"tiers":tiers,"weight_sum":total_weight,"gem_chance":BLOB_CHANCE,
		"value_per_100_per_ore":VALUE_PER_100,"starter":STARTER,"trail":TRAIL}
