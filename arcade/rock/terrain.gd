extends Node3D
## Cutaway geology for the arcade scene. Each chunk has a single opaque
## surface. Shared nodes on the lattice keep the cracks watertight even
## when a new tunnel opens right on the boundary of two chunks.

const ElectricFungi = preload("res://arcade/electric_fungi.gd")
const Seams = preload("res://arcade/rock/fulmen_seams.gd")
var _seams: Seams
const CHUNK := 4
const Map = preload("res://arcade/burrow.gd")
const Facets = preload("res://arcade/vista/facets.gd")
const MASK_ORIGIN := Vector2i(2-Map.LEFT,2-Map.BOTTOM)
const CORNERS := [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.ONE, Vector2i.DOWN]
const EDGES := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

var vent_junctions := {}
var thermal_seams := {}
var _cells: Dictionary
var _cracked := {}

# Only rebuild a chunk when a stone enters or leaves the damaged state.
func sync_cracks(wear: Dictionary) -> void:
	if wear.is_empty() and _cracked.is_empty():
		return
	var chunks := {}
	for c: Vector2i in _cracked.keys():
		if not wear.has(c) or _cells.get(c)!=Map.STONE:
			_cracked.erase(c)
			chunks[c-Vector2i(posmod(c.x,CHUNK),posmod(c.y,CHUNK))] = true
	for c: Vector2i in wear:
		if _cells.get(c)==Map.STONE and not _cracked.has(c):
			_cracked[c] = -1 - (hash(c) & 1)
			chunks[c-Vector2i(posmod(c.x,CHUNK),posmod(c.y,CHUNK))] = true
	for chunk in chunks:
		_rebuild(chunk)

var _chunks: Dictionary[Vector2i, MeshInstance3D] = {}
var _material := ShaderMaterial.new()
var _mask := Image.create_empty(Map.RIGHT-Map.LEFT+4,Map.CEILING-Map.BOTTOM+4,false,Image.FORMAT_RGBA8)
var _texture: ImageTexture
var _rng := RandomNumberGenerator.new()
var _vertices := PackedVector3Array()
var _colors := PackedColorArray()
var _rock_data := PackedVector2Array()
var _cell_tags := PackedVector2Array()
var _pressure: Image
var _pressure_tex: ImageTexture
var _pushed := false
var _tremors := PackedVector3Array()
var _continuous_core := false
var _regions := {}
var _planet := "Ocra"
var _training := false
var _ochre := false
var _ferrum := false
var _spores := ShaderMaterial.new()
var _glows: Array[Vector3] = []
var _billboard := QuadMesh.new()


# Back-wall illumination follows the slow cap pulse, independent of bolt jitter.
var _emitters := PackedVector3Array()

func sync_lightning(network: ElectricFungi) -> void:
	_emitters.resize(16)
	var count := 0
	for i in network.caps.size():
		if not network.discharging(i):
			continue
		var p := network.caps[i]
		var age := network.circuit_at[i].age
		var envelope := smoothstep(0.,.09,age)*smoothstep(0.,.18,ElectricFungi.ON-age)
		var pulse := .76+.24*sin(age*TAU*1.6)
		_emitters[count] = Vector3(p.x,p.y,envelope*pulse)
		count += 1
		if count==_emitters.size():
			break
	_material.set_shader_parameter("live_count",count)
	if count>0:
		_material.set_shader_parameter("live_caps",_emitters)

# One texel per rock. Several worms can move through the same chunk.
func _sync_pressure(hazards: Array[Map.Hazard]) -> void:
	var active := false
	if _pushed:
		_pressure.fill(Color(0,0,0,0))
	for hazard in hazards:
		if hazard.gone or not hazard.worm:
			continue
		var worm := hazard.worm
		for c: Vector2i in worm.bumps:
			var pixel := c+MASK_ORIGIN
			var strength: float = worm.bumps[c]
			if strength>_pressure.get_pixelv(pixel).b:
				var n: Vector2 = worm.offsets[c]
				_pressure.set_pixelv(pixel,Color(n.x,n.y,strength,1.))
				active = true
	if active or _pushed:
		_pressure_tex.update(_pressure)
	_pushed = active

# Move only the face of the refuge. Its lattice edges stay attached to
# the surrounding rocks and the collision grid remains stationary.
func sync_tremors(hazards: Array[Map.Hazard]) -> void:
	if _planet=="Duna":
		_sync_pressure(hazards)
		return
	var count := 0
	_tremors.resize(16)
	for hazard in hazards:
		if count==_tremors.size():
			break
		if hazard.gone or hazard.kind!=Map.Hazard.SCORPION:
			continue
		var elapsed := Map.Hazard.STONE_TREMOR-hazard.stone_tremor
		var envelope := sin(PI*elapsed/Map.Hazard.STONE_TREMOR)
		var offset := .115*sin(TAU*8.*elapsed)*envelope
		if not hazard.hidden:
			offset = hazard.rock_motion()
		if is_zero_approx(offset):
			continue
		var cell := hazard.refuge if hazard.phase==Map.Hazard.Phase.BURROW else hazard.support
		_tremors[count] = Vector3(cell.x,cell.y,offset)
		count += 1
		if count==_tremors.size():
			break
	_material.set_shader_parameter("tremor_count",count)
	if count>0:
		_material.set_shader_parameter("stone_tremors",_tremors)

var _roots := {}
var _shell_roots := {}

func check_roots(changed: Array[Vector2i]) -> void:
	for cell in _shell_roots.keys():
		var owners: Array = _shell_roots[cell]
		for i in range(owners.size()-1,-1,-1):
			if owners[i].gone:
				owners.remove_at(i)
				changed.append(cell)
		if owners.is_empty():
			_shell_roots.erase(cell)
	for cell in _roots.keys():
		if _roots[cell].gone:
			_roots.erase(cell)
			changed.append(cell)

