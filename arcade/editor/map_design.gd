extends RefCounted
## Local authored changes to the deterministic arcade terrain.
const Egg = preload("res://arcade/concordia/egg.gd")
const Trap = preload("res://arcade/concordia/trap.gd")
const Wetland = preload("res://arcade/duna_wetland.gd")
const DIRECTORY := "res://arcade/maps"
const DRAFT_DIRECTORY := "user://map-drafts"
const VERSION := 1
const Album = preload("res://arcade/encounter_album.gd")
const CRYSTAL := Album.CRYSTAL
const Belt = preload("res://arcade/belt.gd")
const Gems = preload("res://arcade/gem_economy.gd")
const Liquids = preload("res://arcade/liquid_catalog.gd")
const Fungi = preload("res://arcade/electric_fungi.gd")
const Lapilli = preload("res://arcade/lapilli.gd")
const Hazard = preload("res://arcade/hazard.gd")
const Blobs = preload("res://arcade/blobs.gd")
const Jet = preload("res://arcade/sand_jet.gd")
const PLAYABLE := ["Cenere","Ocra","Ferrum","Nox","Viridia","Fulmen","Duna","Vulcania","Concordia"]
# Abisso is the archived underwater layout, available only for editor trials.
static var WORLDS := PLAYABLE + ["Abisso"]

static func id_for(world) -> String:
	return "cenere" if world.practice_world else ("ocra" if world.expedition_world else world.planet.to_lower() if world.planet!="Ocra" else "ocra-sandbox")

static func path_for(world, directory := DIRECTORY) -> String:
	return directory+"/"+id_for(world)+".json"

static func read(world, directory := DIRECTORY) -> Dictionary:
	var file := path_for(world,directory)
	if not FileAccess.file_exists(file):
		return {}
	var json: Variant = JSON.parse_string(FileAccess.get_file_as_string(file))
	if not json is Dictionary or json.get("version")!=VERSION or json.get("world")!=id_for(world):
		push_error("Mappa non riconosciuta: "+file)
		return {}
	return json

static func cell_at(row: Array) -> Vector2i:
	return Vector2i(int(row[0]),int(row[1]))

static func within(world, cell: Vector2i) -> bool:
	var left: int = world.PRACTICE_LEFT if world.practice_world else world.LEFT
	var right: int = world.PRACTICE_RIGHT if world.practice_world else world.RIGHT-1
	var bottom: int = -9 if world.practice_world else world.BOTTOM
	return cell.x>=left and cell.x<=right and cell.y>=bottom and cell.y<world.CEILING

static func native_allowed(world, kind: String) -> bool:
	if world.practice_world:
		return false
	if kind==Hazard.LAVA:
		return true
	if kind in Hazard.OCRA:
		return world.expedition_world
	match world.planet:
		"Vulcania": return kind in [Hazard.Geode.NAME,Hazard.Bomber.NAME,Hazard.Jelly.NAME,Lapilli.NAME]
		"Duna": return kind in [Hazard.Worm.NAME,Hazard.Beetle.NAME,Hazard.Frog.NAME,Hazard.Flea.NAME] or kind in Hazard.Bloom.SIZES
		"Fulmen": return kind in [Hazard.BAT,Hazard.Armadillo.NAME,Hazard.Spore.NAME] or kind in Hazard.Welder.TYPES
		"Ferrum": return kind in [Hazard.RUMBLE,Hazard.QUARTZ]
		"Viridia": return kind in [Hazard.LIANA,Hazard.SEED,Hazard.MOTH]
		"Nox","Abisso": return kind in [Hazard.FUNGUS,Hazard.SPIKE,Hazard.QUARTZ] # Preserve the other sandbox palettes.
	return false

