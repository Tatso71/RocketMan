extends RefCounted
## Proposed chart layout and route distances in light-days.
## The first three indices retain their existing route simulation meanings.
const PLANETS := ["Ocra","Viridia","Nox","Cenere","Fulmen","Prismara","Concordia",
	"Ferrum","Brina","Pelagia","Vulcania","Duna","Nimbo","Ombra"]
const SUN := Vector2(448,570)
const STAR_NAME := "RMB 71"
# Coordinate locali rispetto alla stella, asse Y positivo verso l'alto.
const ANOMALIES := {"WH-01": Vector2i(-258,195), "WH-02": Vector2i(262,195)}

static func anomaly_position(id: String) -> Vector2:
	return SUN+Vector2(ANOMALIES[id])*Vector2(1,-1)

const CENTRES := [Vector2(448,425),Vector2(305,350),Vector2(190,270),
	Vector2(448,487),Vector2(565,270),Vector2(260,145),Vector2(640,145),
	Vector2(590,350),Vector2(715,270),Vector2(105,190),Vector2(325,190),
	Vector2(570,190),Vector2(785,205),Vector2(870,65)]

const TINT := [Color("ffad38"),Color("66ed91"),Color("75bfff"),Color("d6c6a9"),
	Color("6edba9"),Color("b0a7ff"),Color("a7dcff"),Color("aa876d"),
	Color("9fe4ff"),Color("f2c653"),Color("82bcff"),Color("a4ddff"),Color("819dd5"),Color("55476e")]
# Each edge is bidirectional. Distances beyond the original triangle are proposals.
const ROUTES := [
	[3,0,3],[0,1,3],[1,2,4],[0,7,4],[1,4,4],[7,4,4],
	[7,8,5],[2,9,5],[2,10,5],[4,10,5],[4,11,5],[8,11,4],
	[8,12,5],[10,5,5],[11,6,5],[12,6,6],[12,13,6]
]

static func distance(a: int, b: int) -> int:
	for edge in ROUTES:
		if (edge[0]==a and edge[1]==b) or (edge[0]==b and edge[1]==a):
			return edge[2]
	return 0