func setup(cells: Dictionary, planet := "Ocra",training := false, roots := {}, steel := {}) -> void:
	_roots.clear()
	_shell_roots.clear()
	for cell in roots:
		for plant in roots[cell]:
			if not plant.gone:
				if plant.bloom and cells.get(cell) in [Map.CORE,Map.LANDING_PAD,Map.ROOTS,Map.SPORES]:
					continue
				if plant.vent:
					if not _shell_roots.has(cell):
						_shell_roots[cell]=[]
					_shell_roots[cell].append(plant)
				else:
					_roots[cell] = plant
	_ochre = planet=="Ocra" and not training
	_ferrum = planet=="Ferrum"
	if _seams:
		_seams.queue_free()
		_seams = null
	if planet=="Fulmen":
		_seams = Seams.new()
		add_child(_seams)
	_planet = planet
	_training = training
	if planet not in ["Ocra","Ferrum","Duna","Vulcania","Concordia"]:
		_spores.shader = preload("res://arcade/rock/spores.gdshader")
		_spores.set_shader_parameter("nox",planet=="Abisso")
	_cells = cells
	_material.shader = preload("res://arcade/rock/sandstone.gdshader")
	_material.set_shader_parameter("map_origin", Vector2(MASK_ORIGIN))
	if planet=="Duna":
		_pressure = Image.create_empty(_mask.get_width(),_mask.get_height(),false,Image.FORMAT_RGBAF)
		_pressure_tex = ImageTexture.create_from_image(_pressure)
		_material.set_shader_parameter("worm_field",_pressure_tex)
		_material.set_shader_parameter("worm_shell",preload("res://arcade/duna_worm.png"))
		_material.set_shader_parameter("tremor_count",0)
	var finish_id := "Cenere" if training else planet
	_continuous_core = Slabs.FINISHES.has(finish_id)
	_material.set_shader_parameter("continuous_core",_continuous_core)
	if _continuous_core:
		_material.set_shader_parameter("slab_edge_light",finish_id in ["Ocra","Ferrum","Viridia","Fulmen","Nox","Concordia"])
		_regions = Slabs.regions(_cells,Map.CORE)
		var finish: Dictionary = Slabs.FINISHES[finish_id]
		for key in finish:
			_material.set_shader_parameter(key,finish[key])
	if planet=="Duna":
		_material.set_shader_parameter("duna",true)
		_material.set_shader_parameter("illustrated_wall",true)
		_material.set_shader_parameter("wall_art",preload("res://arcade/vista/duna_river.png"))
	elif planet=="Concordia":
		_material.set_shader_parameter("illustrated_wall",true)
		_material.set_shader_parameter("wall_art",preload("res://arcade/concordia/hollow.png"))
	elif planet=="Vulcania":
		_material.set_shader_parameter("illustrated_wall",true)
		_material.set_shader_parameter("wall_art",preload("res://arcade/rock/vulcania_wall.png"))
	elif _ferrum:
		_material.set_shader_parameter("ferrum",true)
		_material.set_shader_parameter("illustrated_wall",true)
		_material.set_shader_parameter("wall_art",preload("res://arcade/rock/ferrum_wall.png"))
	elif _ochre:
		_material.set_shader_parameter("ochre",true)
		_material.set_shader_parameter("wall_tint",Vector3(.64,.66,.69))
		_material.set_shader_parameter("wall_contrast",-.12)
		_material.set_shader_parameter("illustrated_wall",true)
		_material.set_shader_parameter("wall_art",preload("res://arcade/rock/ocra_wall.png"))
	elif planet=="Nox":
		_material.set_shader_parameter("illustrated_wall",true)
		_material.set_shader_parameter("wall_art",preload("res://arcade/rock/nox_wall.png"))
	elif planet=="Viridia":
		_material.set_shader_parameter("wall_tint",Vector3(.78,.89,.97))
		_material.set_shader_parameter("wall_contrast",.14)
		_material.set_shader_parameter("illustrated_wall",true)
		_material.set_shader_parameter("wall_art",preload("res://arcade/rock/viridia_roots.png"))
	_material.set_shader_parameter("concordia",planet=="Concordia")
	_material.set_shader_parameter("training",training)
	_material.set_shader_parameter("night",planet in ["Nox","Abisso"])
	_material.set_shader_parameter("nox",planet=="Abisso")
	_mask.fill(Color(0.,0.,0.,0.))
	for pos: Vector2i in _cells:
		_stamp(pos)
	for x in range(Map.LEFT, Map.RIGHT, CHUNK):
		for y in range(Map.BOTTOM, 0, CHUNK):
			_rebuild(Vector2i(x,y))
	if _texture == null:
		_texture = ImageTexture.create_from_image(_mask)
		_material.set_shader_parameter("deposits", _texture)
		_backdrop()
		_landing_pad(steel)
	else:
		_texture.update(_mask)


# Compare in the same coordinates as slab_field. A long slit can be closer
# than a neighbouring outlet even if its centre is farther away.
func _outlet_distance(delta: Vector2, horizontal: bool, width: float) -> float:
	if horizontal:
		delta.y *= 2./width
	else:
		delta.x *= 2./width
	return delta.length_squared()

# RG = mouth centre, B = horizontal flow, A = width in metres (zero if absent).
func set_sand_jets(jets: Array) -> void:
	var field := Image.create_empty(_mask.get_width(),_mask.get_height(),false,Image.FORMAT_RGBAF)
	field.fill(Color(0,0,0,0))
	for jet in jets:
		var base := Vector2i(jet.mouth.floor())
		var radius := ceili(.675*jet.width)
		var bounds := Vector2i(2,radius) if jet.axis.x else Vector2i(radius,2)
		for x in range(-bounds.x,bounds.x+1):
			for y in range(-bounds.y,bounds.y+1):
				var cell := base+Vector2i(x,y)
				var pixel := cell+MASK_ORIGIN
				if pixel.x>=field.get_width() or pixel.x<0 or pixel.y<0 or pixel.y>=field.get_height():
					continue
				var previous := field.get_pixelv(pixel)
				var center := Vector2(cell)+Vector2(.5,.5)
				var distance := _outlet_distance(center-jet.mouth,jet.axis.x!=0,jet.width)
				if previous.a==0. or distance<_outlet_distance(center-Vector2(previous.r,previous.g),previous.b>.5,previous.a):
					field.set_pixelv(pixel,Color(jet.mouth.x,jet.mouth.y,absf(jet.axis.x),jet.width))
	_material.set_shader_parameter("sand_sources",ImageTexture.create_from_image(field))

func refresh(changed: Array[Vector2i]) -> void:
	var dirty := {}
	if _continuous_core:
		for cell in changed:
			if _regions.has(cell)==(_cells.get(cell)==Map.CORE):
				continue
			var updated := Slabs.regions(_cells,Map.CORE)
			for p: Vector2i in updated:
				if updated[p]!=_regions.get(p):
					dirty[p-Vector2i(posmod(p.x,CHUNK),posmod(p.y,CHUNK))] = true
			_regions = updated
			break
	for pos in changed:
		_stamp(pos)
		if _cells.has(pos - Vector2i.DOWN):
			_stamp(pos - Vector2i.DOWN)
		# A shift in the silhouette can affect all four corner neighbours.
		for dx in [-1, 1]:
			for dy in [-1, 1]:
				var p := pos + Vector2i(dx, dy)
				if p.y < Map.CEILING:
					dirty[p - Vector2i(posmod(p.x, CHUNK), posmod(p.y, CHUNK))] = true
	_texture.update(_mask)
	for chunk: Vector2i in dirty:
		_rebuild(chunk)


func _stamp(pos: Vector2i) -> void:
	var kind: int = _cells.get(pos, 0)
	var blooms := kind > 0 and not _cells.has(pos + Vector2i.DOWN) and _garden(pos)
	_mask.set_pixelv(pos + MASK_ORIGIN, Color(float(kind > 0),float(kind == Map.CYAN),float(kind == Map.GREEN),float(blooms)))