# The rail is attached to the background. Only its horizontal span needs clearance.
static func rail_errors(world, p: Vector2, protected := {}) -> Dictionary:
	var errors := {}
	var middle := Vector2i(p.floor())+Vector2i.UP
	if world.planet!="Fulmen" or p!=Vector2(middle)+Vector2(.5,1.):
		return {middle:"Posizione non valida"}
	for dx in range(-Hazard.Welder.RADIUS,Hazard.Welder.RADIUS+1):
		var cell := middle+Vector2i(dx,0)
		if not within(world,cell):
			errors[cell] = "Fuori mappa"
			continue
		var obstacle: String = world.cube_obstacle(cell)
		if protected.has(cell):
			errors[cell] = "Cella protetta"
		elif not obstacle.is_empty():
			errors[cell] = obstacle
		for bat: Vector2 in world.hazard_positions.get(Hazard.BAT,[]):
			if bat.y==p.y and absf(bat.x-p.x-dx)<=Hazard.Colony.half_width(world.roost(bat).count):
				errors[cell] = "Colonia di Pippilettrici"
	return errors

static func roost_site(world, origin: Vector2, count := Hazard.Colony.COUNT, replacing := false) -> bool:
	var roof := Vector2i(origin.floor())
	if world.planet!="Fulmen" or origin!=Vector2(roof)+Vector2(.5,0.):
		return false
	var half_width := Hazard.Colony.half_width(count)
	for at: Vector2 in world.hazard_positions.get(Hazard.BAT,[]):
		if replacing and at==origin:
			continue
		if at.y==origin.y and absf(at.x-origin.x)<=half_width+Hazard.Colony.half_width(world.roost(at).count):
			return false
	for dx in range(-half_width,half_width+1):
		var support := roof+Vector2i(dx,0)
		var below := support+Vector2i.UP
		if world.cells.get(support)!=world.LANDING_PAD or world.occupied(below) or world.rung(below) or Hazard.Welder.covers(world,below):
			return false
		if world.wet(Vector2(below)+Vector2(.5,.5)):
			return false
	return true

static func rumble_site(world, cell: Vector2i) -> bool:
	if world.planet!="Ferrum" or not world.cells.has(cell+Vector2i.UP):
		return false
	if world.cells.has(cell) and not world.can_conceal(cell):
		return false
	if world.hidden_kind(cell)!="" or world.rung(cell) or world.wet(Vector2(cell)+Vector2(.5,.5)):
		return false
	for n: Vector2i in Hazard.Vent.NORMALS:
		var vent: Array=world.vents.get(cell+n,[])
		if not vent.is_empty() and Hazard.Vent.NORMALS[vent[0]]==n:
			return false
	return not world.vents.has(cell) and not world.blocked(Vector2(cell)+Vector2(.5,1.98),Hazard.Rumble.HALF)

static func plate_fits(world,top: Vector2i) -> bool:
	var rock := top+Vector2i.UP
	if world.planet!="Vulcania" or not within(world,top) or rock.y<=world.BOTTOM:
		return false
	if world.cells.get(rock) not in [world.DIRT,world.STONE,world.CORE] or world.occupied(top) or world.rung(top):
		return false
	for kind in world.hazard_positions:
		for p: Vector2 in world.hazard_positions[kind]:
			if Vector2i(p.floor())==top:
				return false
	return true

