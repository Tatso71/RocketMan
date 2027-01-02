extends RefCounted
const Gems = preload("res://arcade/gem_economy.gd")
## Hand-built expeditions. Coordinates below are (left, depth of floor)
## in metres. Caverns shapes the walls around these routes and habitats.
var rooms: Array[Rect2i] = []
var falls: Array[Rect2] = []
var pools: Array[Rect2] = []
var pool_kinds: Array[int] = []
var gas_zones: Array[Rect2] = []
var gas_kinds: Array[int] = []
var nests: Array[Dictionary] = []
var diamonds: Array[Vector2] = []
var colored_diamonds: Array[Dictionary] = []
var heart: Vector2
var roost: Vector2
var den: Vector2
var lake: Rect2i

func _init(planet: String) -> void:
	if planet=="Concordia":
		preload("res://arcade/concordia_mine.gd").layout(self)
		return
	if planet=="Vulcania":
		preload("res://arcade/vulcania_mine.gd").layout(self)
		return
	if planet=="Duna":
		preload("res://arcade/duna_mine.gd").layout(self)
		return
	if planet=="Fulmen":
		preload("res://arcade/fulmen_mine.gd").layout(self)
		return
	room(-8,4,11,3)
	room(-7,1,1,1)
	for x in [-42,-30,-16,11,25,39]:
		nests.append({"kind":"egg" if x==11 else "red","p":Vector2(x,.53),"hole":Vector2(x,.53)})
		nests.append({"kind":"violet","p":Vector2(x+2,2.4),"hole":Vector2(x+2,.65)})
	match planet:
		"Ocra", "Ferrum": _terraces()
		"Viridia": _roots()
		"Nox": _forest()
		"Abisso": _trench()
	# Both the cave outline and the pickups use the same trails.
	var trails := diamonds
	diamonds = []
	var start := -5.58
	for i in Gems.STARTER:
		diamonds.append(Vector2(start+i*.75,-2.8+.36*sin(i*1.1)))
	for c in trails:
		for i in Gems.TRAIL:
			# Retain the outer points of the arc, clear of the den warning.
			var phase := 4.*i/maxi(1,Gems.TRAIL-1)
			diamonds.append(c+Vector2(phase*.78-1.6,sin(phase*.76)*.46))

# Optional hole positions keep the openings on dry ledges and away from
# gem trails. The first patrol may already have moved away from its holes.
func room(x: int, depth: int, width: int, height: int, patrol := "", holes := {}) -> void:
	rooms.append(Rect2i(x,-depth,width,height))
	for i in patrol.length():
		var symbol := patrol[i]
		var kind: String = {"r":"red","g":"green","v":"violet","c":"coral","e":"electric"}[symbol]
		var at := Vector2(x+width*(i+.5)/patrol.length(),-depth)
		at.y += height-.65 if kind=="violet" else (.39 if kind=="green" else .53)
		nests.append({"kind":kind,"p":at,"hole":holes.get(i,at)})

func spring(x: int, depth: int, width: int, height: int, patrol := "") -> void:
	room(x,depth,width,height,patrol)
	falls.append(Rect2(x+width*.5-.7,-depth,1.4,height))

func mist(x: int, depth: int, width: int, kind := 1) -> void:
	gas_zones.append(Rect2(x+.1,-depth+.02,width-.2,2.7))
	gas_kinds.append(kind)

func basin(x: int, depth: int, width: int, kind: int, water := 1.8, patrol := "v") -> void:
	room(x,depth,width,ceili(water)+1,patrol)
	pools.append(Rect2(x,-depth,width,water))
	pool_kinds.append(kind)

func refuges(fly_x: int, fly_depth: int, foot_x: int, foot_depth: int, lake_x: int, lake_depth: int, extra_depth := 0) -> void:
	room(fly_x-6,fly_depth,13,3)
	roost = Vector2(fly_x+.5,-fly_depth+1.25)
	room(foot_x-3,foot_depth,7,3)
	den = Vector2(foot_x+.5,-foot_depth)
	# Dry approaches on both sides. A breakable shelf holds up the
	# freshwater pool within the closed basalt shell.
	lake = Rect2i(lake_x,-lake_depth-extra_depth,10,7+extra_depth)
	room(lake_x-6,lake_depth-5,5,3,"gv")
	room(lake_x+11,lake_depth-5,5,3,"vr")
	room(lake_x,lake_depth+extra_depth,10,1)
	room(lake_x,lake_depth-5,10,2)
	basin(lake_x+2,lake_depth-2+extra_depth,6,0,2.65+extra_depth,"")