func _garden(pos: Vector2i) -> bool:
	# Ocra, Ferrum and Nox use interactive plants managed by grass.gd.
	if _training or _planet!="Abisso":
		return false
	return _cells.get(pos) not in [Map.BLUE_CUBE,Map.LANDING_PAD] and posmod(pos.x+pos.y,4)==0


func _rebuild(origin: Vector2i) -> void:
	for x in range(origin.x, origin.x + CHUNK):
		for y in range(origin.y, origin.y + CHUNK):
			var pos := Vector2i(x, y)
			if _planet=="Vulcania":
				thermal_seams.erase(pos)
			if _seams and _cells.get(pos) in [null,Map.LANDING_PAD,Map.BLUE_CUBE]:
				_seams.update_cell(pos)
			if _cells.has(pos) and _cells[pos]!=Map.LANDING_PAD:
				_block(pos, _cells[pos])
	if not _chunks.has(origin):
		_chunks[origin] = _instance()
	_chunks[origin].mesh = _bake()
	if _planet not in ["Ocra","Ferrum","Duna","Vulcania","Concordia"]:
		# Glow belongs to its chunk so digging the floor removes it with the cap.
		var chunk := _chunks[origin]
		for old in chunk.get_children():
			old.queue_free()
		for cap in _glows:
			var glow := MeshInstance3D.new()
			glow.mesh = _billboard
			glow.material_override = _spores
			glow.position = cap
			glow.scale = Vector3.ONE*(3.25 if cap.y>0. else 2.15)
			glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			chunk.add_child(glow)
		_glows.clear()


func _instance() -> MeshInstance3D:
	var section := MeshInstance3D.new()
	section.material_override = _material
	add_child(section)
	return section


func _bake() -> ArrayMesh:
	if _vertices.is_empty():
		return null
	var channels := []
	channels.resize(Mesh.ARRAY_MAX)
	channels[Mesh.ARRAY_VERTEX] = _vertices
	channels[Mesh.ARRAY_COLOR] = _colors
	_rock_data.resize(_vertices.size())
	channels[Mesh.ARRAY_TEX_UV] = _rock_data
	_cell_tags.resize(_vertices.size())
	channels[Mesh.ARRAY_TEX_UV2] = _cell_tags
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, channels)
	_vertices = PackedVector3Array()
	_colors = PackedColorArray()
	_rock_data = PackedVector2Array()
	_cell_tags = PackedVector2Array()
	return mesh


func _tri(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	_vertices.push_back(a)
	_vertices.push_back(b)
	_vertices.push_back(c)
	_colors.push_back(color)
	_colors.push_back(color)
	_colors.push_back(color)


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	_tri(a,b,c,color)
	_tri(a,c,d,color)


func _junction(p: Vector2i, i: int, wall: bool, pts: PackedVector3Array) -> Vector3:
	# Keep the edge shared by the rock and the machined plates straight.
	if not wall and _square_corner(p):
		var corner := Vector3(p.x,p.y,.18)
		pts.append(corner)
		pts.append(corner)
		return corner
	# Split internal crossings into two triple points. The four stones
	# touching this junction all derive the same short diagonal from p.
	_rng.seed = hash(p)
	var dx := _rng.randf_range(-0.215, 0.215)
	var dy := _rng.randf_range(-0.22, 0.22)
	var shift := Vector3(_rng.randf_range(.075,.238), _rng.randf_range(.08,.205), 0.)
	if _rng.randf() > .5:
		shift.y *= -1.
	var point := Vector3(p.x+dx,p.y+dy,.18)
	if wall:
		point = Vector3(point.x*1.72,point.y*1.93,-4.12)
		shift *= 1.8
		# Save the broadest split of each patch while building the cave mesh.
		if _planet=="Vulcania" and i==0 and p.y<0:
			var at := Vector2(point.x,point.y)
			var patch := Vector2i((at/5.).floor())
			var offset := at-(Vector2(patch)+Vector2(.5,.5))*5.
			var half_gap := Vector2(shift.x,shift.y)
			if absf(offset.x)<1.17 and absf(offset.y)<1.14:
				var previous: Vector4 = vent_junctions.get(patch,Vector4.ZERO)
				if half_gap.length()>previous.z:
					vent_junctions[patch] = Vector4(at.x,at.y,half_gap.length(),half_gap.angle())
		if p.y == 0:
			point.y = 0.
			shift.y = 0.
	else:
		var sw := _cells.has(p - Vector2i.ONE)
		var se := _cells.has(p - Vector2i.DOWN)
		var nw := _cells.has(p - Vector2i.RIGHT)
		var ne := _cells.has(p)
		if not (sw and se and nw and ne):
			shift = Vector3.ZERO
			point.x = p.x + dx * (0.25 if sw != se or ne != nw else 1.67)
			point.y = p.y + dy * (0.24 if sw != nw or ne != se else 1.37)
	for direction in [-1,1]:
		var delta: Vector2i = CORNERS[(i+direction+4)%4] - CORNERS[i]
		pts.append(point + shift * signf(delta.x*shift.x + delta.y*shift.y))
	return point


func _square_corner(p: Vector2i) -> bool:
	if p.y in [-1,0] and absf(p.x-Map.SHAFT)<=Map.PAD_BLOCKS_PER_SIDE+.5:
		return true
	for offset: Vector2i in CORNERS:
		var kind = _cells.get(p-offset)
		if kind in [Map.BLUE_CUBE,Map.LANDING_PAD] or (_continuous_core and kind==Map.CORE):
			return true
	return false


func _landing_pad(steel: Dictionary) -> void:
	# One static mesh for both sides, independent of the ship's suspension
	# and the chunks that rebuild when the player excavates beneath it.
	var g := Facets.new()
	g.shade = .45
	var covered := preload("res://arcade/rock/fulmen_deck.gd").build(self,steel)
	for cell: Vector2i in _cells:
		if _cells[cell]!=Map.LANDING_PAD or covered.has(cell):
			continue
		g.origin = Vector3(cell.x+.5,cell.y+.5,0.)
		g.box(0,0,.26,1.,1.,.38,Color("584952"),.018)
		g.box(0,.41,.5,.998,.17,.22,Color("fff1d2"),.032)
		g.box(0,-.415,.49,.998,.14,.18,Color("bda593"),.026)
		g.box(0,-.008,.54,.976,.665,.245,Color("f1dcc0"),.086)
		for side in [-1.,1.]:
			var bolt := Vector3(side*.342,0,.663)
			g.tube(bolt,bolt+Vector3.BACK*.012,.056,.052,Color("847064"),8)
			g.tube(bolt+Vector3.BACK*.013,bolt+Vector3.BACK*.03,.039,.033,Color("fcebd3"),8)
	if not g.points.is_empty():
		var metal := ShaderMaterial.new()
		metal.shader = preload("res://arcade/rock/landing_pad.gdshader")
		g.finish(self,"Landing pad",metal)


func _backdrop() -> void:
	# Two-metre slabs behind the tunnels form a continuous, differently
	# scaled rock formation all the way down to the core.
	var columns := 8*ceili((Map.RIGHT+1.0)/(1.72*8.0))
	for strip in range(-columns,columns,8):
		for x in range(strip,strip+8):
			for y in range(floori(Map.BOTTOM/1.93)-1,0):
				_block(Vector2i(x,y), 0)
		var wall := _instance()
		wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wall.mesh = _bake()


func _cube(pos: Vector2i) -> void:
	# A square collision face with a cut gem rising above it. Keep the whole
	# block in its normal terrain chunk, including bridges above the surface.
	var center := Vector3(pos.x+.5,pos.y+.5,.25)
	var outline := [Vector2(-.39,-.5),Vector2(.39,-.5),Vector2(.5,-.39),Vector2(.5,.39),
		Vector2(.39,.5),Vector2(-.39,.5),Vector2(-.5,.39),Vector2(-.5,-.39)]
	var first := _vertices.size()
	var peak := center+Vector3(-.085,.1,.46)
	for i in 8:
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i+1)%8]
		var edge := center+Vector3(a.x,a.y,0)
		var next := center+Vector3(b.x,b.y,0)
		var facet := center+Vector3(a.x*.74,a.y*.74,.33)
		var other := center+Vector3(b.x*.74,b.y*.74,.33)
		_quad(edge,next,other,facet,Color("37e8ff"))
		_tri(facet,other,peak,Color("099aff") if i%2==0 else Color("35caff"))
	_rock_data.resize(_vertices.size())
	for i in range(first,_vertices.size()):
		_rock_data[i] = Vector2(Map.BLUE_CUBE,0.)


