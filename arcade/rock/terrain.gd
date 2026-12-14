extends Node3D
## Cutaway geology for the arcade scene. Each chunk has a single opaque
## surface. Shared nodes on the lattice keep the cracks watertight even
## when a new tunnel opens right on the boundary of two chunks.

const CHUNK := 4
const Map = preload("res://arcade/burrow.gd")
const MASK_ORIGIN := Vector2i(2-Map.LEFT,2-Map.BOTTOM)
const CORNERS := [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.ONE, Vector2i.DOWN]
const EDGES := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

var _cells: Dictionary
var _chunks: Dictionary[Vector2i, MeshInstance3D] = {}
var _material := ShaderMaterial.new()
var _mask := Image.create_empty(Map.RIGHT-Map.LEFT+4, 4-Map.BOTTOM, false, Image.FORMAT_RGBA8)
var _texture: ImageTexture
var _rng := RandomNumberGenerator.new()
var _vertices := PackedVector3Array()
var _colors := PackedColorArray()
var _planet := "Ocra"
var _spores := ShaderMaterial.new()
var _glows: Array[Vector3] = []
var _billboard := QuadMesh.new()


func setup(cells: Dictionary, planet := "Ocra") -> void:
	_planet = planet
	if planet!="Ocra":
		_spores.shader = preload("res://arcade/rock/spores.gdshader")
		_spores.set_shader_parameter("nox",planet=="Nox")
	_cells = cells
	_material.shader = preload("res://arcade/rock/sandstone.gdshader")
	_material.set_shader_parameter("map_origin", Vector2(MASK_ORIGIN))
	_material.set_shader_parameter("night",planet!="Ocra")
	_material.set_shader_parameter("nox",planet=="Nox")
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
	else:
		_texture.update(_mask)


func refresh(changed: Array[Vector2i]) -> void:
	var dirty := {}
	for pos in changed:
		_stamp(pos)
		if _cells.has(pos - Vector2i.DOWN):
			_stamp(pos - Vector2i.DOWN)
		# A shift in the silhouette can affect all four corner neighbours.
		for dx in [-1, 1]:
			for dy in [-1, 1]:
				var p := pos + Vector2i(dx, dy)
				if p.y < 0:
					dirty[p - Vector2i(posmod(p.x, CHUNK), posmod(p.y, CHUNK))] = true
	_texture.update(_mask)
	for chunk: Vector2i in dirty:
		_rebuild(chunk)


func _stamp(pos: Vector2i) -> void:
	var kind: int = _cells.get(pos, 0)
	var blooms := kind > 0 and not _cells.has(pos + Vector2i.DOWN) and _garden(pos)
	_mask.set_pixelv(pos + MASK_ORIGIN, Color(float(kind > 0),float(kind == 3),float(kind == 4),float(blooms)))


func _garden(pos: Vector2i) -> bool:
	if _planet!="Ocra":
		if pos.y==-1 and absf(pos.x+.5-Map.SHAFT)<2.5:
			return false
		return posmod(pos.x+pos.y,3 if _planet=="Viridia" else 4)==0
	return pos.y < -1 and hash(pos) % 7 == 0


func _rebuild(origin: Vector2i) -> void:
	for x in range(origin.x, origin.x + CHUNK):
		for y in range(origin.y, origin.y + CHUNK):
			var pos := Vector2i(x, y)
			if _cells.has(pos):
				_block(pos, _cells[pos])
	if not _chunks.has(origin):
		_chunks[origin] = _instance()
	_chunks[origin].mesh = _bake()
	if _planet!="Ocra":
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
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, channels)
	_vertices = PackedVector3Array()
	_colors = PackedColorArray()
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


func _block(pos: Vector2i, kind: int) -> void:
	var wall := kind == 0
	var pts := PackedVector3Array()
	var center := Vector3.ZERO
	for i in 4:
		center += _junction(pos + CORNERS[i],i,wall,pts)*.25
	_rng.seed = hash(pos) + 6201
	var depth := smoothstep(5.5,23., -center.y + sin(center.x*0.56)*2.25)
	var ochre := Color("a13d34").lerp(Color("e8773d"), _rng.randf())
	var basalt := Color("57396b").lerp(Color("525499"), _rng.randf())
	var body := ochre.lerp(basalt,depth)
	if kind == 2:
		body = Color("803233").lerp(Color("3f3567"),depth)
	elif wall:
		body = Color("442537").lerp(Color("282141"),depth)
		body = body.lerp(Color("353167"), _rng.randf_range(0,0.52))
	elif pos.y == -1:
		body = body.lerp(Color("f36c30"),0.25)
	if _planet!="Ocra":
		var nox := _planet=="Nox"
		body = Color("17204a").lerp(Color("473977" if nox else "285787"),_rng.randf())
		if wall:
			body = Color("080f2b").lerp(Color("181649" if nox else "0e3150"),_rng.randf())
		elif kind==Map.STONE:
			body = Color("262151" if nox else "162c51")
	if kind==Map.CORE:
		body = Color("191b32")
	elif kind==Map.COMPACT:
		body = Color("626681" if _planet=="Ocra" else "424975")
	elif kind==Map.BRECCIA:
		body = Color("843a2a" if _planet=="Ocra" else "633048")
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
	var peak := center + Vector3(_rng.randf_range(-.18,.18),_rng.randf_range(-.14,.14),length+.08)
	for i in 8:
		var j := (i+1)%8
		var tint := body
		if i == 4 and top:
			tint = Color("eb853f").lerp(Color("8481df"),depth)
			if _planet!="Ocra":
				tint = Color("8062c7" if _planet=="Nox" else "339dbe")
		_quad(rim[i],rim[j],face[j],face[i],tint)
		_tri(face[i],face[j],peak,body*_rng.randf_range(0.96,1.04))
		if not wall:
			_colors[-3] = body * (1.0 + (face[i].y-center.y)*.45)
			_colors[-2] = body * (1.0 + (face[j].y-center.y)*.45)
	if wall:
		return
	# Thin glints and tapered hairline fractures follow individual planes.
	var highlight := Color("ffc582").lerp(Color("bfb2ff"),depth)
	if _planet!="Ocra":
		highlight = Color("bcacff" if _planet=="Nox" else "92f4ff")
	var lip := face[4].lerp(face[5],_rng.randf_range(.27,.94))
	_tri(face[4],lip,lip.lerp(peak,.052)+Vector3.BACK*.004,highlight if top else body.lightened(.18))
	var edge := _rng.randi_range(0,3)*2
	var crack := face[edge].lerp(face[edge+1],_rng.randf_range(.1,.87))
	var branch := crack.lerp(peak,_rng.randf_range(.26,.66)) + Vector3.BACK*.005
	_tri(crack,crack.lerp(face[edge],.069)+Vector3.BACK*.006,branch,body*.38)
	_tri(branch,branch.lerp(peak,.13),peak.lerp(face[edge],.28)+Vector3.BACK*.004,body*.42)
	if kind == 3 or kind == 4:
		_vein(peak,face,kind==Map.GOLD,body)
	elif kind in [Map.BRECCIA,Map.COMPACT,Map.CORE]:
		_strata_mark(kind,center)
	if top:
		for i in _rng.randi_range(1,4):
			var r := _rng.randf_range(.032,.122)
			var base := Vector3(pos.x+_rng.randf_range(.045,.955),pos.y+1.025,.32)
			_chip(base,r,body.lightened(.20))
		if _garden(pos):
			var base := Vector3(pos.x+.5,pos.y+.98,-2.36)
			_mushrooms(base)
	for i in 4:
		if not _cells.has(pos + EDGES[i]) and (i == 0 or pos.y < -1):
			_cave_lip(pos,i,depth)


