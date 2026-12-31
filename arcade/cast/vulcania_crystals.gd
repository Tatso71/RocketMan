extends RefCounted

const Facets = preload("res://arcade/vista/facets.gd")
const Flora = preload("res://arcade/duna_wetland.gd")
var light := preload("res://arcade/cast/sculpt.gd").new()
var stone := StandardMaterial3D.new()

func _init() -> void:
	stone.vertex_color_use_as_albedo = true
	stone.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	stone.cull_mode = BaseMaterial3D.CULL_BACK
	stone.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	stone.albedo_color = Color(1.,1.,1.,.9)

func place(parent: Node3D,at: Vector2,variant: int,factor: float) -> MeshInstance3D:
	var g := geometry(variant,Vector2i(at.floor())+Vector2i.UP)
	var cluster := g.finish(parent,"Obsidian",stone)
	cluster.position = Vector3(at.x,at.y,-1.7)
	cluster.scale = Vector3.ONE*factor
	var bounds := cluster.mesh.get_aabb()
	var center := bounds.get_center()
	light.glow(cluster,HALOS[variant%HALOS.size()],center.x,center.y,.68,
			bounds.size.x+1.15,bounds.size.y+1.05,.34)
	return cluster

static func geometry(variant: int, support: Vector2i) -> Facets:
	assert(Flora.CRYSTALS.size()==FORMATIONS.size()+OUTCROPS.size())
	var g := Facets.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(support)
	_crystals(g,rng,Vector3(0.,-.07,0.),variant)
	return g

# Count, height, radius, fan angle, common inclination, width of the bed.
const FORMATIONS := [
	[9,1.22,.085,.65,0.,.44], # needles
	[5,.95,.18,.46,.06,.65], # broad spears
	[12,.58,.09,.78,0.,1.15], # low druse
	[6,1.38,.13,.18,.34,.78], # slanting columns
	[8,.84,.12,1.03,0.,.28], # radial fan
	[3,1.45,.21,.35,-.12,.52], # twin peaks and satellite
	[11,.78,.08,.23,-.27,1.38], # comb
	[5,.6,.17,.8,0.,.76], # broken crowns
]

const HALOS := ["e88181","e57f55","c394de","e98c53"]
# Custom profiles: horizontal offset, height, radius and tilt per shaft.
const OUTCROPS := [
	# Slanted blade and splinters.
	[[-.34,.34,.11,-.54],[-.16,1.42,.23,.55],[.13,.64,.12,.87],[.26,.31,.11,1.04]],
	# Twinned central spires.
	[[-.36,.41,.13,-.71],[-.13,1.19,.175,-.21],[.13,1.24,.17,.22],[.36,.46,.115,.75]],
	# Two tiers of fine rays.
	[[-.12,.93,.09,-.63],[0.,1.24,.10,-.24],[.14,1.06,.10,.18],[.2,.96,.095,.64],
		[-.23,.57,.09,-1.08],[-.14,.63,.1,-.38],[.08,.67,.085,.38],[.24,.59,.1,1.02]],
	# Stepped basalt organ.
	[[-.48,.39,.115,0.],[-.26,.63,.12,0.],[-.04,.89,.13,.03],[.2,1.19,.14,.04],[.46,.57,.14,.18]],
	# Low opposing fans with a hollow between the crowns.
	[[-.41,.63,.1,-.74],[-.35,.76,.13,-.39],[-.29,.49,.1,.07],
		[.23,.48,.12,.25],[.33,.58,.11,.62],[.41,.46,.1,.94]],
]

static func _crystals(g: Facets,rng: RandomNumberGenerator,at: Vector3,variant: int) -> void:
	var size := rng.randf_range(.85,1.14)
	var hue: Color = [Color("814458"),Color("693749"),Color("554464"),Color("954634")][variant%4]
	g.shade = .45
	if variant>=FORMATIONS.size():
		var profile: Array = OUTCROPS[variant-FORMATIONS.size()]
		var mirror := -1. if rng.randf()<.5 else 1.
		for i in profile.size():
			var shaft: Array = profile[i]
			var origin := at+Vector3(shaft[0]*mirror*size,0.,.07*i-.27)
			_prism(g,rng,origin,shaft[1]*size,shaft[2]*size,shaft[3]*mirror,hue)
	else:
		var shape: Array = FORMATIONS[variant]
		var count: int = shape[0]
		for i in count:
			var u := 2.*i/(count-1)-1.
			var base := at+Vector3(u*shape[5]*.5,0.,rng.randf_range(-.22,.12))
			var h: float = size*shape[1]*rng.randf_range(.77,1.17)*(1.-.39*absf(u))
			var tilt: float = shape[3]*u+shape[4]+rng.randf_range(-.12,.12)
			_prism(g,rng,base,h,shape[2]*size,tilt,hue)
	# Chips form a broken crust at the foot of the taller shafts.
	for i in 12:
		var base := at+Vector3(rng.randf_range(-.59,.59)*size,.025,.32+rng.randf()*.12)
		_prism(g,rng,base,rng.randf_range(.14,.31)*size,.085,rng.randf_range(-.94,.94),hue.darkened(.24))

static func _prism(g: Facets,rng: RandomNumberGenerator,base: Vector3,h: float,r: float,tilt: float,hue: Color) -> void:
	var axis := Vector3(sin(tilt),cos(tilt),0.)
	var side := Vector3(axis.y,-axis.x,0.)
	var crown := base+axis*h*rng.randf_range(.64,.83)
	var peak := base+axis*h+side*r*rng.randf_range(-.45,.45)
	var turn := rng.randf_range(0.,TAU)
	var rim := hue.lerp(Color("ee9464"),rng.randf_range(.36,.86))
	for j in 6:
		var a := turn+j*TAU/6.
		var b := a+TAU/6.
		var l := (cos(a)*side+sin(a)*Vector3.BACK)*r
		var m := (cos(b)*side+sin(b)*Vector3.BACK)*r
		var shade := hue.darkened(rng.randf_range(.12,.72))
		var warmth := smoothstep(.16,.65,h)
		shade = shade.lerp(rim,.15*warmth)
		# Split the bevel into the facet so its glint never overlaps the shaft.
		var bevel := crown+l.lerp(m,.11)
		var foot := base+l.lerp(m,.035)
		g.face(base+l,foot,bevel,crown+l,rim)
		g.face(foot,base+m,crown+m,bevel,shade)
		g.tri(bevel,crown+m,peak,shade.lerp(rim,rng.randf_range(.37,.95)).lerp(Color("f1b58b"),.22*warmth))
		g.tri(crown+l,peak,bevel,rim)
