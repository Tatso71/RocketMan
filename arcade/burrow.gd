extends RefCounted

# A cell is the unit square above and to the right of its key. Y points up.
const DIRT := 1
const STONE := 2
const CYAN := 3
const GREEN := 4
const CORE := 5
const COMPACT := 6
const BRECCIA := 7
const ROOTS := 8
const SPORES := 9
const LANDING_PAD := 10
const BLUE_CUBE := 11
# All four finishes have LANDING_PAD physics. A conduit owns one horizontal span.
enum Steel { PLATE = 12, GRILLE, PIPE_2, PIPE_3 }
const STEEL_WIDTH := {Steel.PLATE:1,Steel.GRILLE:1,Steel.PIPE_2:2,Steel.PIPE_3:3}
const Hazard = preload("res://arcade/hazard.gd")
const ElectricFungi = preload("res://arcade/electric_fungi.gd")
const Site = preload("res://arcade/sites.gd")
const Gems = preload("res://arcade/gem_economy.gd")
const ORES := {GREEN:"green",CYAN:"blue"}
const Caverns = preload("res://arcade/caverns.gd")
enum Tool { RAY, DASH, BOMB }
const LEFT := -48
const RIGHT := 48
const BOTTOM := -48
const CEILING := 8
const SHAFT := -6.5
const Mine = preload("res://arcade/fulmen_mine.gd")
const SIDE_LADDER_X := -11
const PRACTICE_LEFT := -14
const PRACTICE_RIGHT := 7
const PRACTICE_WALL := Vector2(-3.5,-6.48)
const PRACTICE_DIG_CELLS := [Vector2i(-4,-7),Vector2i(-4,-6)]
const PRACTICE_RUNG_CELLS := [Vector2i(-2,-7),Vector2i(-2,-6),Vector2i(-2,-5)]
const PRACTICE_LADDER := Vector2(-1.5,-5.5)
const PRACTICE_BLOB := Vector2(1.95,-3.47)
const PRACTICE_BRECCIA := Vector2(3.5,-3.45)
const PRACTICE_BLUE := Vector2(4.65,-3.55)
const PAD_BLOCKS_PER_SIDE := 3
const SITES := {"Concordia":"Bacino concorde","Vulcania":"Caldera tiepida","Duna":"Mare di dune","Fulmen":"Valle schermata","Viridia":"Foresta delle radici","Ocra":"Gallerie di Ocra","Ferrum":"Terrazze di ambra","Nox":"Foresta di micelio","Abisso":"Abissi d’ombra"}
const FREE_SITES := ["Ferrum","Nox","Viridia"]
const SEEDS := {"Concordia":8807,"Vulcania":8209,"Duna":7121,"Fulmen":6419,"Viridia":3467,"Ocra":71,"Ferrum":71,"Nox":1531,"Abisso":4803}

static func biome(destination: String) -> String:
	return "Ocra" if destination=="Ferrum" else destination
var marsh_grass: Dictionary[Vector2,bool] = {}
var plant_scales: Dictionary[Vector2,float] = {}
var wetland: Dictionary[Vector2,String] = {}
var silk_supports: Dictionary[Vector2i,bool] = {}
var silk_eggs: Dictionary[Vector2i,bool] = {}
var webs: Dictionary[Vector2i,Rect2i] = {}
var thermal_plates: Dictionary[Vector2i,int] = {} # Walking cell → phase offset in seconds.
var sand_jets: Dictionary[Vector2i,Vector3i] = {}
var planet: String
var practice_world := false
var expedition_world := false
const RUNG := 1.0/3
const Liquid = preload("res://arcade/liquid.gd")
var liquid: Liquid
var cells := {}
var steel := {} # Leftmost cell -> Steel
var wear := {}
var quartz_supports := {}
var plant_roots := {}
var living_rocks := {}
var vents := {}
var hazard_positions: Dictionary = {}
var flea_colors := {}
var worm_hearing := {} # Authored hearing radius in metres, keyed by spawn.
var roosts := {} # Perch position -> authored colony size and wing budget.