static func apply(world, patch: Dictionary) -> void:
	if patch.is_empty():
		return
	for row in patch.get("terrain",[]):
		if not row is Array or row.size() not in [3,4]:
			continue
		var cell := cell_at(row)
		var material := int(row[2])
		if not within(world,cell) or material<0 or material>11:
			continue
		world.steel.erase(cell)
		if material==world.LANDING_PAD and row.size()==4 and typeof(row[3]) in [TYPE_INT,TYPE_FLOAT] and int(row[3]) in world.STEEL_WIDTH:
			world.steel[cell] = int(row[3])
		if material==0:
			world.cells.erase(cell)
		else:
			world.cells[cell] = material
		if material!=0:
			world.liquid.water.erase(cell)
			world.liquid.kinds.erase(cell)
	# Validate spans only after all cells have been restored, regardless of patch order.
	for anchor: Vector2i in world.steel.keys():
		for dx in range(1,world.STEEL_WIDTH[world.steel[anchor]]):
			var c := anchor+Vector2i(dx,0)
			if world.cells.get(c)!=world.LANDING_PAD or world.steel.has(c):
				world.steel.erase(anchor)
				break
	# Sparse overrides preserve finite volumes and explicit removals of generated pools.
	for row in patch.get("liquids",[]):
		if not row is Array or row.size()!=4 or not row[2] is String or typeof(row[3]) not in [TYPE_INT,TYPE_FLOAT]:
			continue
		var cell:=cell_at(row)
		if not within(world,cell):
			continue
		var kind:=Liquids.index_of(row[2])
		if row[2]=="" and row[3]==0:
			world.liquid.set_cell(cell,-1)
		elif kind>=0 and row[3]>0. and row[3]<=1.:
			world.liquid.set_cell(cell,kind,row[3])
	world.liquid.wake()
	if world.WEATHER.has(world.planet) and typeof(patch.get("event_interval")) in [TYPE_INT,TYPE_FLOAT]:
		world.event_interval = clampf(patch.event_interval,world.WEATHER[world.planet].minimum,world.MAX_INTERVAL)
	if typeof(patch.get("darkness")) in [TYPE_INT,TYPE_FLOAT]:
		world.darkness = clampi(int(patch.darkness),0,100)
	if world.planet=="Viridia" and patch.get("buds") is Array:
		world.buds.clear()
		for row in patch.buds:
			if row is Array and row.size()==2:
				var c := cell_at(row)
				if within(world,c) and world.bud_visible(c):
					world.buds[c] = true
	_load_flora(world,patch.get("wetland"),false)
	_load_flora(world,patch.get("marsh_grass"),true)
	if patch.get("crystals") is Array:
		world.crystals.clear()
		for row in patch.crystals:
			if row is Array and row.size()==3 and row[2]==CRYSTAL:
				var c := cell_at(row)
				if within(world,c) and not world.cells.has(c):
					world.crystals[c] = row[2]
	if patch.has("ladders"):
		world.ladders.clear()
		for row in patch.ladders:
			if row is Array and row.size()==2:
				var cell := cell_at(row)
				if within(world,cell) and world.ladder_cell(cell):
					world.ladders[cell] = true
	if patch.has("diamonds"):
		world.site.diamonds.clear()
		for row in patch.diamonds:
			if row is Array and row.size()==2:
				var p := Vector2(float(row[0]),float(row[1]))
				if within(world,Vector2i(p.floor())) and not world.cells.has(Vector2i(p.floor())):
					world.site.diamonds.append(p)
	if patch.has("colored_diamonds"):
		world.site.colored_diamonds.clear()
		for row in patch.colored_diamonds:
			if row is Array and row.size()==3 and Gems.TIERS.has(row[2]) and row[2]!="blue":
				var p := Vector2(float(row[0]),float(row[1]))
				if within(world,Vector2i(p.floor())) and not world.solid(p):
					world.site.colored_diamonds.append({"p":p,"kind":row[2]})
	if patch.has("nests") and not world.practice_world:
		world.site.nests.clear()
		for row in patch.nests:
			if row is Array and row.size()==6 and Blobs.HALF.has(row[0]):
				if row[0]=="thief" and world.site.nests.any(func(n): return n.kind=="thief"):
					continue
				var p := Vector2(float(row[1]),float(row[2]))
				var hole := Vector2(float(row[3]),float(row[4]))
				if within(world,Vector2i(p.floor())):
					world.site.nests.append({"kind":row[0],"p":p,"hole":hole,"respawn":row[0]!="thief" and bool(row[5])})
	if patch.get("creatures") is Array and not world.practice_world:
		world.creature_positions.clear()
		for row in patch.creatures:
			if row is Array and row.size()==3 and world.NATIVE_PET.get(world.planet)==row[0] and Album.PETS.has(row[0]):
				var at := Vector2(float(row[1]),float(row[2]))
				if within(world,Vector2i(at.floor())) and not world.solid(at):
					world.creature_positions[row[0]] = at
	if patch.get("hidden") is Array:
		for contents in world.hidden.values():
			contents.clear()
		for row in patch.hidden:
			if row is Array and row.size()==4 and row[2] is String and within(world,cell_at(row)):
				if row[2]=="pack" and not (row[3] is int or row[3] is float):
					continue
				world.conceal(cell_at(row),row[2],int(row[3]) if row[2]=="pack" else row[3])
	if patch.get("gadgets") is Array and not world.practice_world:
		world.gadget_positions.clear()
		for row in patch.gadgets:
			if row is Array and row.size()==3 and Belt.RECIPES.has(row[0]):
				var cell := Vector2i(int(row[1]),int(row[2]))
				if within(world,cell) and not world.cells.has(cell):
					world.gadget_positions[row[0]] = Vector2(cell)+Vector2(.5,.5)
	if patch.has("heart") and patch.heart is Array and patch.heart.size()==2:
		var p := Vector2(float(patch.heart[0]),float(patch.heart[1]))
		if within(world,Vector2i(p.floor())) and not world.solid(p):
			world.site.heart = p
	if patch.has("electric_caps") and world.planet==Fungi.HOME:
		world.electric_caps.clear()
		for row in patch.electric_caps:
			if row is Array and row.size()==2:
				var p := Vector2(float(row[0]),float(row[1]))
				if within(world,Vector2i(p.floor())):
					world.electric_caps.append(p)
	if patch.has("fissures") and not world.practice_world:
		world.fissure_positions.clear()
		for row in patch.fissures:
			if row is Array and row.size()==2:
				var p := Vector2(float(row[0]),float(row[1]))
				if within(world,Vector2i(p.floor())):
					world.fissure_positions.append(p)
	if world.planet=="Ferrum" and patch.has("cirripedi"):
		world.vents.clear()
		for row in patch.cirripedi:
			if not row is Array or row.size()!=7 or not row.all(func(n): return n is float or n is int):
				continue
			var cell:=Vector2i(int(row[0]),int(row[1]))
			var face:=int(row[2])
			if face not in range(4) or int(row[3]) not in range(3) or not within(world,cell):
				continue
			if not world.occupied(cell) and world.occupied(cell-Hazard.Vent.NORMALS[face]):
				world.vents[cell]=[face,int(row[3]),clampf(row[4],.1,60.),clampf(row[5],.1,60.),clampf(row[6],0.,60.)]
	if patch.has("hazards") and not world.practice_world:
		world.hazard_positions.clear()
		world.roosts.clear()
		world.flea_colors.clear()
		world.worm_hearing.clear()
		for row in patch.hazards:
			if row is Array and row.size()>=3 and row[0] is String and native_allowed(world,row[0]):
				var p := Vector2(float(row[1]),float(row[2]))
				if row[0]==Hazard.BAT:
					if row.size()!=5 or typeof(row[3]) not in [TYPE_INT,TYPE_FLOAT] or typeof(row[4]) not in [TYPE_INT,TYPE_FLOAT]:
						continue
					var count := int(row[3])
					if count!=row[3] or count not in [Hazard.Colony.SMALL,Hazard.Colony.COUNT] or not roost_site(world,p,count):
						continue
					var wings := int(row[4])
					if wings!=row[4] or wings<0 or wings>Hazard.Colony.wing_limit(count):
						continue
					world.set_roost(p,count,wings)
				elif row[0]==Hazard.Flea.NAME:
					if row.size()!=4 or row[3] not in Hazard.Flea.GEMS or world.blocked(p,Hazard.Flea.HALF):
						continue
					world.flea_colors[p] = Hazard.Flea.GEMS.find(row[3])
				elif row[0]==Hazard.Worm.NAME and row.size()==4:
					if typeof(row[3]) not in [TYPE_INT,TYPE_FLOAT] or row[3]<1 or row[3]>Hazard.Worm.MAX_HEARING or int(row[3])!=row[3]:
						continue
				elif row.size()!=3:
					continue
				if row[0]==Lapilli.NAME and (not Lapilli.fits(world,p) or world.hazard_positions.get(Lapilli.NAME,[]).has(p)):
					continue
				if row[0]==Hazard.Jelly.NAME and world.blocked(p,Hazard.Jelly.HALF):
					continue
				if row[0] in [Hazard.Geode.NAME,Hazard.Bomber.NAME] and not Hazard.Geode.fits(world,p):
					continue
				if row[0] in Hazard.Welder.TYPES and not rail_errors(world,p).is_empty():
					continue
				if row[0] in Hazard.Bloom.SIZES and not Hazard.Bloom.fits(world,p,Hazard.Bloom.SIZES[row[0]]):
					continue
				if row[0] in [Hazard.Armadillo.NAME,Hazard.Beetle.NAME,Hazard.Frog.NAME] and (world.solid(p+Vector2(0,.35)) or not world.solid(p-Vector2(0,.05))):
					continue
				if row[0]==Hazard.RUMBLE and not rumble_site(world,Vector2i(p.floor())):
					continue
				if row[0]==Hazard.Worm.NAME and not Hazard.Worm.can_burrow(world,Vector2i(p.floor())+Vector2i.UP):
					continue
				if row[0]==Hazard.SCORPION and world.cells.get(Vector2i(p.floor())+Vector2i.UP)!=world.STONE:
					continue
				if within(world,Vector2i(p.floor())):
					if not world.hazard_positions.has(row[0]):
						world.hazard_positions[row[0]] = []
					world.hazard_positions[row[0]].append(p)
					if row[0]==Hazard.Worm.NAME and row.size()==4 and row[3]!=Hazard.Worm.HEARING:
						world.worm_hearing[p] = int(row[3])
	if world.planet=="Duna" and patch.get("sand_jets") is Array:
		world.sand_jets.clear()
		for row in patch.sand_jets:
			if not row is Array or row.size()!=5 or not row.all(func(n): return typeof(n) in [TYPE_INT,TYPE_FLOAT] and n==int(n)):
				continue
			var anchor := cell_at(row)
			var settings := Vector3i(row[2],row[3],row[4])
			if settings.x<0 or settings.x>=Jet.DIRECTIONS.size() or settings.y<1 or settings.y>Jet.MAX_LENGTH or settings.z<1 or settings.z>Jet.MAX_WIDTH:
				continue
			if Jet.new(anchor,settings).valid(world):
				world.sand_jets[anchor] = settings
	if world.planet=="Vulcania" and patch.get("thermal_plates") is Array:
		world.thermal_plates.clear()
		for row in patch.thermal_plates:
			if not row is Array or row.size()!=3 or not row.all(func(n): return typeof(n) in [TYPE_INT,TYPE_FLOAT] and n==int(n)):
				continue
			var top := cell_at(row)
			if int(row[2]) in [0,4] and plate_fits(world,top):
				world.thermal_plates[top] = int(row[2])
	if world.planet=="Concordia":
		var eggs: Array = world.silk_eggs.keys()
		if patch.get("silk_eggs") is Array:
			eggs.clear()
			for row in patch.silk_eggs:
				if row is Array and row.size()==2 and row.all(func(n): return typeof(n) in [TYPE_INT,TYPE_FLOAT] and n==int(n)):
					eggs.append(cell_at(row))
		world.silk_eggs.clear()
		for c: Vector2i in eggs:
			if Egg.valid(world,c):
				world.silk_eggs[c] = true
		var sites: Array = world.webs.keys()
		if patch.get("webs") is Array:
			sites.clear()
			for row in patch.webs:
				if row is Array and row.size()==2 and row.all(func(n): return typeof(n) in [TYPE_INT,TYPE_FLOAT] and n==int(n)):
					sites.append(cell_at(row))
		world.webs.clear()
		for c: Vector2i in sites:
			Trap.place(world,c)
	# Editing explicit cells may alter waterfall lengths.
	world._update_falls()