func _depth(p: Vector2) -> float:
	return smoothstep(5.5,23.,-p.y+sin(p.x*.56)*2.25)

func _bedrock(ochre: float, basalt: float, depth: float) -> Color:
	if _ferrum:
		return Color("8c3928").lerp(Color("ca623b"),ochre).lerp(Color("593f49"),depth*.65)
	var surface := Color("a13d34").lerp(Color("e8773d"),ochre)
	return surface.lerp(Color("57396b").lerp(Color("525499"),basalt),depth)

func _night_rock(tone: float) -> Color:
	if _planet=="Nox":
		return Color("322061").lerp(Color("8054c4"),tone)
	return Color("17204a").lerp(Color("473977" if _planet=="Abisso" else "285787"),tone)

func outcrop(g: Facets, mouth: Vector2) -> void:
	var stone := _bedrock(.45,0.,0.) if _planet in ["Ocra","Ferrum"] else _night_rock(.77)
	var side := 1. if sin(mouth.x*7.)>0. else -1.
	g.origin = Vector3(mouth.x,0,-3.96)
	g.orb(Vector3(.04*side,.31,0),Vector3(.81,mouth.y+.25,.54),stone,7)
	g.orb(Vector3(-.57*side,.11,.08),Vector3(.57,.48,.42),stone.darkened(.24),5)
	g.orb(Vector3(.64*side,.06,.12),Vector3(.36,.33,.32),stone.lightened(.07),6)

# Freshly chipped faces expose the same stone as the surrounding blocks.
func fissure_material(at: Vector2) -> ShaderMaterial:
	var edge := _bedrock(.56,.35,_depth(at)) if _planet in ["Ocra","Ferrum"] else _night_rock(.83)
	if _planet=="Viridia":
		edge = Color("31605a")
	var stone := ShaderMaterial.new()
	stone.shader = preload("res://arcade/rock/fissure.gdshader")
	stone.set_shader_parameter("bedrock",Vector3(edge.r,edge.g,edge.b))
	stone.set_shader_parameter("moss",_planet in ["Nox","Viridia"])
	stone.set_shader_parameter("basalt",_planet=="Abisso")
	return stone

# Follow the shared rock edge. The bevels occlude the root on either side.
func _root_seam(a: Vector3,b: Vector3,tint: Color) -> void:
	var axis := a.direction_to(b)
	var across := Vector3(-axis.y,axis.x,0)
	var start := a+Vector3.BACK*.22
	var end := b+Vector3.BACK*.22
	var mid := start.lerp(end,.48)+across*.009+Vector3.BACK*.04
	var left := mid+across*.032
	var right := mid-across*.032
	_tri(start,mid,right,tint.darkened(.32))
	_tri(right,mid,end,tint.darkened(.26))
	_tri(start,left,mid,tint.lightened(.18))
	_tri(mid,left,end,tint)
	_rootlet(mid,axis,across,tint)
	if absf(axis.x)>absf(axis.y):
		_rootlet(mid.lerp(end,.48),-axis,-across,tint.darkened(.1))

func _rootlet(base: Vector3,along: Vector3,inward: Vector3,tint: Color) -> void:
	# Vary the bend and branching point without changing the terrain RNG.
	var variation := sin(base.x*17.+base.y*11.)
	var drift := along*(1. if variation>0. else -1.)
	var bend := base+inward*.042+drift*.032
	bend.z = .77
	var elbow := bend+inward*.052-drift*.012
	var tip := elbow+inward*(.032+.014*variation)+drift*.047
	_quad(base-along*.014,base+along*.014,bend+along*.011,bend-along*.011,tint)
	_quad(bend-along*.011,bend+along*.011,elbow+along*.007,elbow-along*.007,tint)
	_tri(elbow-along*.007,elbow+along*.007,tip,tint)
	var fork := bend.lerp(elbow,.45+.35*variation)
	_tri(fork-inward*.009,fork+inward*.009,fork+drift*.046+inward*.019,tint.darkened(.12))

const Slabs = preload("res://arcade/rock/slab_tiles.gd")

func _slab(pos: Vector2i) -> void:
	# Keep the electrical network connected even across a single continuous face.
	if _seams:
		var junctions := PackedVector3Array()
		for i in 4:
			_junction(pos+CORNERS[i],i,false,junctions)
		_seams.update_cell(pos,junctions)
	var mask := Slabs.mask(_cells,pos,Map.CORE)
	var points := Slabs.outline(mask,pos,_cells)
	var origin := Vector3(pos.x,pos.y,.48)
	var center := origin+Vector3(.5,.5,0.)
	var start := _vertices.size()
	if points.size()==4:
		_quad(origin,origin+Vector3.RIGHT,origin+Vector3.RIGHT+Vector3.UP,origin+Vector3.UP,Color.WHITE)
	else:
		var last := points[-1]
		for point in points:
			_tri(center,origin+Vector3(last.x,last.y,0.),origin+Vector3(point.x,point.y,0.),Color.WHITE)
			last = point
	_rock_data.resize(_vertices.size())
	_cell_tags.resize(_vertices.size())
	var region: Rect2i = _regions[pos]
	var variation := float(posmod(hash(region.position),256))/255.
	for i in range(start,_vertices.size()):
		_rock_data[i] = Vector2(Map.CORE,mask)
		var v := _vertices[i]
		# Explicit cell coordinates avoid fract() wrapping at shared pixel centres.
		_colors[i] = Color(clampf(v.x-pos.x,0.,1.),clampf(v.y-pos.y,0.,1.),variation)
		_cell_tags[i] = Slabs.projection(region,Vector2(v.x,v.y))
	for side in 4:
		if mask & (1<<side):
			continue
		var direction: Vector2i = Slabs.SIDES[side]
		var adjacent = _cells.get(pos+direction)
		if adjacent in [Map.DIRT,Map.STONE,Map.COMPACT,Map.BRECCIA,Map.CYAN,Map.GREEN,Map.ROOTS,Map.SPORES]:
			_rock_joint(pos,direction,adjacent)