var darkness := 0
const WEATHER := {
	"Vulcania":{"label":"Tremori","default":preload("res://arcade/vulcania_mine.gd").WAVE_PERIOD,"minimum":11.},
	"Duna":{"label":"Tempeste","default":preload("res://arcade/duna_storm.gd").PERIOD,"minimum":7.},
	"Fulmen":{"label":"6 fulmini","default":preload("res://arcade/fulmen_storm.gd").PERIOD,"minimum":18.}
}
const MAX_INTERVAL := 60.
var event_interval := 0.
# The crystal roots are on the back wall. Excavating the foreground does not remove them.
var buds := {} # First open cell below the ceiling.

func bud_visible(cell: Vector2i) -> bool:
	return cells.has(cell+Vector2i.DOWN) and not cells.has(cell)

func bud_center(cell: Vector2i) -> Vector2:
	return Vector2(cell)+Vector2(.5,1.-Hazard.BUD_LENGTH)

var crystals := {} # Vector2i -> icon ID
var electric_caps: Array[Vector2] = []
# Contents never change the material read by the terrain renderer.
const Belt = preload("res://arcade/belt.gd")
const Blobs = preload("res://arcade/blobs.gd")
var hidden := {"pack":{}, "enemy":{}, "diamond":{}, "reward":{}}
var sticker_packs: Dictionary:
	get: return hidden.pack

func hidden_kind(cell: Vector2i) -> String:
	for kind in hidden:
		if hidden[kind].has(cell):
			return kind
	return ""

func conceal(cell: Vector2i, kind: String, value: Variant) -> bool:
	if not hidden.has(kind) or not can_conceal(cell):
		return false
	var existing := hidden_kind(cell)
	if existing!="" and existing!=kind:
		return false
	if kind=="pack" and value not in [1,2,3,4]:
		return false
	if kind=="diamond" and not Gems.TIERS.has(value):
		return false
	if kind=="enemy" and not Blobs.NAMES.has(value):
		return false
	if kind=="reward" and not Belt.RECIPES.has(value):
		return false
	hidden[kind][cell] = value
	return true

var gadget_positions := {}

func can_conceal(cell: Vector2i) -> bool:
	return cells.get(cell) in [DIRT,STONE,COMPACT,BRECCIA] and not rooted(cell) and not quartz_supports.has(cell)

const NATIVE_PET := {"Ocra":"luccivola","Viridia":"echofin","Ferrum":"mossback","Nox":"sporello"}
var creature_positions := {}
var fissure_positions: Array[Vector2] = []
var resisted := {}
var ladders := {}
var site: Site
## Elementi ambientali trasversali. Cascate pulisci-tuta, sacche di liquidi e bolle di gas.
## Le colate di lava sono invece incontri locali gestiti da Hazard.
var falls: Array[Rect2]
var fall_offsets: Array[Vector3] = []
var pools: Array[Rect2]
var pool_kinds: Array[int]
var gas_zones: Array[Rect2]
const GasPocket = preload("res://arcade/gas_pocket.gd")
var pockets: Array[GasPocket] = []
var gates: Array[Vector2i] = []

func roost(at: Vector2) -> Dictionary:
	return roosts.get(at,Hazard.Colony.DEFAULT_ROOST)

func set_roost(at: Vector2, count: int, wings: int) -> void:
	var settings := {"count":count,"wings":wings}
	if settings==Hazard.Colony.DEFAULT_ROOST:
		roosts.erase(at)
	else:
		roosts[at] = settings

