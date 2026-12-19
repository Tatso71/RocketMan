extends RefCounted
## The story route on Ocra. Coordinates use metres with Y pointing upward.
const GOAL := 100
const ROOMS := [
	Rect2i(-35,-4,34,3), Rect2i(-22,-10,36,3),
	Rect2i(12,-16,23,3), Rect2i(-33,-23,66,3)
]
const SHAFTS := [
	Rect2i(-22,-10,1,7), Rect2i(12,-16,1,7), Rect2i(31,-23,1,8),
	Rect2i(-20,-29,1,7), Rect2i(11,-31,1,9), Rect2i(0,-40,1,18),
	Rect2i(-11,-4,1,4),Rect2i(-3,-4,1,4),
	Rect2i(-28,-39,1,8),Rect2i(20,-39,1,5),Rect2i(11,-44,1,10),
	Rect2i(-19,-41,1,10),Rect2i(-30,-12,1,9),Rect2i(24,-4,1,4),
	Rect2i(-20,-16,1,7),Rect2i(2,-16,1,7)
]
## Horizontal centre and depth of the floor, in metres.
const NEW_CAVES := [Vector2i(-40,40),Vector2i(40,40),Vector2i(10,45),
	Vector2i(-20,42),Vector2i(-30,13),Vector2i(24,5),Vector2i(-20,17),Vector2i(0,17)]
const NEW_PASSAGES := [Rect2i(-40,-39,13,2),Rect2i(20,-39,21,2)]
const POCKETS := [
	Rect2i(-44,-5,8,4), Rect2i(-43,-7,4,3),
	Rect2i(36,-17,8,5), Rect2i(40,-19,4,3),
	Rect2i(-28,-32,12,4), Rect2i(-27,-34,5,3),
	Rect2i(7,-35,14,5), Rect2i(16,-37,5,3),
	Rect2i(-7,-44,11,4), Rect2i(-6,-46,5,3)
]
const CONNECTORS := [Rect2i(-37,-5,3,3),Rect2i(34,-16,4,3)]
const POCKET_ORE := [
	Vector2i(-42,-8),Vector2i(-38,-6),Vector2i(38,-18),Vector2i(42,-20),
	Vector2i(-26,-35),Vector2i(-23,-35),Vector2i(-18,-33),
	Vector2i(9,-36),Vector2i(14,-36),Vector2i(19,-38),
	Vector2i(-5,-47),Vector2i(-2,-47),Vector2i(2,-45)
]
const BREACHES := [Vector2i(-12,-4),Vector2i(0,-10),Vector2i(24,-16),Vector2i(-10,-23)]
const ORE := [
	Vector2i(-31,-7),Vector2i(-27,-5),Vector2i(-18,-7),Vector2i(-8,-5),
	Vector2i(-12,-13),Vector2i(-15,-11),Vector2i(-7,-13),Vector2i(5,-11),
	Vector2i(16,-19),Vector2i(20,-17),Vector2i(28,-19),Vector2i(33,-17),
	Vector2i(-29,-24),Vector2i(-24,-26),Vector2i(-17,-24),Vector2i(-5,-24),
	Vector2i(1,-24),Vector2i(7,-26),Vector2i(15,-24),Vector2i(23,-24)
]
const ORE_COVERS := [Vector2i(-31,-5),Vector2i(-31,-6),Vector2i(-18,-5),Vector2i(-18,-6),
	Vector2i(-12,-11),Vector2i(-12,-12),Vector2i(-7,-11),Vector2i(-7,-12),
	Vector2i(16,-17),Vector2i(16,-18),Vector2i(28,-17),Vector2i(28,-18),
	Vector2i(-24,-24),Vector2i(-24,-25),Vector2i(7,-24),Vector2i(7,-25)]
const LOOSE_BLUE := [Vector2(-42.5,-38.65),Vector2(-40.5,-38.65),Vector2(-37.5,-38.65),
	Vector2(37.5,-38.65),Vector2(40.5,-38.65),Vector2(43.5,-38.65),
	Vector2(21.5,-3.65),Vector2(25.5,-3.65),Vector2(27.5,-3.65)]

static func build(w) -> void:
	w.falls.clear()
	w.pools.clear()
	w.pool_kinds.clear()
	w.gas_zones.clear()
	w.site.nests.clear()
	w.site.diamonds.clear()
	w.site.pools.clear()
	w.site.gas_zones.clear()
	w.site.lake = Rect2i(-200,-200,0,0)
	w.site.heart = Vector2(-30.5,-21.7)
	for x in range(w.LEFT,w.RIGHT):
		for y in range(w.BOTTOM,0):
			var kind: int = w.DIRT
			if x==w.LEFT or x==w.RIGHT-1 or y==w.BOTTOM:
				kind = w.CORE
			elif y!=-1 and posmod(x*31+y*17,13)<4:
				kind = w.STONE
			w.cells[Vector2i(x,y)] = kind
	var air := {}
	for rect: Rect2i in ROOMS+SHAFTS+POCKETS+CONNECTORS+NEW_PASSAGES:
		for x in range(rect.position.x,rect.end.x):
			for y in range(rect.position.y,rect.end.y):
				air[Vector2i(x,y)] = true
	# Different left and right slopes give each chamber a stepped, uneven outline.
	for i in NEW_CAVES.size():
		var cave: Vector2i = NEW_CAVES[i]
		var spans := [Vector2i(-4,4),Vector2i(-5,5),Vector2i(-4,3),Vector2i(-2,1)]
		if i%2:
			spans = [Vector2i(-3,4),Vector2i(-5,5),Vector2i(-3,5),Vector2i(0,3)]
		for row in (3 if cave.y==5 else 4):
			for x in range(cave.x+spans[row].x,cave.x+spans[row].y+1):
				var cell := Vector2i(x,-cave.y+1+row)
				if cell.y<0:
					air[cell] = true
	# A solid shell keeps the route dry and its return shafts accessible.
	for cell: Vector2i in air:
		for direction: Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var neighbor := cell+direction
			if not air.has(neighbor) and w.cells.has(neighbor):
				w.cells[neighbor] = w.CORE
	for cell: Vector2i in air:
		w.cells.erase(cell)
	for base: Vector2i in BREACHES:
		for y in range(3):
			w.cells[base+Vector2i(0,y)] = w.BRECCIA
	for cell: Vector2i in ORE_COVERS:
		w.cells[cell] = w.DIRT
	for cell: Vector2i in ORE+POCKET_ORE:
		w.cells[cell] = w.CYAN
	for p: Vector2 in LOOSE_BLUE:
		w.site.diamonds.append(p)
	for cave: Vector2i in NEW_CAVES:
		for offset in [-2,3]:
			w.cells[Vector2i(cave.x+offset,-cave.y)] = w.CYAN
		var spawn := Vector2(cave.x-1.5,-cave.y+1.5)
		w.site.nests.append({"kind":"red","p":spawn,"hole":spawn})
	for x in range(floori(w.SHAFT)-w.PAD_BLOCKS_PER_SIDE,floori(w.SHAFT)+w.PAD_BLOCKS_PER_SIDE+1):
		w.cells[Vector2i(x,-1)] = w.LANDING_PAD
	for spawn: Vector2 in [Vector2(-28,-3.47),Vector2(-6,-3.47),
			Vector2(-17,-9.47),Vector2(7,-9.47),Vector2(18,-15.47),
			Vector2(-24,-22.47),Vector2(3,-22.47),Vector2(23,-22.47)]:
		w.site.nests.append({"kind":"red","p":spawn,"hole":spawn})
