extends RefCounted
## Stable save keys, editor swatches, contact effect and linear shader colours.
## Append new entries without reordering the numeric IDs used by generated pools.
## contact: 0 clean, 1 green, 2 pink. Higher priority wins when volumes mix.
const LAVA := 3
const TYPES := [
	{"id":"water","label":"Acqua","color":Color("3577c6"),"contact":0,"priority":0,
	"surface":Vector3(.02,.84,.83),"deep":Vector3(.015,.16,.41),"foam":Vector3(.71,1.,.98)},
	{"id":"green_acid","label":"Acido verde","color":Color("82bc42"),"contact":1,"priority":1,
	"surface":Vector3(.72,1.,.04),"deep":Vector3(.014,.31,.16),"foam":Vector3(1.,1.,.63)},
	{"id":"pink_acid","label":"Acido fucsia","color":Color("c13b91"),"contact":2,"priority":2,
	"surface":Vector3(1.,.21,.69),"deep":Vector3(.44,.015,.29),"foam":Vector3(1.,.76,.94)},
	{"id":"lava","label":"Lava","color":Color("e9611c"),"contact":0,"priority":3,
	"surface":Vector3(.96,.43,.045),"deep":Vector3(.48,.065,.016),"foam":Vector3(.99,.88,.34)}
]

static func index_of(id: String) -> int:
	for i in TYPES.size():
		if TYPES[i].id==id:
			return i
	return -1

static func mix_kind(a: int,b: int) -> int:
	return a if TYPES[a].priority>=TYPES[b].priority else b

static func contact(kind: int) -> int:
	return 0 if kind<0 else TYPES[kind].contact
