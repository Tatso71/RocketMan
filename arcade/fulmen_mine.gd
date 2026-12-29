extends RefCounted
## The two dry survey routes join at the central galleries and again above
## the bunker. Coordinates are in world metres, with Y pointing up.
const ENTRY := Vector2i(-2,-4)
const FIRST_SUIT := ENTRY+Vector2i.LEFT
const VIOLET := Vector2(FIRST_SUIT)+Vector2(-1.09,.75)
const BUNKER := Rect2i(-9,-48,14,5) # Outer shell, including its floor and roof.
const HATCH := Vector2i(-1,BUNKER.position.y+1)
const SECOND_SUIT := HATCH+Vector2i.LEFT
const JETPACK := Vector2(SECOND_SUIT)+Vector2(-.5,.5)
const RAILS := [Vector2(-11.5,-5),Vector2(2.5,-13),Vector2(-10.5,-37)]
const ROOSTS := [Vector2(-28.5,-13),Vector2(25.5,-29)]

# Left edge, depth of landing, width, height. Leave headroom for the return
# trip at every shaft, including when the jetpack stays in the bunker.
const GALLERIES := [
	Rect2i(-8,-4,17,3),
	Rect2i(-17,-8,14,3), Rect2i(0,-8,15,3),
	Rect2i(-26,-12,16,3), Rect2i(6,-12,17,3),
	Rect2i(-37,-16,18,3), Rect2i(-16,-16,38,3),
	Rect2i(-43,-20,15,3), Rect2i(-9,-20,19,3), Rect2i(14,-20,16,3),
	Rect2i(-36,-24,19,3), Rect2i(-4,-24,11,3), Rect2i(21,-24,20,3),
	Rect2i(-26,-28,36,3), Rect2i(31,-28,13,3),
	Rect2i(-19,-32,12,3), Rect2i(3,-32,34,3),
	Rect2i(-30,-36,18,3), Rect2i(-1,-36,26,3),
	Rect2i(-31,-40,40,3), Rect2i(-10,-43,14,2)
]
# Feet of the ladders. Short flights give both ascending and descending
# players a full crossing between two well-spaced storm fronts.
const FEET := [
	ENTRY,
	Vector2i(-7,-8), Vector2i(2,-8),
	Vector2i(-15,-12), Vector2i(11,-12),
	Vector2i(-23,-16), Vector2i(-12,-16), Vector2i(18,-16),
	Vector2i(-34,-20), Vector2i(-5,-20), Vector2i(6,-20), Vector2i(16,-20),
	Vector2i(-31,-24), Vector2i(0,-24), Vector2i(26,-24),
	Vector2i(-21,-28), Vector2i(4,-28), Vector2i(36,-28),
	Vector2i(-12,-32), Vector2i(8,-32), Vector2i(32,-32),
	Vector2i(-16,-36), Vector2i(6,-36), Vector2i(18,-36),
	Vector2i(-26,-40), Vector2i(1,-40), Vector2i(-4,-43), HATCH
]

static func layout(site) -> void:
	site.lake = Rect2i(-200,-200,0,0)
	site.heart = Vector2(10.5,3.55)
	site.rooms.assign(GALLERIES)
	# High vaults over the widest parts of the mine, between the upper landings.
	for arch: Rect2i in [Rect2i(-25,-10,7,3),Rect2i(16,-10,6,3),Rect2i(-7,-14,11,4),
			Rect2i(-42,-18,5,4),Rect2i(31,-22,9,4),Rect2i(-15,-26,9,4),
			Rect2i(14,-30,13,4),Rect2i(-27,-34,6,4),Rect2i(-10,-38,7,4)]:
		site.rooms.append(arch)
	site.colored_diamonds.append({"kind":"violet","p":VIOLET})
	# Breadcrumbs between ladders rather than on the electrified rungs.
	for ledge: Vector2i in [
		Vector2i(-6,-4),Vector2i(4,-4),
		Vector2i(-12,-8),Vector2i(7,-8),
		Vector2i(-20,-12),Vector2i(14,-12),
		Vector2i(-30,-16),Vector2i(-9,-16),Vector2i(11,-16),
		Vector2i(-40,-20),Vector2i(-3,-20),Vector2i(21,-20),
		Vector2i(-26,-24),Vector2i(2,-24),Vector2i(32,-24),
		Vector2i(-17,-28),Vector2i(-2,-28),Vector2i(40,-28),
		Vector2i(-14,-32),Vector2i(13,-32),Vector2i(26,-32),
		Vector2i(-22,-36),Vector2i(10,-36),
		Vector2i(-18,-40),Vector2i(-8,-40),Vector2i(-7,-43)
	]:
		for i in 3:
			site.diamonds.append(Vector2(ledge)+Vector2(i*.8-.3,.78+(.32 if i==1 else 0.)))
	for c: Vector2i in [Vector2i(-25,-12),Vector2i(21,-12),Vector2i(-42,-20),
			Vector2i(39,-24),Vector2i(-25,-28),Vector2i(23,-36),Vector2i(-29,-40)]:
		site.colored_diamonds.append({"kind":"green","p":Vector2(c)+Vector2(.5,.85)})