static func build_patch(base, edited) -> Dictionary:
	var terrain: Array = []
	var keys: Dictionary = base.cells.duplicate()
	keys.merge(edited.cells)
	var ordered: Array = keys.keys()
	ordered.sort()
	for c: Vector2i in ordered:
		var material: int = edited.cells.get(c,0)
		if material!=base.cells.get(c,0) or (material==edited.LANDING_PAD and edited.steel.get(c)!=base.steel.get(c)):
			var row := [c.x,c.y,material]
			if edited.steel.has(c):
				row.append(edited.steel[c])
			terrain.append(row)
	var ladders: Array = []
	var ladder_keys: Array = edited.ladders.keys()
	ladder_keys.sort()
	for c: Vector2i in ladder_keys:
		ladders.append([c.x,c.y])
	var gems: Array = []
	for p: Vector2 in edited.site.diamonds:
		gems.append([p.x,p.y])
	var patch := {"version":VERSION,"world":id_for(base),"terrain":terrain}
	if edited.liquid.water!=base.liquid.water or edited.liquid.kinds!=base.liquid.kinds:
		var liquids: Array=[]
		var wet:Dictionary=base.liquid.water.duplicate()
		wet.merge(edited.liquid.water)
		var cells:Array=wet.keys()
		cells.sort()
		for c:Vector2i in cells:
			var kind:int=edited.liquid.kinds.get(c,-1)
			var amount:float=edited.liquid.water.get(c,0.)
			if kind!=base.liquid.kinds.get(c,-1) or amount!=base.liquid.water.get(c,0.):
				liquids.append([c.x,c.y,Liquids.TYPES[kind].id if kind>=0 else "",amount])
		if not liquids.is_empty():
			patch.liquids=liquids
	if not is_equal_approx(edited.event_interval,base.event_interval):
		patch.event_interval = edited.event_interval
	if edited.darkness!=base.darkness:
		patch.darkness = edited.darkness
	if edited.buds!=base.buds:
		patch.buds = []
		var buds: Array = edited.buds.keys()
		buds.sort()
		for c: Vector2i in buds:
			patch.buds.append([c.x,c.y])
	if edited.wetland!=base.wetland or edited.plant_scales!=base.plant_scales:
		patch.wetland = _save_flora(edited.wetland,false,edited.plant_scales)
	if edited.marsh_grass!=base.marsh_grass:
		patch.marsh_grass = _save_flora(edited.marsh_grass,true)
	if edited.crystals!=base.crystals:
		patch.crystals = []
		var positions: Array = edited.crystals.keys()
		positions.sort()
		for c: Vector2i in positions:
			patch.crystals.append([c.x,c.y,edited.crystals[c]])
	if edited.ladders!=base.ladders:
		patch["ladders"] = ladders
	if edited.site.diamonds!=base.site.diamonds:
		patch["diamonds"] = gems
	if edited.site.colored_diamonds!=base.site.colored_diamonds:
		var colors: Array = []
		for gem in edited.site.colored_diamonds:
			colors.append([gem.p.x,gem.p.y,gem.kind])
		patch["colored_diamonds"] = colors
	if edited.site.nests!=base.site.nests:
		var nests: Array = []
		for nest in edited.site.nests:
			nests.append([nest.kind,nest.p.x,nest.p.y,nest.hole.x,nest.hole.y,nest.get("respawn",true)])
		patch["nests"] = nests
	if edited.creature_positions!=base.creature_positions:
		patch["creatures"] = []
		for kind in edited.creature_positions:
			var at: Vector2 = edited.creature_positions[kind]
			patch.creatures.append([kind,at.x,at.y])
	if edited.hidden!=base.hidden:
		patch.hidden = []
		for kind in edited.hidden:
			var tiles: Array = edited.hidden[kind].keys()
			tiles.sort()
			for c in tiles:
				patch.hidden.append([c.x,c.y,kind,edited.hidden[kind][c]])
	if edited.gadget_positions!=base.gadget_positions:
		patch["gadgets"] = []
		for kind in Belt.RECIPES:
			if edited.gadget_positions.has(kind):
				var tile := Vector2i(edited.gadget_positions[kind].floor())
				patch.gadgets.append([kind,tile.x,tile.y])
	if edited.site.heart!=base.site.heart:
		patch["heart"] = [edited.site.heart.x,edited.site.heart.y]
	if edited.planet==Fungi.HOME and edited.electric_caps!=base.electric_caps:
		var caps: Array = []
		for p: Vector2 in edited.electric_caps:
			caps.append([p.x,p.y])
		patch["electric_caps"] = caps
	if edited.fissure_positions!=base.fissure_positions:
		var fissures: Array = []
		for p: Vector2 in edited.fissure_positions:
			fissures.append([p.x,p.y])
		patch["fissures"] = fissures
	if edited.sand_jets!=base.sand_jets:
		patch["sand_jets"] = []
		for anchor in edited.sand_jets:
			var settings: Vector3i = edited.sand_jets[anchor]
			patch.sand_jets.append([anchor.x,anchor.y,settings.x,settings.y,settings.z])
	if edited.vents!=base.vents:
		patch["cirripedi"]=[]
		for cell: Vector2i in edited.vents:
			patch.cirripedi.append([cell.x,cell.y]+edited.vents[cell])
	if edited.hazard_positions!=base.hazard_positions or edited.roosts!=base.roosts or edited.worm_hearing!=base.worm_hearing or edited.flea_colors!=base.flea_colors:
		var hazards: Array = []
		for kind in edited.hazard_positions:
			for p: Vector2 in edited.hazard_positions[kind]:
				var row := [kind,p.x,p.y]
				if kind==Hazard.BAT:
					var roost: Dictionary = edited.roost(p)
					row.append_array([roost.count,roost.wings])
				if kind==Hazard.Flea.NAME:
					row.append(Hazard.Flea.GEMS[edited.flea_colors.get(p,0)])
				if kind==Hazard.Worm.NAME and edited.worm_hearing.has(p):
					row.append(edited.worm_hearing[p])
				hazards.append(row)
		patch["hazards"] = hazards
	if edited.silk_eggs!=base.silk_eggs:
		var eggs: Array = edited.silk_eggs.keys()
		eggs.sort()
		patch["silk_eggs"] = eggs.map(func(c): return [c.x,c.y])
	if edited.webs!=base.webs:
		patch["webs"] = []
		var sites: Array = edited.webs.keys()
		sites.sort()
		for c: Vector2i in sites:
			patch.webs.append([c.x,c.y])
	if edited.thermal_plates!=base.thermal_plates:
		var tops: Array = edited.thermal_plates.keys()
		tops.sort()
		patch["thermal_plates"] = []
		for top: Vector2i in tops:
			patch.thermal_plates.append([top.x,top.y,edited.thermal_plates[top]])
	return patch