func _init(seed_value := 71, destination := "Ocra", training := false, expedition := false) -> void:
	planet = destination
	if WEATHER.has(planet):
		event_interval = WEATHER[planet].default
	if planet=="Viridia":
		buds[Vector2i(-17,-2)] = true
	site = Site.new(planet)
	if planet=="Concordia":
		preload("res://arcade/concordia_mine.gd").build(self,seed_value)
		liquid = Liquid.new(cells,[],[])
		return
	if planet=="Vulcania":
		preload("res://arcade/vulcania_mine.gd").build(self,seed_value)
		pools = site.pools
		pool_kinds = site.pool_kinds
		liquid = Liquid.new(cells,pools,pool_kinds)
		return
	if planet=="Duna":
		preload("res://arcade/duna_mine.gd").build(self,seed_value)
		liquid = Liquid.new(cells,[],[])
		return
	practice_world = training and planet=="Ocra"
	expedition_world = expedition and planet=="Ocra"
	if not practice_world and not expedition_world:
		hazard_positions = Hazard.ENCOUNTERS[biome(planet)].duplicate(true)
		electric_caps = ElectricFungi.positions(planet)
	if practice_world:
		_setup_practice()
		return
	if expedition and planet=="Ocra":
		preload("res://arcade/ocra_expedition.gd").build(self)
		creature_positions.luccivola = Vector2(-16.5,-2.75)
		liquid = Liquid.new(cells,[],[])
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var seams := {}
	for x in range(LEFT, RIGHT):
		for y in range(BOTTOM, 0):
			var roll := rng.randf()
			var block := DIRT
			# Preserve soft seams and the original breaks in the hard strata.
			# Their geometry stays fixed when gem prices or quotas change.
			if roll < .17:
				seams[Vector2i(x,y)] = true
			elif roll < 0.41 - y * 0.009:
				block = STONE
			if y == -1:
				block = DIRT
			if x == LEFT or x == RIGHT - 1 or y == BOTTOM:
				block = CORE
			cells[Vector2i(x, y)] = block
	falls = site.falls
	pools = site.pools
	pool_kinds = site.pool_kinds
	gas_zones = site.gas_zones
	for area in gas_zones:
		pockets.append(GasPocket.new(area))
	var caves := Caverns.new(site,planet,cells)
	for c in caves.space:
		cells.erase(c)
	for cell: Vector2i in [Vector2i(3,-3),Vector2i(4,-4),Vector2i(-1,-5),Vector2i(0,-6),Vector2i(-10,-5),Vector2i(-8,-10),Vector2i(9,-10),Vector2i(4,-7)]:
		if cells.has(cell):
			cells[cell] = CYAN
	if cells.has(Vector2i(3,-4)):
		cells[Vector2i(3,-4)] = GREEN
	_strata(seed_value,seams)
	if site.lake.has_area():
		_enclose_lake()
	for vault: Rect2i in ElectricFungi.VAULTS[biome(planet)]:
		_electric_vault(vault)
	# Fulmen's steel deck spans the whole valley, with one access ladder.
	if planet=="Fulmen":
		Mine.build(self)
	else:
		for x in range(floori(SHAFT)-PAD_BLOCKS_PER_SIDE,floori(SHAFT)+PAD_BLOCKS_PER_SIDE+1):
			cells[Vector2i(x,-1)] = LANDING_PAD
	# Reserve a green vein on the approach to the forest roost within the quota.
	if planet=="Nox" and cells.get(Vector2i(23,-12)) in [DIRT,STONE]:
		cells[Vector2i(23,-12)] = GREEN
	_place_veins(rng,seams)
	var volumes := pools.duplicate()
	var kinds := pool_kinds.duplicate()
	for c: Vector2i in caves.submerged:
		var pool: int = caves.submerged[c]
		volumes.append(Rect2(Vector2(c),Vector2(1.,minf(1.,pools[pool].end.y-c.y))))
		kinds.append(pool_kinds[pool])
	liquid = Liquid.new(cells,volumes,kinds)
	fall_offsets.resize(falls.size())
	_update_falls()
	match NATIVE_PET.get(planet,""):
		"luccivola": creature_positions.luccivola = site.roost
		"echofin": creature_positions.echofin = pools[1].get_center()
		"mossback","sporello": creature_positions[NATIVE_PET[planet]] = site.den+Vector2(0,.328)

func steel_origin(cell: Vector2i) -> Vector2i:
	for offset in 3:
		var origin := cell-Vector2i(offset,0)
		if steel.has(origin) and STEEL_WIDTH[steel[origin]]>offset:
			return origin
	return cell

func clear_steel(cell: Vector2i) -> void:
	# Cutting a conduit leaves solid plates on the unedited cells.
	var origin := steel_origin(cell)
	if not steel.has(origin):
		return
	var width: int = STEEL_WIDTH[steel[origin]]
	steel.erase(origin)
	for dx in width:
		var c := origin+Vector2i(dx,0)
		if c!=cell:
			steel[c] = Steel.PLATE