static func build(world) -> void:
	# Keep the sculpted roofs from Caverns, but level the walking surfaces.
	for room: Rect2i in GALLERIES:
		for x in range(room.position.x,room.end.x):
			var at := Vector2i(x,room.position.y)
			world.cells.erase(at)
			world.cells.erase(at+Vector2i.DOWN)
			if not world.cells.has(at+Vector2i.UP):
				world.cells[at+Vector2i.UP] = world.STONE
	_deck(world,world.LEFT,ENTRY.x,-1)
	_deck(world,ENTRY.x+1,world.RIGHT,-1)
	world.cells[FIRST_SUIT+Vector2i.UP] = world.LANDING_PAD
	world.cells[FIRST_SUIT+Vector2i(-1,-1)] = world.LANDING_PAD
	for rail: Vector2 in RAILS:
		var middle := floori(rail.x)
		_deck(world,middle-2,middle+3,int(rail.y))
		for x in range(middle-2,middle+3):
			world.cells.erase(Vector2i(x,int(rail.y)-1))
	for roost: Vector2 in ROOSTS:
		var half_width: int = world.Hazard.Colony.HALF_WIDTH
		var left := floori(roost.x)-half_width
		var end := floori(roost.x)+half_width+1
		_deck(world,left,end,int(roost.y))
		for x in range(left,end):
			world.cells.erase(Vector2i(x,int(roost.y)-1))
	for x in range(9,12):
		world.cells[Vector2i(x,2)] = world.LANDING_PAD
	# Traces of the survey station reappear as the two routes converge.
	for joint: Vector2i in [Vector2i(-4,-17),Vector2i(0,-29),Vector2i(12,-33),Vector2i(-3,-41)]:
		_deck(world,joint.x,joint.x+3,joint.y)
	_deck(world,BUNKER.position.x,BUNKER.end.x,BUNKER.position.y)
	_deck(world,BUNKER.position.x,HATCH.x,BUNKER.end.y-1)
	_deck(world,HATCH.x+1,BUNKER.end.x,BUNKER.end.y-1)
	for y in range(HATCH.y,BUNKER.end.y-1):
		for x in range(BUNKER.position.x,BUNKER.end.x):
			var cell := Vector2i(x,y)
			if x==BUNKER.position.x or x==BUNKER.end.x-1:
				world.cells[cell] = world.LANDING_PAD
				world.steel[cell] = world.Steel.GRILLE if y==HATCH.y+1 else world.Steel.PLATE
			else:
				world.cells.erase(cell)
	for foot: Vector2i in FEET:
		for y in range(foot.y,foot.y+height(foot)):
			var cell := Vector2i(foot.x,y)
			world.cells.erase(cell)
			world.ladders[cell] = true
	world.gadget_positions.jetpack = JETPACK

static func height(foot: Vector2i) -> int:
	return 3 if foot.y==BUNKER.end.y else 4

static func _deck(world, left: int, end: int, y: int) -> void:
	var column := left
	while column<end:
		var slot := posmod(column+12,15)
		var span := 3 if slot in [3,11] else (2 if slot in [0,7] else 1)
		span = mini(span,end-column)
		var finish = world.Steel.GRILLE if slot in [2,9,14] else world.Steel.PLATE
		world.steel[Vector2i(column,y)] = finish if span==1 else (world.Steel.PIPE_2 if span==2 else world.Steel.PIPE_3)
		for x in range(column,column+span):
			world.cells[Vector2i(x,y)] = world.LANDING_PAD
		column += span