# Bake the join into the slab's chunk. refresh() also invalidates neighbour
# chunks, so mining the adjoining block restores the clean, walkable edge.
func _rock_joint(pos: Vector2i, direction: Vector2i, kind: int) -> void:
	var normal := Vector2(direction)
	var tangent := Vector2(absf(normal.y),absf(normal.x))
	var edge := Vector2(pos)+Vector2(.5,.5)+normal*.5
	var rng := RandomNumberGenerator.new()
	var adjacent := pos+direction
	var tint := _joint_tint(adjacent,kind)
	rng.seed = hash(Vector3i(pos.x,pos.y,direction.x+2*direction.y))
	# Keep both corners clear. A second join can meet this one at right angles.
	var depth := rng.randf_range(.07,.22)
	var previous := Vector3(edge.x-.5*tangent.x,edge.y-.5*tangent.y,.54)
	var outward := Vector3(normal.x,normal.y,0.)
	var last_anchor := previous+outward*.065+Vector3.BACK*.01
	for i in range(1,7):
		var t := (i+rng.randf_range(-.35,.35))/6. if i<6 else 1.
		var base := edge+tangent*(t-.5)
		var inset := depth*rng.randf_range(.15,1.)*sin(PI*t)
		var tip := base-normal*inset
		var point := Vector3(tip.x,tip.y,.54)
		var anchor := Vector3(base.x,base.y,.55)+outward*.065
		var shade := -outward*.023+Vector3.FORWARD*.012
		_quad(previous+shade,point+shade,point,previous,tint.darkened(.48))
		_tri(previous,point,anchor,tint.darkened(rng.randf_range(.03,.29)))
		_tri(previous,anchor,last_anchor,tint.darkened(.13))
		last_anchor = anchor
		previous = point
	var count := rng.randi_range(0,2) if direction.y!=0 else rng.randi_range(1,3)
	var start := rng.randf_range(.20,.42)
	for i in count:
		var t := start+i*.17
		var radius := rng.randf_range(.047,.14)
		var at := edge-normal*depth*.52+tangent*(t-.5)
		var center := Vector3(at.x,at.y,.69+i*.014)
		_joint_stone(center,radius,tint,rng)
		var drift := -normal*radius*1.09+tangent*rng.randf_range(-.064,.064)
		_joint_stone(center+Vector3(drift.x,drift.y,.08),radius*.39,tint.lightened(.08),rng)

func _ocra_tint(center: Vector2, kind: int, depth: float) -> Color:
	var body := Color("ee8637").lerp(Color("ac4730"),depth)
	if kind==Map.STONE:
		body = Color("bb5028").lerp(Color("793626"),depth)
	body *= .89 + .11*sin(center.y*2.7 + .7*sin(center.x*.95))
	return body

func _ferrum_stone(depth: float) -> Color:
	return Color("684347").lerp(Color("423945"),depth)

func _viridia_tint(kind: int, depth: float) -> Color:
	if kind==Map.STONE:
		return Color("3b7271")
	return Color("287657").lerp(Color("125263"),depth)

func _joint_tint(pos: Vector2i, kind: int) -> Color:
	if _training:
		if kind==Map.BRECCIA:
			return Color("a1816e")
		if kind==Map.STONE:
			return Slabs.ASH_HARD
		return Slabs.ASH_SOFT.lerp(Slabs.ASH_LIGHT,.5)
	if _ochre or _ferrum:
		if kind==Map.COMPACT:
			return Color("8297ae")
		if kind==Map.BRECCIA:
			return Color("75302b")
		var center := Vector2(pos)+Vector2(.5,.5)
		var depth := _depth(center)
		if _ochre:
			return _ocra_tint(center,kind,depth)
		if kind==Map.STONE:
			return _ferrum_stone(depth)
		var sample := RandomNumberGenerator.new()
		sample.seed = hash(pos)+6201
		var body := _bedrock(sample.randf(),0.,depth)
		return body.lerp(Color("f36c30"),.25) if pos.y==-1 else body
	if kind==Map.COMPACT:
		return Color("5c779b")
	if kind==Map.BRECCIA:
		return Color("512439")
	if _planet=="Viridia":
		return _viridia_tint(kind,_depth(Vector2(pos)+Vector2(.5,.5)))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(pos)+6201
	# Match the two bedrock samples consumed before the planet palette.
	rng.randf()
	rng.randf()
	if _planet in ["Fulmen","Nox"]:
		return Color("382c71") if kind==Map.STONE else _night_rock(rng.randf())
	if _planet=="Vulcania":
		return _obsidian(kind,rng.randf())
	if _planet=="Concordia":
		return _jade(kind,rng.randf())
	return _duna_tint(pos,kind,rng.randf())

func _jade(kind: int, tone: float) -> Color:
	if kind==0:
		return Color("092e2c").lerp(Color("184e41"),tone)
	if kind==Map.STONE:
		return Color("214942").lerp(Color("346458"),tone)
	return Color("416955").lerp(Color("83a88a"),tone)

func _obsidian(kind: int, tone: float) -> Color:
	if kind==0:
		return Color("211122")
	if kind==Map.STONE:
		return Color("101115").lerp(Color("212329"),tone)
	return Color("1b1d21").lerp(Color("393b41"),tone)

func _duna_tint(pos: Vector2i, kind: int, tone: float) -> Color:
	if kind==0:
		return Color("39142d")
	if pos.y==-1:
		return Color("864670") if tone<.20 else Color("be4936").lerp(Color("ff9239"),tone)
	if kind==Map.STONE:
		return Color("4a2143")
	return Color("753c67").lerp(Color("a0587c"),tone) if tone<.85 else Color("a13c41")

func _joint_stone(center: Vector3, radius: float, tint: Color, rng: RandomNumberGenerator) -> void:
	var points := PackedVector3Array()
	var peak := center+Vector3(-.2,.19,.32)*radius
	var rotation := rng.randf_range(-.6,.6)
	for i in 6:
		var angle := rotation+TAU*(i+rng.randf_range(-.21,.21))/6.
		points.append(center+Vector3(cos(angle),.87*sin(angle),0.)*radius*rng.randf_range(.8,1.15))
	var highlight := Slabs.ASH_RIM if _training else Color("f4ac83")
	if _planet=="Concordia":
		highlight = Color("cde995")
	elif _planet=="Viridia":
		highlight = Color("78d7bc")
	elif _planet=="Fulmen":
		highlight = Color("97b5ef")
	elif _planet=="Nox":
		highlight = Color("d0a6ed")
	for i in 6:
		var a := points[i]
		var b := points[(i+1)%6]
		var face := tint.lerp(highlight,.32) if i==1 else tint*(.86 if i>=3 else .99)
		_tri(a,b,peak,face)