func _setup_practice() -> void:
	falls = []
	pools = []
	pool_kinds = []
	gas_zones = []
	site.nests.clear()
	site.diamonds.clear()
	site.lake = Rect2i(-200,-200,0,0)
	site.heart = Vector2(4.82,-2.74)
	for x in range(PRACTICE_LEFT,PRACTICE_RIGHT+1):
		for y in range(-9,0):
			cells[Vector2i(x,y)] = CORE if y==-9 else DIRT
	for edge in [PRACTICE_LEFT,PRACTICE_RIGHT]:
		for y in range(-8,CEILING):
			cells[Vector2i(edge,y)] = CORE
	for x in range(floori(SHAFT)-PAD_BLOCKS_PER_SIDE,floori(SHAFT)+PAD_BLOCKS_PER_SIDE+1):
		cells[Vector2i(x,-1)] = LANDING_PAD
	_cut_practice_gallery()
	liquid = Liquid.new(cells,[],[])

func _cut_practice_gallery() -> void:
	# The lower landing gallery leads to a higher gallery through a vertical shaft.
	var air := {}
	for y in range(-7,0):
		air[Vector2i(SIDE_LADDER_X,y)] = true
	for x in range(SIDE_LADDER_X,-4):
		for y in range(-7,-4):
			air[Vector2i(x,y)] = true
	for x in [-3,-2]:
		for y in range(-7,-4):
			air[Vector2i(x,y)] = true
	for y in range(-7,-1):
		air[Vector2i(-2,y)] = true
	for x in range(-1,6):
		for y in range(-4,-1):
			air[Vector2i(x,y)] = true
	# Protect the perimeter of the route from vertical shortcuts.
	for cell: Vector2i in air:
		for direction: Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var neighbor := cell+direction
			if not air.has(neighbor) and cells.has(neighbor) and cells[neighbor]!=LANDING_PAD:
				cells[neighbor] = CORE
	for cell: Vector2i in air:
		cells.erase(cell)
	for cell: Vector2i in PRACTICE_DIG_CELLS:
		cells[cell] = DIRT
	for y in range(-4,-1):
		cells[Vector2i(3,y)] = BRECCIA
	for point in [Vector2(-9.5,-6.55),Vector2(-8.6,-6.55),
			Vector2(-7.6,-6.55),Vector2(-6.6,-6.55),
			Vector2(2.6,-3.65),Vector2(4.22,-3.62),PRACTICE_BLUE,
			Vector2(5.2,-3.63),Vector2(5.5,-3.03)]:
		site.diamonds.append(point)

# Cut before distributing ore. A low opening on either side keeps the
# floor walkable, with basalt above the live barriers and a central refuge.
func _electric_vault(room: Rect2i) -> void:
	for x in range(room.position.x-1,room.end.x+1):
		for y in range(room.position.y-1,room.end.y+1):
			var c := Vector2i(x,y)
			var height: int = ElectricFungi.VAULT_PROFILE[room.size.x][x-room.position.x+1]
			if y>=room.position.y and y<room.position.y+height:
				cells.erase(c)
			else:
				cells[c] = CORE

func _place_veins(rng: RandomNumberGenerator, seams: Dictionary) -> void:
	# Count ordinary underground cells only after the caves, gates and
	# special materials have been cut. Hand-placed veins share this budget.
	var eligible := 0
	var fixed := {CYAN:0,GREEN:0}
	var available: Array[Vector2i] = []
	for c: Vector2i in cells:
		if c.y>=-1 or site.lake.has_point(c):
			continue
		var block: int = cells[c]
		if fixed.has(block):
			fixed[block] += 1
		elif block!=DIRT and block!=STONE:
			continue
		elif seams.has(c):
			available.append(c)
		eligible += 1
	for block in ORES:
		var quota := Gems.veins(ORES[block],eligible)
		assert(quota>=fixed[block] and quota-fixed[block]<=available.size())
		for i in range(fixed[block],quota):
			# Draw without replacement using the planet seed, never the loot RNG.
			var pick := rng.randi_range(0,available.size()-1)
			cells[available[pick]] = block
			available[pick] = available.back()
			available.pop_back()

# A continuous shell stops digging around the two entrances. Both open
# above the waterline so a player can use the ray and climb back out.
func _enclose_lake() -> void:
	var lake := site.lake
	var shell := lake.grow(1)
	for x in range(shell.position.x,shell.end.x):
		for y in range(shell.position.y,shell.end.y):
			var cell := Vector2i(x,y)
			if not lake.has_point(cell):
				cells[cell] = CORE
			elif cells.has(cell):
				cells[cell] = DIRT
	for side in 2:
		var gate := Vector2i(shell.position.x if side==0 else lake.end.x,lake.end.y-2)
		gates.append(gate)
		var material := COMPACT if side==0 else ROOTS
		if planet=="Nox":
			material = SPORES
		elif planet=="Abisso":
			material = ROOTS if side==0 else COMPACT
		cells[gate] = material
		cells[gate+Vector2i.DOWN] = material

