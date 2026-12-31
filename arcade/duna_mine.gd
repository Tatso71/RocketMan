extends RefCounted

# Y points up. The escape shaft starts in the floor of the polished gallery.
const SHAFTS := [Rect2i(-2,-4,1,4),Rect2i(2,-8,1,4),Rect2i(8,-13,1,5),Rect2i(14,-13,1,5),
		Rect2i(-12,-13,1,9),Rect2i(-33,-13,1,9),Rect2i(-29,-9,1,5),Rect2i(-20,-9,1,5),
	# East entrance, dry river and the three paths down to the quarry.
	Rect2i(33,-6,1,6),Rect2i(23,-13,1,7),Rect2i(39,-13,1,7),
	Rect2i(-30,-20,1,7),Rect2i(-15,-20,1,7),Rect2i(5,-20,1,7),
	Rect2i(20,-20,1,7),Rect2i(36,-20,1,7),
	Rect2i(-38,-26,1,6),Rect2i(-20,-26,1,6),Rect2i(-5,-26,1,6),
	Rect2i(12,-26,1,6),Rect2i(32,-26,1,6),
	Rect2i(-29,-32,1,6),Rect2i(-10,-32,1,6),Rect2i(8,-32,1,6),Rect2i(27,-32,1,6),
	Rect2i(-23,-39,1,7),Rect2i(1,-39,1,7),Rect2i(35,-39,1,7),
	Rect2i(-16,-45,1,6),Rect2i(15,-45,1,6)]

# Overlapping footprints form a single slab. Leave the recesses diggable.
const SLABS := [
	# First landing, left of the ladder. A stepped foot under the ledge.
	Rect2i(-8,-6,6,2), Rect2i(-7,-7,4,1), Rect2i(-7,-8,2,1),
	# West gallery: a single stone, pillar, arch and a hollow frame.
	Rect2i(-14,-5,1,1), Rect2i(-16,-9,1,5),
	Rect2i(-23,-5,6,1), Rect2i(-23,-9,2,4), Rect2i(-18,-8,1,3),
	Rect2i(-31,-5,6,1), Rect2i(-31,-10,6,1),
	Rect2i(-31,-9,1,4), Rect2i(-26,-9,1,4),
	# L and inverted steps beneath the return path.
	Rect2i(-29,-14,5,1), Rect2i(-29,-16,2,2),
	Rect2i(-21,-14,7,1), Rect2i(-20,-15,5,1),
	# Wind tunnel ceiling and floor, with a raised shoulder on the roof.
	Rect2i(3,-6,10,1), Rect2i(6,-5,6,1), Rect2i(8,-4,4,1),
	Rect2i(3,-9,10,1),
	# Lower gallery. A two-cell pocket between the two shoulders.
	Rect2i(5,-16,6,2), Rect2i(5,-14,2,1), Rect2i(9,-14,2,1),
]

# Floor depth, left edge, exclusive right edge, clear height.
const GALLERIES := [
	[6,19,43,3],[6,26,32,5],[13,19,42,3],[13,31,38,5],
	[20,-43,-24,4],[20,-38,-34,6],[20,-24,-10,2],[20,-10,10,4],
	[20,-8,-2,6],[20,10,27,3],[20,31,44,5],
	[26,-44,-16,3],[26,-34,-26,5],[26,-14,16,3],[26,-3,6,5],
	[26,21,39,3],[26,25,30,5],
	[32,-37,-16,4],[32,-16,-6,2],[32,-6,14,4],[32,19,43,4],[32,32,40,5],
	[39,-34,-11,4],[39,-27,-22,6],[39,-3,22,4],[39,4,12,6],[39,22,40,2],
	[45,-24,-6,4],[45,-6,7,3],[45,7,25,4],[45,-2,4,5]
]

const RIDGES := [
	Rect2i(26,-8,6,2),Rect2i(28,-9,3,1),Rect2i(22,-14,8,1),
	Rect2i(-24,-18,14,1),Rect2i(-24,-21,14,1),Rect2i(-19,-22,6,1),
	Rect2i(13,-22,10,2),Rect2i(15,-23,4,1),Rect2i(27,-22,3,8),
	Rect2i(-43,-28,9,2),Rect2i(-42,-30,4,2),Rect2i(-16,-28,2,6),
	Rect2i(16,-29,3,6),Rect2i(19,-26,2,2),Rect2i(32,-27,6,1),
	Rect2i(-16,-30,10,1),Rect2i(-16,-33,10,1),Rect2i(-9,-35,3,2),
	Rect2i(2,-34,6,2),Rect2i(21,-35,7,3),Rect2i(28,-33,7,1),
	Rect2i(-30,-41,10,2),Rect2i(-24,-43,3,2),Rect2i(22,-37,17,1),
	Rect2i(22,-40,17,1),Rect2i(24,-42,6,2),Rect2i(-12,-47,9,2),
	Rect2i(5,-46,8,1),Rect2i(8,-47,3,1)
]

static func layout(site) -> void:
	site.rooms.assign([Rect2i(-34,-4,39,3),Rect2i(-34,-13,24,3),
			Rect2i(-21,-9,3,4),Rect2i(-30,-9,4,4),
			Rect2i(1,-8,15,2),Rect2i(4,-13,15,4)])
	for row in GALLERIES:
		site.room(row[1],row[0],row[2]-row[1],row[3])
	site.heart = Vector2(41.5,-31.1)
	for cell in [Vector2i(-9,-4),Vector2i(-8,-4),Vector2i(-4,-4),Vector2i(1,-4),
			Vector2i(5,-8),Vector2i(7,-8),Vector2i(11,-8),Vector2i(13,-8),
			Vector2i(6,-13),Vector2i(10,-13),Vector2i(11,-13),Vector2i(12,-13)]:
		site.diamonds.append(Vector2(cell)+Vector2(.5,.8))

static func build(world, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	world.hazard_positions[world.Hazard.Worm.NAME] = [Vector2(1.5,-4.)]
	world.sand_jets[Vector2i(12,-8)] = Vector3i(0,10,2)
	world.sand_jets[Vector2i(11,-13)] = Vector3i(2,4,2)
	var cells: Dictionary = world.cells
	for x in range(world.LEFT,world.RIGHT):
		for y in range(world.BOTTOM,0):
			var cell := Vector2i(x,y)
			if y==world.BOTTOM or x==world.LEFT or x==world.RIGHT-1:
				cells[cell] = world.CORE
			elif y==-1 and absi(x-floori(world.SHAFT))<=world.PAD_BLOCKS_PER_SIDE:
				cells[cell] = world.LANDING_PAD
			elif y < -2 and rng.randf()<.07:
				cells[cell] = world.GREEN if rng.randf()<.22 else world.CYAN
			else:
				cells[cell] = world.STONE if y < -1 and rng.randf()<.23 else world.DIRT
	for room: Rect2i in world.site.rooms:
		for x in range(room.position.x,room.end.x):
			for y in range(room.position.y,room.end.y):
				cells.erase(Vector2i(x,y))
	for slab: Rect2i in SLABS+RIDGES:
		for x in range(slab.position.x,slab.end.x):
			for y in range(slab.position.y,slab.end.y):
				cells[Vector2i(x,y)] = world.CORE
	for shaft in SHAFTS:
		for y in range(shaft.position.y,shaft.end.y):
			var step := Vector2i(shaft.position.x,y)
			cells.erase(step)
			world.ladders[step] = true
