extends RefCounted

# Shared by the training terrain, its contact chips and the editor atlas.
const ASH_SOFT := Color("808994")
const ASH_LIGHT := Color("9ba4ad")
const ASH_HARD := Color("687481")
const ASH_RIM := Color("afb9c2")

# Linear shader colours, independent of the planet's cave backdrop.
const FINISHES := {
	"Concordia": {
		"slab_dark": Vector3(.065,.24,.21),
		"slab_light": Vector3(.47,.68,.52),
		"slab_mineral": Vector3(.48,.92,.72),
		"slab_lip": Vector3(.79,.96,.58),
	},
	"Cenere": {
		"slab_dark": Vector3(.085,.108,.152),
		"slab_light": Vector3(.365,.443,.532),
		"slab_mineral": Vector3(.56,.64,.73),
		"slab_lip": Vector3(.62,.67,.68),
	},
	"Ocra": {
		"slab_dark": Vector3(.25,.105,.058),
		"slab_light": Vector3(.76,.435,.165),
		"slab_mineral": Vector3(.84,.48,.145),
		"slab_lip": Vector3(.98,.73,.285),
	},
	"Ferrum": {
		"slab_dark": Vector3(.255,.145,.16),
		"slab_light": Vector3(.68,.365,.255),
		"slab_mineral": Vector3(.83,.43,.295),
		"slab_lip": Vector3(.945,.635,.48),
	},
	"Viridia": {
		"slab_dark": Vector3(.055,.205,.215),
		"slab_light": Vector3(.185,.575,.49),
		"slab_mineral": Vector3(.29,.745,.625),
		"slab_lip": Vector3(.49,.85,.77),
	},
	"Fulmen": {
		"slab_dark": Vector3(.105,.13,.275),
		"slab_light": Vector3(.36,.405,.675),
		"slab_mineral": Vector3(.49,.39,.75),
		"slab_lip": Vector3(.54,.65,.92),
	},
	"Nox": {
		"slab_dark": Vector3(.17,.115,.335),
		"slab_light": Vector3(.46,.395,.72),
		"slab_mineral": Vector3(.525,.415,.745),
		"slab_lip": Vector3(.795,.625,.95),
	},
	"Vulcania": {
		"slab_dark": Vector3(.042,.046,.054),
		"slab_light": Vector3(.225,.236,.258),
		"slab_mineral": Vector3(.32,.22,.21),
		"slab_lip": Vector3(.47,.44,.43),
	},
	"Duna": {
		"slab_dark": Vector3(.17,.045,.126),
		"slab_light": Vector3(.725,.337,.495),
		"slab_mineral": Vector3(.83,.326,.187),
		"slab_lip": Vector3(.52,.265,.205),
	}
}

## Compact 47-tile set. Coordinates are Y-up, starting at the bottom edge.
## Bit i connects side i. Bit i+4 fills the corner between sides i and i+1.
const SIDES := [Vector2i(0,-1),Vector2i.RIGHT,Vector2i(0,1),Vector2i.LEFT]
const CORNERS := [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]

static func mask(cells: Dictionary, pos: Vector2i, material: int) -> int:
	var bits := 0
	for i in 4:
		if cells.get(pos+SIDES[i])==material:
			bits |= 1<<i
	for i in 4:
		var j := (i+1)%4
		if bits & (1<<i) and bits & (1<<j) and cells.get(pos+SIDES[i]+SIDES[j])==material:
			bits |= 16<<i
	return bits

static func outline(bits: int, pos: Vector2i, cells: Dictionary) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 4:
		var corner: Vector2 = CORNERS[i]
		var prev := (i+3)%4
		if bits & ((1<<i)|(1<<prev)):
			points.append(corner)
			continue
		# Cut only convex corners. Every joined edge keeps its two exact endpoints.
		var r := .15+.085*float(posmod(hash(Vector3i(pos.x,pos.y,i)),97))/96.
		var a: Vector2 = (CORNERS[prev]-corner)*r
		var b: Vector2 = (CORNERS[(i+1)%4]-corner)*r
		points.append(corner+a)
		points.append(corner+.44*a+.09*b)
		points.append(corner+.13*a+.49*b)
		points.append(corner+b)
	# Subdivide only the straight spans between bevels facing air. Keep their
	# endpoints fixed, even when the adjoining tile is in a different chunk.
	var profile := PackedVector2Array()
	var a := points[-1]
	for b in points:
		var delta := b-a
		if delta.x==0. or delta.y==0.:
			var normal := Vector2i(signf(delta.y),-signf(delta.x))
			if not cells.has(pos+normal):
				var seed_value := hash(Vector3i(pos.x,pos.y,normal.x+2*normal.y))
				var count := 3+posmod(seed_value,3)
				var depth := .028 if normal.y==1 else .08
				for k in range(1,count+1):
					var sample := posmod(hash(Vector2i(seed_value,k)),65536)
					var t := (k+.46*(float(sample & 255)/255.-.5))/(count+1)
					var lift := depth*(.07+.93*float(sample>>8)/255.)
					profile.append(a.lerp(b,t)+Vector2(normal)*lift)
		profile.append(b)
		a = b
	return profile

# Limit the scale of the polish independently of the size of the connected rock.
const FACET_SPAN := Vector2i(6,4)

static func projection(region: Rect2i, point: Vector2) -> Vector2:
	var uv := (point-Vector2(region.position))/Vector2(region.size.min(FACET_SPAN))
	# Shear only the repeating axes. Shared vertices use the same world position.
	var tilt := uv
	if region.size.x>FACET_SPAN.x:
		tilt.x += .27*uv.y+.18*absf(fposmod(uv.y*.73,2.)-1.)
	if region.size.y>FACET_SPAN.y:
		tilt.y += 1.-.23*uv.x-.14*absf(fposmod(uv.x*.81,2.)-1.)
	return tilt

# One projection per 4-connected component, independent of render chunks.
static func regions(cells: Dictionary, material: int) -> Dictionary:
	var bounds := {}
	for start: Vector2i in cells:
		if cells[start]!=material or bounds.has(start):
			continue
		var queue: Array[Vector2i] = [start]
		var lo := start
		var hi := start
		bounds[start] = null
		var index := 0
		while index<queue.size():
			var cell := queue[index]
			index += 1
			lo = lo.min(cell)
			hi = hi.max(cell)
			for side: Vector2i in SIDES:
				var next := cell+side
				if cells.get(next)==material and not bounds.has(next):
					queue.append(next)
					bounds[next] = null
		var rect := Rect2i(lo,hi-lo+Vector2i.ONE)
		for cell in queue:
			bounds[cell] = rect
	return bounds