func _block(pos: Vector2i, kind: int) -> void:
	if _continuous_core and kind==Map.CORE:
		_slab(pos)
		return
	if kind==Map.BLUE_CUBE:
		var start := _vertices.size()
		_cube(pos)
		if _planet in ["Duna","Vulcania"]:
			_cell_tags.resize(_vertices.size())
			for vertex in range(start,_vertices.size()):
				_cell_tags[vertex] = Vector2(pos)
		return
	var backing := _vertices.size()
	var wall := kind == 0
	var pts := PackedVector3Array()
	var center := Vector3.ZERO
	for i in 4:
		center += _junction(pos + CORNERS[i],i,wall,pts)*.25
	if _seams and not wall:
		_seams.update_cell(pos,pts)
	_rng.seed = hash(pos) + 6201
	var depth := _depth(Vector2(center.x,center.y))
	var body := _bedrock(_rng.randf(),_rng.randf(),depth)
	if kind == 2:
		body = Color("803233").lerp(Color("3f3567"),depth)
	elif wall:
		body = Color("442537").lerp(Color("282141"),depth)
		body = body.lerp(Color("353167"), _rng.randf_range(0,0.52))
	elif pos.y == -1:
		body = body.lerp(Color("f36c30"),0.25)
	if _planet not in ["Ocra","Ferrum","Duna","Vulcania","Concordia"]:
		var nox := _planet=="Abisso"
		body = _night_rock(_rng.randf())
		if wall:
			body = Color("080f2b").lerp(Color("181649" if nox else "0e3150"),_rng.randf())
		elif kind==Map.STONE:
			body = Color("262151" if nox else "382c71")
	if _planet=="Viridia":
		body = Color("133842").lerp(Color("215453"),_rng.randf()) if wall else _viridia_tint(kind,depth)
	if _ferrum and kind==Map.STONE:
		body = _ferrum_stone(depth)
	if _ochre and not wall:
		body = _ocra_tint(Vector2(center.x,center.y),kind,depth)
	if _planet=="Duna":
		body = _duna_tint(pos,kind,_rng.randf())
	if _planet=="Vulcania":
		body = _obsidian(kind,_rng.randf())
	if _planet=="Concordia":
		body = _jade(kind,_rng.randf())
	if kind==Map.CORE:
		body = Color("642c24") if _ochre else Color("111329")
	elif kind==Map.COMPACT:
		body = Color("8297ae" if _planet in ["Ocra","Ferrum"] else "5c779b")
	elif kind==Map.BRECCIA:
		body = Color("75302b" if _planet in ["Ocra","Ferrum"] else "512439")
	if _training:
		if wall:
			body = Color("454e60").lerp(Color("616875"),_rng.randf())
		elif kind==Map.CORE:
			body = Color("242f3c")
		elif kind==Map.STONE:
			body = Slabs.ASH_HARD
		elif kind==Map.BRECCIA:
			body = Color("a1816e")
		else:
			body = Slabs.ASH_SOFT.lerp(Slabs.ASH_LIGHT,_rng.randf())
	var top := not wall and not _cells.has(pos + Vector2i.DOWN)
	var length := _rng.randf_range(0.27,0.45)
	var rim := PackedVector3Array()
	var face := PackedVector3Array()
	for i in 4:
		var a := pts[2*i+1]
		var b := pts[(2*i+2)%8]
		var exposed := not wall and not _cells.has(pos + EDGES[i])
		var width := _rng.randf_range(0.15,0.41) if exposed else _rng.randf_range(0.028,0.132)
		if wall:
			width *= 1.8
		# Chip away both ends of each edge at different distances.
		for t in [_rng.randf_range(0.008,0.135), _rng.randf_range(0.84,0.992)]:
			var u := a.lerp(b,t)
			var v := u.lerp(center,width * _rng.randf_range(.42,1.4))
			v.z += length + _rng.randf_range(-0.06,0.06)
			if exposed:
				u += Vector3(EDGES[i].x, EDGES[i].y, 0.) * _rng.randf_range(-0.009,.079 if i == 2 else .156)
			rim.append(u)
			face.append(v)
		_tri(a,b,center,body*.36)
		if a != pts[i*2]:
			_tri(pts[i*2],a,center,body*.38)
	if not wall and _planet=="Vulcania":
		# Use the split junctions from this exact mesh. Even indices are the
		# short diagonal joins, odd indices the four shared rock edges.
		var outline := PackedVector3Array()
		for index in 8:
			var opening := face[index]-rim[index]
			outline.append(Vector3(pts[index].x,pts[index].y,Vector2(opening.x,opening.y).length()))
		thermal_seams[pos] = outline
	var special := kind in [Map.BRECCIA,Map.COMPACT,Map.CORE,Map.ROOTS,Map.SPORES]
	var first_face := _vertices.size()
	var peak := center + Vector3(_rng.randf_range(-.18,.18),_rng.randf_range(-.14,.14),length+.08)
	for i in 8:
		var j := (i+1)%8
		var tint := body
		if i == 4 and top and not special:
			tint = Color("ffbf54") if _ochre else Color("eb853f").lerp(Color("8481df"),depth)
			if _planet not in ["Ocra","Ferrum","Duna","Vulcania","Concordia"]:
				tint = Color("f79aff" if _planet=="Nox" else ("8062c7" if _planet=="Abisso" else "339dbe"))
			if _planet=="Duna":
				tint = Color("ffd173") if pos.y==-1 else body.lightened(.14)
			if _planet=="Vulcania":
				tint = Color("807b7b")
			if _planet=="Concordia":
				tint = Color("a6c84c" if pos.y==-1 else "99c78a")
			if _ferrum:
				tint = Color("ffaf61")
			if _training:
				tint = Slabs.ASH_RIM
		_quad(rim[i],rim[j],face[j],face[i],tint)
		_tri(face[i],face[j],peak,body*_rng.randf_range(0.96,1.04))
		if not wall:
			_colors[-3] = body * (1.0 + (face[i].y-center.y)*.45)
			_colors[-2] = body * (1.0 + (face[j].y-center.y)*.45)
	if wall:
		return
	if special or (kind==Map.STONE and _cracked.has(pos)):
		# Each triangle keeps its material up to the chipped edge of its own cell.
		# World position keeps the grain continuous across neighbouring blocks.
		_rock_data.resize(_vertices.size())
		var tag := Vector2(_cracked[pos] if kind==Map.STONE else kind,hash(pos)%997/997.)
		for vertex in range(first_face,_vertices.size()):
			_rock_data[vertex] = tag
	# Thin glints and tapered hairline fractures follow individual planes.
	var highlight := Color("ffc582").lerp(Color("bfb2ff"),depth)
	if _training:
		highlight = Slabs.ASH_RIM
	if _planet not in ["Ocra","Ferrum","Duna","Vulcania","Concordia"]:
		highlight = Color("bcacff" if _planet=="Abisso" else "92f4ff")
	if _planet=="Nox":
		highlight = Color("ffc5fb")
	if _ferrum:
		highlight = Color("ffcc83")
	if _planet=="Concordia":
		highlight = Color("e6ffbd")
	var lip := face[4].lerp(face[5],_rng.randf_range(.27,.94))
	_tri(face[4],lip,lip.lerp(peak,.052)+Vector3.BACK*.004,highlight if top else body.lightened(.18))
	var edge := _rng.randi_range(0,3)*2
	var crack := face[edge].lerp(face[edge+1],_rng.randf_range(.1,.87))
	var branch := crack.lerp(peak,_rng.randf_range(.26,.66)) + Vector3.BACK*.005
	_tri(crack,crack.lerp(face[edge],.069)+Vector3.BACK*.006,branch,body*.38)
	_tri(branch,branch.lerp(peak,.13),peak.lerp(face[edge],.28)+Vector3.BACK*.004,body*.42)
	if _shell_roots.has(pos):
		for owner in _shell_roots[pos]:
			var root_edge := EDGES.find(Vector2i(owner.vent.normal))*2
			var start := rim[root_edge].lerp(rim[root_edge+1],.5)
			for offset in [-.19,0.,.19]:
				var tangent := rim[root_edge].direction_to(rim[root_edge+1])
				_root_seam(start+tangent*offset*.55,start.lerp(peak,.83)+tangent*offset*1.6,Color("be6233"))
	if _roots.has(pos) and _roots[pos].bloom:
		# Follow the top bevel, fork down both sides, leave the ore exposed.
		var copper := Color("e57d42")
		var crown := rim[4].lerp(rim[5],.5)
		crown.z = .54
		for root_edge in [4,5]:
			var side := 3 if root_edge==4 else 6
			var knee := face[root_edge].lerp(peak,.15)
			var elbow := face[side].lerp(peak,.20)
			var tip := face[2 if root_edge==4 else 7].lerp(peak,.15)
			knee.z = .54
			elbow.z = .54
			tip.z = .54
			_root_seam(crown,knee,copper)
			_root_seam(knee,elbow,copper.darkened(.1))
			_root_seam(elbow,elbow.lerp(tip,.78 if root_edge==4 else .61),copper.darkened(.19))
	elif _roots.has(pos):
		var tint := Color("c49c50") if _roots[pos].kind==Map.Hazard.AGAVE else Color("6265a4")
		if pos==_roots[pos].support and _roots.get(pos+Vector2i.UP)==_roots[pos]:
			_root_seam(rim[0].lerp(rim[1],.06),rim[0].lerp(rim[1],.86),tint)
		for side in [1,3]:
			if _cells.has(pos+EDGES[side]):
				var a := rim[side*2]
				var b := rim[side*2+1]
				var offset := .08 if side==1 else .49
				_root_seam(a.lerp(b,offset),a.lerp(b,offset+.4),tint)
	if Map.ORES.has(kind):
		_vein(peak,face,kind==Map.GREEN,body)
	if top:
		for i in _rng.randi_range(1,4):
			var r := _rng.randf_range(.032,.122)
			var base := Vector3(pos.x+_rng.randf_range(.045,.955),pos.y+1.025,.32)
			_chip(base,r,body.lightened(.20))
		if _garden(pos):
			var base := Vector3(pos.x+.5,pos.y+.98,-2.36)
			_mushrooms(base)
	if kind==Map.STONE or _planet in ["Duna","Vulcania"]:
		_cell_tags.resize(_vertices.size())
		if _planet=="Duna":
			# Stationary backing visible through the gaps between moving faces.
			for vertex in range(backing,first_face):
				_cell_tags[vertex] = Vector2(pos)+Vector2(0,256)
		for vertex in range(backing if _planet=="Vulcania" else first_face,_vertices.size()):
			_cell_tags[vertex] = Vector2(pos)
	for i in 4:
		if not _cells.has(pos + EDGES[i]) and (i == 0 or pos.y < -1):
			_cave_lip(pos,i,depth)