func _terraces() -> void:
	heart = Vector2(6.5,-8.5)
	# Two stepped banks around the landing shaft, split by short seams.
	basin(-13,10,5,0,2.4,"")
	refuges(-21,14,24,11,12,29)
	basin(27,17,5,1,2.5)
	basin(-29,25,6,2,2.5)
	# A dry, optional encounter behind the breccia left of the first ladder.
	room(-16,4,7,3,"c")
	# Dry quartz terrace with a safe landing at either end.
	room(14,4,9,3)
	room(5,4,6,3,"gv",{0:Vector2(8,-3.61)})
	mist(5,4,4)
	room(-6,9,8,3,"vr",{0:Vector2(-4,-7.65)})
	mist(-6,9,4,2)
	spring(5,9,6,4)
	room(-20,8,6,3,"rg")
	mist(-18,8,4)
	room(-34,13,6,3,"ve")
	room(15,9,5,3,"gr",{0:Vector2(17,-8.61)})
	room(29,9,6,3,"vg")
	room(-17,20,7,3,"gv")
	mist(-16,20,4,2)
	room(4,17,8,3,"cg")
	mist(5,17,4)
	room(16,18,5,3,"vg")
	room(-7,23,7,3,"rv")
	room(32,23,8,3,"ge")
	room(-40,31,8,3,"vg")
	room(-10,36,9,3,"gr")
	room(30,36,8,3,"vr",{1:Vector2(36.5,-35.47)})
	room(-27,45,7,3,"rv")
	room(0,46,8,3,"gv")
	spring(-38,9,4,3)
	spring(-34,21,5,4)
	spring(0,29,5,3)
	spring(22,39,4,3)
	spring(-23,37,5,3)
	basin(-7,15,5,1)
	basin(12,12,5,2)
	basin(22,17,4,2)
	basin(-30,7,4,1)
	basin(-16,26,5,1)
	basin(-36,38,5,2)
	basin(1,36,4,2)
	basin(36,30,6,1)
	basin(14,39,5,1)
	basin(-14,43,5,2)
	basin(24,33,5,0)
	# Leave the step below the first violet nest clear.
	diamonds = [Vector2(8.25,-3.1),Vector2(-4,-7.3),Vector2(-17,-6),Vector2(17,-7),Vector2(-13,1.3),Vector2(11,1.5),Vector2(7,-15),Vector2(-4,-21.45),Vector2(34,-35)]

func _roots() -> void:
	# Two dry descents meet below the fern terrace. Keep the western
	# ladder clear of the spring and leave the eastern pool optional.
	heart = Vector2(-1.5,-18.5)
	basin(25,23,6,0,2.4,"")
	refuges(18,10,-20,19,12,35)
	room(-18,4,10,3)
	room(-17,10,3,7)
	room(-18,10,30,3)
	room(3,10,3,9)
	room(-13,19,3,10)
	room(-17,19,30,4)
	spring(-31,19,7,6)
	room(10,19,3,10)
	room(13,19,18,4,"r")
	room(23,23,2,7)
	room(-4,28,3,10)
	room(-24,28,27,4,"cr")
	room(2,30,3,6)
	room(4,30,3,3)
	room(29,30,3,12)
	room(28,30,2,3)
	room(-21,40,3,13)
	room(-24,40,23,5,"rv")
	diamonds = [Vector2(-12,-3),Vector2(-7,-9),Vector2(7,-18),
		Vector2(18,-18),Vector2(-8,-27),Vector2(-10,-39)]