func open_gate(gate: Vector2i) -> Array[Vector2i]:
	var opened: Array[Vector2i] = []
	if gates.has(gate) and cells.get(gate) in [ROOTS,SPORES]:
		for cell: Vector2i in [gate,gate+Vector2i.DOWN]:
			cells.erase(cell)
			opened.append(cell)
		_update_falls()
		liquid.wake()
	return opened

# Break up the diggable rock without covering existing open tunnels.
func _strata(seed_value: int, seams: Dictionary) -> void:
	var strata := RandomNumberGenerator.new()
	strata.seed = seed_value+917
	for y in range(-9,BOTTOM+2,-5):
		for x in range(LEFT+3,RIGHT-5,8):
			var start := Vector2i(x+strata.randi_range(0,3),y-strata.randi_range(0,2))
			var material := BRECCIA
			if y<=-14 and strata.randf()<.58:
				material = COMPACT
			if y<=-19 and strata.randf()<.24:
				material = CORE
			for i in strata.randi_range(2,4):
				var c := start+Vector2i(i,0)
				if not seams.has(c) and cells.get(c) in [DIRT,STONE]:
					cells[c] = material
	# Two optional side passages demonstrate each tool near the landing site.
	for c: Vector2i in [Vector2i(-9,-4),Vector2i(-9,-3),Vector2i(11,-3),Vector2i(11,-4)]:
		if not seams.has(c) and cells.get(c) in [DIRT,STONE]:
			cells[c] = BRECCIA if c.x<0 else COMPACT

func _update_falls() -> void:
	for i in falls.size():
		var area := falls[i]
		var top := floori(area.end.y)
		var left := floori(area.position.x)
		var width := ceili(area.end.x)-left
		var stops := Vector3.ZERO
		var lowest := top
		for j in width:
			var y := top
			while y>BOTTOM+1 and not cells.has(Vector2i(left+j,y-1)):
				y -= 1
			stops[j] = y
			lowest = mini(lowest,y)
		if width==2:
			stops.z = stops.y
		fall_offsets[i] = stops-Vector3.ONE*lowest
		falls[i] = Rect2(area.position.x,lowest,area.size.x,top-lowest)

func wet(p: Vector2) -> bool:
	return liquid.sample(p)>=0

func shower(p: Vector2) -> bool:
	for i in falls.size():
		var fall := falls[i]
		if fall.has_point(p) and p.y>=fall.position.y+fall_offsets[i][floori(p.x)-floori(fall.position.x)]:
			return true
	return false

func cloud(p: Vector2) -> int:
	for i in pockets.size():
		if pockets[i].contains(p):
			return site.gas_kinds[i]
	return 0

func step_gas(dt: float) -> void:
	for pocket in pockets:
		pocket.step(dt)

func fixed_ladder(c: Vector2i) -> bool:
	return practice_world and c.x==SIDE_LADDER_X and c.y>=-7 and c.y<0

func rung(c: Vector2i) -> bool:
	return fixed_ladder(c) or ladders.has(c)

func ladder_cell(c: Vector2i) -> bool:
	return c.x>LEFT and c.x<RIGHT-1 and c.y<0 and c.y>BOTTOM and not cells.has(c)

func ladder_drop_entry(p: Vector2,feet: float,facing: float) -> Variant:
	var lip := Vector2i(floori(p.x),floori(feet-.035))
	if rung(lip):
		return null
	if not ladder_cell(lip):
		var side := 1 if facing>0. else -1
		var edge := float(lip.x+(1 if side>0 else 0))
		if absf(edge-p.x)>.58:
			return null
		lip.x += side
	if not ladder_cell(lip) or rung(lip):
		return null
	var top := lip
	while ladder_cell(top+Vector2i.DOWN):
		top += Vector2i.DOWN
	if top.y-lip.y>3 or not (ladder_cell(lip+Vector2i.UP) or rung(lip+Vector2i.UP)):
		return null
	return lip