static func has_changes(patch: Dictionary) -> bool:
	return not patch.get("terrain",[]).is_empty() or patch.size()>3

static func save(world, patch: Dictionary, target_directory := DIRECTORY) -> Error:
	var directory := ProjectSettings.globalize_path(target_directory)
	var result := DirAccess.make_dir_recursive_absolute(directory)
	if result!=OK:
		return result
	var path := ProjectSettings.globalize_path(path_for(world,target_directory))
	var temporary := path+".tmp"
	var file := FileAccess.open(temporary,FileAccess.WRITE)
	if file==null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(patch,"\t",true,true)+"\n")
	file.close()
	return DirAccess.rename_absolute(temporary,path)

# Rows store the support column and optional horizontal offset from its centre.
static func _load_flora(world, rows, grass: bool) -> void:
	if not rows is Array:
		return
	var layer: Dictionary = world.marsh_grass if grass else world.wetland
	layer.clear()
	if not grass:
		world.plant_scales.clear()
	var size := 2 if grass else 3
	for row in rows:
		if not row is Array or row.size()<size or row.size()>size+(1 if grass else 2):
			continue
		if typeof(row[0]) not in [TYPE_INT,TYPE_FLOAT] or typeof(row[1]) not in [TYPE_INT,TYPE_FLOAT]:
			continue
		if not grass and row[2] not in Wetland.species(world) and not (row[2]==Wetland.DRIP and world.planet=="Duna"):
			continue
		var kind: String = Wetland.GRASS if grass else row[2]
		var cell := cell_at(row)
		if not within(world,cell) or not Wetland.supported(world,cell,kind):
			continue
		var at := Vector2(cell)+Vector2(.5,0)
		if row.size()>size and kind!=Wetland.DRIP:
			if typeof(row[size]) not in [TYPE_INT,TYPE_FLOAT]:
				continue
			at.x += row[size]
			if not at.is_finite() or floori(at.x)!=cell.x:
				continue
		if grass:
			layer[at] = true
		else:
			if row.size()==size+2 and kind!=Wetland.DRIP:
				if typeof(row[-1]) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(row[-1]):
					continue
				world.plant_scales[at] = clampf(row[-1],Wetland.MIN_SCALE,1.)
			layer[at] = kind

static func _save_flora(layer: Dictionary, grass: bool, scales := {}) -> Array:
	var rows := []
	var positions := layer.keys()
	positions.sort()
	for at: Vector2 in positions:
		var col := floori(at.x)
		var row := [col,int(at.y)]
		if not grass:
			row.append(layer[at])
		var offset := at.x-col-.5
		if offset!=0. or scales.has(at):
			row.append(offset)
		if scales.has(at):
			row.append(scales[at])
		rows.append(row)
	return rows