func _forest() -> void:
	heart = Vector2(.5,-15.5)
	# Interlocking loops. The upper branches and waterfall alcoves
	# bypass the lower spore beds, even if a pool has been breached.
	basin(-12,14,5,0,2.2)
	refuges(23,20,-21,10,-29,36)
	room(-18,4,10,3,"g")
	room(-17,10,3,7,"v")
	room(-16,10,10,3,"rgv",{1:Vector2(-12.5,-9.61)})
	room(-7,10,3,6)
	room(-4,10,12,3,"gvg",{0:Vector2(-1,-9.61),2:Vector2(5.5,-9.61)})
	room(5,10,3,7)
	room(5,4,13,3,"cv")
	room(15,13,3,10,"v")
	room(6,15,13,3,"gr",{0:Vector2(10,-14.61)})
	room(6,15,3,6,"v")
	room(-19,20,3,10,"v")
	room(-18,20,16,3,"grvg")
	room(-4,20,3,10,"v")
	room(-3,22,12,3,"ggv")
	room(7,22,3,8)
	room(30,19,3,10,"v")
	room(22,10,12,3,"gev")
	room(32,24,3,8,"v")
	room(22,26,13,3,"cvg")
	room(14,32,12,3,"vg")
	room(14,32,3,9,"r")
	room(-12,31,9,3,"gv")
	room(-39,22,10,3,"gvg",{0:Vector2(-37.5,-21.61)})
	room(-39,16,3,10,"v")
	room(-42,37,5,3,"rg")
	room(-12,43,12,3,"gev")
	room(18,44,12,3,"gvg")
	for p in [Vector3i(-18,4,5),Vector3i(-15,10,6),Vector3i(0,10,6),Vector3i(9,4,7),
			Vector3i(8,15,6),Vector3i(-17,20,6),Vector3i(2,22,5),Vector3i(22,10,6),
			Vector3i(25,26,6),Vector3i(-12,31,6),Vector3i(-38,22,7),Vector3i(-10,43,7)]:
		mist(p.x,p.y,p.z)
	mist(-9,20,4,2)
	mist(18,32,6,2)
	mist(18,44,8,2)
	spring(-32,10,6,4)
	spring(0,16,5,4)
	spring(-25,22,5,4)
	spring(11,22,5,3)
	spring(-4,34,6,4)
	spring(28,38,6,4)
	spring(-29,43,6,4)
	basin(-38,5,5,1)
	basin(-26,15,5,1)
	basin(-14,26,5,2)
	basin(10,9,4,1)
	basin(25,15,4,1)
	basin(37,13,6,2)
	basin(7,28,5,1)
	basin(-42,29,5,1)
	basin(-17,38,5,1)
	basin(6,37,5,2)
	basin(35,34,6,1)
	basin(2,45,6,1)
	basin(34,44,6,2)
	basin(-46,16,5,0,2.5)
	diamonds = [Vector2(-14,-3),Vector2(9,-2),Vector2(3,-9),Vector2(-12,-19),Vector2(27,-8.5),Vector2(20,-31),Vector2(-35,-21),Vector2(-29,-43.85)]

func _trench() -> void:
	heart = Vector2(33.5,-13.5)
	# Flooded shafts alternate with dry bridges and breathing ledges.
	basin(-15,19,6,0,10.4)
	refuges(-27,23,14,15,22,41,4)
	basin(4,22,6,0,13.4)
	basin(22,21,6,0,12.5)
	basin(-40,35,6,0,18.3)
	basin(-18,40,6,0,13.2)
	basin(2,43,8,0,11.4)
	basin(37,32,6,0,17.4)
	# Dry shelves meet the top metre of each flooded shaft.
	room(-18,8,11,2)
	room(4,8,10,2)
	room(20,8,11,2)
	room(-42,16,12,2)
	room(-21,26,12,2)
	room(0,31,11,2)
	room(32,14,12,2)
	room(-7,15,3,11)
	room(-7,16,8,3,"rv")
	room(3,5,10,3,"vrv")
	room(-26,6,10,3,"rvv")
	room(-24,17,3,12,"v")
	room(-33,17,12,3,"gvr",{1:Vector2(-27,-15.65)})
	room(-32,12,3,7)
	room(-42,8,11,3,"vrc")
	room(15,7,14,3,"vgrv",{1:Vector2(19.5,-6.61),2:Vector2(21.5,-7.47)})
	room(35,11,8,3,"gv")
	room(13,25,3,9,"v")
	room(4,27,17,3,"vgrv")
	room(-15,24,13,3,"vev")
	room(-3,34,3,11,"v")
	room(-10,35,9,3,"vgc")
	room(-30,37,9,3,"gv")
	room(-29,45,11,3,"vgv")
	room(34,44,8,3,"ve")
	room(10,46,10,3,"vg")
	mist(5,5,6,2)
	mist(-24,6,5,2)
	mist(-30,17,6,2)
	mist(18,7,5,2)
	mist(-11,24,6,2)
	mist(12,27,5,2)
	mist(-9,35,5,2)
	mist(-27,45,6,2)
	spring(-46,14,4,4)
	spring(-20,14,4,4)
	spring(-8,21,4,4)
	spring(16,22,5,4)
	spring(29,13,4,4)
	spring(12,35,4,4)
	spring(-31,32,5,4)
	spring(-6,43,5,4)
	basin(-13,5,4,2,1.8,"")
	basin(-32,4,4,1)
	basin(-46,24,4,2)
	basin(-23,29,4,1)
	basin(-10,30,5,2)
	basin(1,10,2,2)
	basin(16,11,4,1)
	basin(29,20,3,2)
	basin(24,27,6,2)
	basin(17,31,5,2)
	basin(-12,46,4,1)
	basin(-45,41,6,2)
	diamonds = [Vector2(-20,-5.1),Vector2(7,-3.45),Vector2(23,-6),Vector2(-28,-15),Vector2(-10,-22.45),Vector2(16,-25.5),Vector2(-7,-34),Vector2(-24,-44)]