func ladder_drop_plan(entry: Vector2i,limit: int) -> Array[Vector2i]:
	var cells_to_fill: Array[Vector2i] = []
	var cell := entry
	while ladder_cell(cell) and not rung(cell):
		cells_to_fill.push_front(cell)
		cell += Vector2i.UP
	if limit>0:
		cells_to_fill.resize(mini(cells_to_fill.size(),limit))
	return cells_to_fill

# Construction inside a gallery keeps the standard placement behavior.
func extend_ladder(p: Vector2, limit := 1, from_current_level := false) -> int:
	var c := Vector2i(p.floor())
	if practice_world and c.x==-2 and c.y>=-7 and c.y<=-5:
		var count := 0
		for rung_cell: Vector2i in PRACTICE_RUNG_CELLS:
			if ladder_cell(rung_cell) and not rung(rung_cell):
				ladders[rung_cell] = true
				count += 1
				if limit>0 and count>=limit:
					break
		return count

	if c.y>=0 and p.y<1.1:
		c.y = -1
	if not ladder_cell(c):
		return 0
	var bottom := c
	# Inside a gallery, start at the explorer's level. The separate drop
	# action builds from below when a ladder is lowered from a ledge.
	if from_current_level:
		while ladder_cell(bottom) and rung(bottom):
			bottom += Vector2i.DOWN
	if not from_current_level or not ladder_cell(bottom):
		bottom = c
		while ladder_cell(bottom+Vector2i.UP):
			bottom += Vector2i.UP
	var count := 0
	while ladder_cell(bottom) and (limit==0 or count<limit):
		if not rung(bottom):
			ladders[bottom] = true
			count += 1
		bottom += Vector2i.DOWN
	return count

func solid(p: Vector2) -> bool:
	return occupied(Vector2i(p.floor()))

func occupied(c: Vector2i) -> bool:
	return cells.has(c) or living_rocks.has(c)

func cube_obstacle(c: Vector2i) -> String:
	if Hazard.Welder.covers(self,c):
		return "Rotaia del Saldatore Pazzo"
	if c.x<=LEFT or c.x>=RIGHT-1 or c.y<=BOTTOM or c.y>=CEILING-1:
		return "Fuori mappa"
	if c.y>=0 and c.y<4 and absi(c.x-floori(SHAFT))<=PAD_BLOCKS_PER_SIDE:
		return "Spazio della nave"
	if rung(c):
		return "Scala"
	if occupied(c):
		return "Cella occupata"
	if gates.has(c) or gates.has(c-Vector2i.DOWN):
		return "Varco del lago"
	if liquid.water.has(c):
		return "Cella allagata"
	return ""

func place_cube(c: Vector2i) -> void:
	cells[c] = BLUE_CUBE
	_update_falls()
	liquid.wake()

func blocked(p: Vector2, half: Vector2) -> bool:
	if p.x - half.x < LEFT + 1 or p.x + half.x > RIGHT - 1 or p.y + half.y > CEILING:
		return true
	var lo := Vector2i((p - half + Vector2.ONE * 0.0001).floor())
	var hi := Vector2i((p + half - Vector2.ONE * 0.0001).floor())
	for x in range(lo.x, hi.x + 1):
		for y in range(lo.y, hi.y + 1):
			if occupied(Vector2i(x,y)):
				return true
	return false

# Fixed simulation steps are much shorter than a cell. Snap to the nearest
# clear position, including when a freshly dug passage is just one metre wide.
func slide(p: Vector2, delta: Vector2, half: Vector2) -> Vector2:
	if not blocked(p + delta, half):
		return p + delta
	var t := 0.0
	var step := 0.5
	for i in 12:
		if not blocked(p + delta * (t + step), half):
			t += step
		step *= 0.5
	return p + t * delta

func reach(p: Vector2, dir: Vector2, distance: float, target: Variant = null) -> float:
	# Visit each crossed cell at its entry face. A fixed stride can skip a
	# corner entirely, or put the end of the beam inside the next block.
	var cell := Vector2i(p.floor())
	var step := Vector2i(dir.sign())
	var dx := absf(1./dir.x) if step.x else INF
	var dy := absf(1./dir.y) if step.y else INF
	var x := absf((cell.x+int(step.x>0)-p.x)/dir.x) if step.x else INF
	var y := absf((cell.y+int(step.y>0)-p.y)/dir.y) if step.y else INF
	var d := 0.0
	while d < distance:
		if occupied(cell):
			# When checking exposure, the target rock itself is allowed.
			return distance if cell==target else d
		d = minf(x,y)
		if x==y and occupied(cell+Vector2i(step.x,0)) and occupied(cell+Vector2i(0,step.y)):
			# Two touching solid corners leave no opening for a diagonal.
			return minf(distance,d)
		if x==d:
			cell.x += step.x
			x += dx
		if y==d:
			cell.y += step.y
			y += dy
	return distance