func _cave_lip(pos: Vector2i, edge: int, depth: float) -> void:
	# Silhouetted spurs in the middle distance behind the playable layer.
	var axis := Vector3(EDGES[edge].x, EDGES[edge].y, 0.)
	var tangent := Vector3(axis.y,-axis.x,0.)
	var p := Vector3(pos.x+.5,pos.y+.5,-2.77) + axis*.45
	var color := Color("573053").lerp(Color("273362"),depth)
	if _ferrum:
		color = Color("542c23")
	if _planet=="Vulcania":
		color = Color("361b2c")
	if _planet=="Concordia":
		color = Color("18372e")
	if _training:
		color = Color("555d6c")
	if _planet not in ["Ocra","Ferrum","Duna","Vulcania","Concordia"]:
		color = Color("201747" if _planet=="Abisso" else "102148")
	for j in 2:
		var h := _rng.randf_range(.14,.55)
		var w := _rng.randf_range(.31,.67)
		if edge == 1 or edge == 3:
			h += .12
		elif edge == 2:
			h *= .67
		elif _rng.randf() < .18:
			h *= 1.53
			w *= .48
		var off := p + tangent * ((j-.5)*.49+_rng.randf_range(-.1,.1))
		var a := off - tangent*w
		var b := off + tangent*w
		var c := off + axis*h + tangent*w*_rng.randf_range(.19,.91)
		var d := off + axis*h*_rng.randf_range(.56,1.16) - tangent*w*_rng.randf_range(.26,.96)
		var front := off + axis*h*.4 + Vector3.BACK*_rng.randf_range(.27,.53)
		var stone := color * _rng.randf_range(.72,1.21)
		_tri(a,b,front,stone)
		_tri(b,c,front,stone)
		_tri(c,d,front,stone)
		_tri(d,a,front,stone)


func _mushrooms(base: Vector3) -> void:
	if _planet not in ["Ocra","Ferrum","Duna","Vulcania","Concordia"]:
		_glow_caps(base)
		return
	for j in 3:
		var foot := base + Vector3((j-1)*.23,-.07,0.)
		var h := _rng.randf_range(.24,.51) + (.36 if j==1 else 0.)
		var r := h*_rng.randf_range(.29,.48)
		var neck := foot + Vector3(h*_rng.randf_range(-.24,.24),h,.18)
		var stem := Vector3.RIGHT*.042
		_quad(foot-stem,foot+stem,neck+stem*.48,neck-stem*.48,Color("578094"))
		var brim := neck + Vector3.BACK*.13
		var peak := brim + Vector3.UP*r*.85
		var cap := Color("b246a6").lerp(Color("506fe6"),_rng.randf())
		var last := brim - Vector3.RIGHT*r
		for i in range(1,7):
			var point := brim + Vector3(-cos(PI*i/6),-.24*sin(PI*i/6),sin(PI*i/6))*r
			_tri(peak,last,point,cap)
			_tri(neck,last,point,Color(.88,.52,1.,.1))
			last = point