func _strata_mark(kind: int, center: Vector3) -> void:
	var hub := Vector3(center.x,center.y,.79)
	if kind==Map.COMPACT:
		# Three overlapping steel-blue layers.
		for i in 3:
			var p := hub+Vector3(0.,(i-1)*.135,.002*i)
			var a := p+Vector3(-.29,.08,0)
			var b := p+Vector3(.28,.11,0)
			_tri(a,b,p+Vector3(0,-.085,0),Color("202642"))
			_tri(a,b,p+Vector3(0,-.022,.003),Color("a7c7f5"))
	elif kind==Map.BRECCIA:
		# Amber seams form a broken star with a dark hollow in the middle.
		for i in 5:
			var axis := Vector2.from_angle(i*TAU/5.+.18)
			var v := Vector3(axis.x,axis.y,0)
			var side := Vector3(-axis.y,axis.x,0)
			var end := hub+v*_rng.randf_range(.27,.40)
			_tri(hub-side*.118,hub+side*.118,end,Color("3a1723"))
			var start := hub+v*.09+Vector3.BACK*.005
			_tri(start-side*.052,start+side*.049,end,Color(1.,.63,.085,.1))
	else:
		# Dark, continuous hexagonal plates on anchor rock.
		for i in 6:
			var a := Vector2.from_angle(i*TAU/6.)
			var b := Vector2.from_angle((i+1)*TAU/6.)
			var va := Vector3(a.x,a.y,0.)
			var vb := Vector3(b.x,b.y,0.)
			_quad(hub+va*.35,hub+vb*.35,hub+vb*.28,hub+va*.28,Color("898da2" if i<3 else "48485e"))
			_tri(hub+va*.28,hub+vb*.28,hub+Vector3.BACK*.05,Color("18182e"))


func _cave_lip(pos: Vector2i, edge: int, depth: float) -> void:
	# Silhouetted spurs in the middle distance behind the playable layer.
	var axis := Vector3(EDGES[edge].x, EDGES[edge].y, 0.)
	var tangent := Vector3(axis.y,-axis.x,0.)
	var p := Vector3(pos.x+.5,pos.y+.5,-2.77) + axis*.45
	var color := Color("573053").lerp(Color("273362"),depth)
	if _planet!="Ocra":
		color = Color("201747" if _planet=="Nox" else "102148")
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
	if _planet!="Ocra":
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
	var nox := _planet=="Nox"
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
func _vein(peak: Vector3, face: PackedVector3Array, rare: bool, body: Color) -> void:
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
			_quad(a-u+rise,a+u+rise,b+v+rise,b-v+rise,Color(.018,.21,.56,.1))
			var line := Vector3.BACK*.011
			_tri(a-u*.5+line,a+u*.44+line,b+v*.27+line,Color(.10,.84,1.,.1))
			_tri(a-u*1.6,a-u*2.08,b-v*1.6,body.lightened(.18))
	# A broken rim, a blue crown and two planes fading into the crevice.
	var up := Vector3(skew.y,-skew.x,0)
	var span := 1.16 if rare else .91
	var center := hub+Vector3.BACK*.022
	var a := center+up*.18*span
	var b := center+skew*.117*span+up*.055
	var c := center-up*.188*span
	var d := center-skew*.137*span+up*.025
	var cut := center+Vector3.BACK*.037+skew*.022
	_tri(a,b,cut,Color(.42,.88,1.,.1))
	_tri(b,c,cut,Color(.046,.45,.97,.1))
	_tri(c,d,cut,Color(.01,.20,.71,.1))
	_tri(d,a,cut,Color(.076,.65,1.,.1))
	_tri(a,a.lerp(cut,.53)+Vector3.BACK*.006,b,Color(1.,.87,.35,.1) if rare else Color(.85,1.,1.,.1))