func clear_path(a: Vector2, b: Vector2, target: Variant = null) -> bool:
	var distance := a.distance_to(b)
	return reach(a,a.direction_to(b),distance,target)>=distance

func rooted(cell: Vector2i) -> bool:
	if silk_supports.has(cell):
		return true
	for owner in plant_roots.get(cell,[]):
		if not owner.gone:
			return true
	return false

func required_hits(cell: Vector2i, tool: Tool, level: int) -> int:
	if rooted(cell) or cells[cell]==LANDING_PAD:
		return 0
	if quartz_supports.has(cell):
		return 0 if tool==Tool.DASH else 10
	var kind: int = cells[cell]
	if kind in [CORE,ROOTS,SPORES]:
		return 0
	if kind==BRECCIA:
		return 1 if tool==Tool.BOMB else 0
	if kind==COMPACT:
		return maxi(1,5-level) if tool==Tool.RAY and level>=2 else 0
	if kind==STONE:
		if tool==Tool.DASH:
			return 0
		return 2 if tool==Tool.RAY and level==1 else 1
	return 1

func _shielded(at: Vector2, cell: Vector2i, breaking: Dictionary) -> bool:
	var delta := Vector2(cell)+Vector2(.5,.5)-at
	var steps := ceili(delta.length()*10.)
	for i in steps:
		var sample := Vector2i((at+delta*(float(i)/steps)).floor())
		if sample==cell:
			break
		if cells.has(sample) and not breaking.has(sample):
			return true
	return false

func carve(at: Vector2, radius: float, forward := Vector2.ZERO, tool := Tool.BOMB, level := 1, source := Vector2.INF) -> Dictionary:
	resisted.clear()
	if tool==Tool.RAY and (forward==Vector2.ZERO or not source.is_finite()):
		return {}
	var targets := {}
	var breaking := {}
	var corner := Vector2i(at.floor())
	var n := ceili(radius + 1.0)
	for x in range(corner.x-n, corner.x+n+1):
		for y in range(corner.y-n, corner.y+n+1):
			var c := Vector2i(x,y)
			var kind: int = cells.get(c,0)
			if not kind:
				continue
			var offset := Vector2(c) + Vector2(0.5,0.5) - at
			if forward == Vector2.ZERO:
				if offset.length() > radius:
					continue
			else:
				# Sweep a broad corridor, leaving a flat traversable floor.
				var side := absf(offset.cross(forward))
				var along := offset.dot(forward)
				if along < -0.75 or along > radius or side > 1.04:
					continue
				if tool==Tool.RAY:
					# Keep the corridor wide, but only touch cells intersecting
					# the impact plane and exposed before this pulse broke anything.
					var half_span := .5*(absf(forward.x)+absf(forward.y))
					if along<=-half_span+.0001 or along>half_span+.0001:
						continue
					# A grazing shot may reach the face even when the centre is hidden.
					# Keep the centre test for neighbouring cells in the broad sweep.
					var probe := at+forward*.001
					var target := probe if Vector2i(probe.floor())==c else Vector2(c)+Vector2(.5,.5)
					if not clear_path(source,target,c):
						continue
			var hits := required_hits(c,tool,level)
			targets[c] = hits
			if hits>0 and wear.get(c,0)+1>=hits:
				breaking[c] = true
	# Evaluate occlusion against one snapshot, independent of iteration order.
	var removed := {}
	for c: Vector2i in targets:
		if tool!=Tool.RAY and _shielded(at,c,breaking):
			continue
		if breaking.has(c):
			removed[c] = cells[c]
		else:
			if targets[c]>0:
				wear[c] = wear.get(c,0)+1
			resisted[c] = cells[c]
	for c in removed:
		cells.erase(c)
		wear.erase(c)
		quartz_supports.erase(c)
	if not removed.is_empty():
		_update_falls()
		liquid.wake()
	return removed