func _glow_caps(base: Vector3) -> void:
	var nox := _planet=="Abisso"
	var tint := Color("bd65ff" if nox else "28ffde")
	var tall := base.y>-.1
	var size := _rng.randf_range(.62,1.14) if tall else _rng.randf_range(.68,1.04)
	base.x += _rng.randf_range(-.19,.19)
	for j in 3:
		var foot := base+Vector3((j-1)*.34,-.065,j*.115)
		var h := _rng.randf_range(.32,.54)+(.42 if j==1 else 0.)
		if tall:
			h *= 1.85
		h *= size
		var r := h*(.42 if nox else .52)
		var neck := foot+Vector3(h*_rng.randf_range(-.29,.29),h,.18)
		if j==1:
			_glows.append(Vector3(neck.x,neck.y+r*.12,-.79))
		var stem := Vector3.RIGHT*.054*h
		_quad(foot-stem,foot+stem,neck+stem*.7,neck-stem*.7,Color(.42,.82,1.,.4))
		var cap := neck+Vector3.BACK*(r+.05)
		var top := cap+Vector3.UP*r*(.88 if nox else .65)
		var last := cap-Vector3.RIGHT*r
		var shoulder := last.lerp(top,.32)+Vector3(-.11,.12,0)*r
		for i in range(1,13):
			var a := PI*i/12.
			var point := cap+Vector3(-cos(a),-.17*sin(a),.18*sin(a))*r
			var next := point.lerp(top,.32)+Vector3(-.11*cos(a),.12,.06)*r
			var pigment := tint.lerp(Color("4658ee"),.34+.3*cos(a))
			pigment.a = .4
			_tri(shoulder,next,top,pigment)
			_quad(last,point,next,shoulder,pigment.lightened(.16))
			_tri(neck,last,point,Color(.81,1.,1.,.4))
			if i%3==0:
				var dot := shoulder.lerp(top,.32)+Vector3.BACK*.06
				var dx := Vector3.RIGHT*.093*r
				var dy := Vector3.UP*.068*r
				_quad(dot-dx,dot-dy,dot+dx,dot+dy,Color(1.,1.,.95,.4))
			last = point
			shoulder = next


func _chip(p: Vector3, r: float, color: Color) -> void:
	var a := p + Vector3(-r,-.26*r,0.)
	var b := p + Vector3(r,-.26*r,0.)
	var c := p + Vector3(.35*r,.67*r,0.)
	var d := p + Vector3(-.44*r,.48*r,.46*r)
	_tri(a,b,d,color)
	_tri(d,b,c,color)
	_tri(a,d,c,color)


# Narrow, tapered breaks in the rock, with a glimpse of a single cut stone.
# The furthest endpoints sit on this block's own edge, never in the next cell.
func _vein(peak: Vector3, face: PackedVector3Array, green: bool, body: Color) -> void:
	var middle := Color(.26,.64,.04,.1) if green else Color(.018,.21,.56,.1)
	var bright := Color(.64,.99,.17,.1) if green else Color(.10,.84,1.,.1)
	var start := _rng.randi_range(0,3)
	var hub := Vector3(peak.x,peak.y,.748)
	var first := _rng.randf_range(.18,.83)
	var skew := Vector3.ZERO
	for arm in 3:
		var i: int = 2*((start+[0,2,1][arm])%4)
		var tip := face[i].lerp(face[i+1],first if arm==0 else _rng.randf_range(.2,.8))
		tip.z = hub.z
		var axis := tip-hub
		var n := Vector3(-axis.y,axis.x,0).normalized()
		if arm==0:
			skew = n
		var kink := n*_rng.randf_range(.045,.109)
		var walk := [hub,hub+axis*.4+kink,hub+axis*.62-kink*.19,tip]
		var widths := [.086,.042,.024,.0]
		for k in 3:
			var a: Vector3 = walk[k]
			var b: Vector3 = walk[k+1]
			var width := .57 if arm==2 else 1.
			var u: Vector3 = n*width*widths[k]
			var v: Vector3 = n*width*widths[k+1]
			_quad(a-u*1.6,a+u*1.6,b+v*1.6,b-v*1.6,Color("1a1328"))
			var rise := Vector3.BACK*.006
			_quad(a-u+rise,a+u+rise,b+v+rise,b-v+rise,middle)
			var line := Vector3.BACK*.011
			_tri(a-u*.5+line,a+u*.44+line,b+v*.27+line,bright)
			_tri(a-u*1.6,a-u*2.08,b-v*1.6,body.lightened(.18))
	# A broken rim, a crystal crown and two planes fading into the crevice.
	var up := Vector3(skew.y,-skew.x,0)
	var span := 1.16 if green else .91
	var center := hub+Vector3.BACK*.022
	var a := center+up*.18*span
	var b := center+skew*.117*span+up*.055
	var c := center-up*.188*span
	var d := center-skew*.137*span+up*.025
	var cut := center+Vector3.BACK*.037+skew*.022
	_tri(a,b,cut,Color(.74,1.,.37,.1) if green else Color(.42,.88,1.,.1))
	_tri(b,c,cut,Color(.32,.85,.08,.1) if green else Color(.046,.45,.97,.1))
	_tri(c,d,cut,Color(.08,.38,.07,.1) if green else Color(.01,.20,.71,.1))
	_tri(d,a,cut,Color(.45,.95,.15,.1) if green else Color(.076,.65,1.,.1))
	_tri(a,a.lerp(cut,.53)+Vector3.BACK*.006,b,Color(.90,1.,.64,.1) if green else Color(.85,1.,1.,.1))

var _current: MeshInstance3D

func connect_ladders(ladders: Dictionary) -> void:
	_seams.set_ladders(ladders)
	if is_instance_valid(_current):
		_current.queue_free()
		_current = null
	if ladders.is_empty():
		return
	var g := Facets.new()
	for cell: Vector2i in ladders:
		for corner: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
			g.points.append(Vector3(cell.x+corner.x,cell.y+corner.y,.74))
			g.colors.append(Color(corner.x,0.,0.))
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://arcade/rock/ladder_current.gdshader")
	_current = g.finish(self,"Corrente scale",mat)

func sync_storm(t: float, interval := preload("res://arcade/fulmen_storm.gd").PERIOD) -> Vector3:
	const Storm = preload("res://arcade/fulmen_storm.gd")
	var fronts := Storm.fronts(t,interval)
	if _seams:
		_seams.sync(t,fronts)
	if is_instance_valid(_current):
		_current.material_override.set_shader_parameter("storm_fronts",fronts)
	return fronts
