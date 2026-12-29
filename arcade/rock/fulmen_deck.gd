extends RefCounted
## Static steel deck. The channels span several tiles, but never bridge an opening.
const Map = preload("res://arcade/burrow.gd")
const Facets = preload("res://arcade/vista/facets.gd")
const PIPES := [Color("ac592b"),Color("adb3ba"),Color("724c3a")]

static func build(parent: Node3D, steel: Dictionary) -> Dictionary:
	var covered := {}
	if steel.is_empty():
		return covered
	var g := Facets.new()
	g.shade = .47
	for cell: Vector2i in steel:
		var width: int = Map.STEEL_WIDTH[steel[cell]]
		for dx in width:
			covered[cell+Vector2i(dx,0)] = true
		g.origin = Vector3(cell.x+width*.5,cell.y+.5,0.)
		var conduit := width>1
		g.box(0,0,.285,width,1.,.34,Color("282836"))
		g.box(0,.419,.51,width-.012,.16,.21,Color("8793a7" if conduit else "c4c6bf"),.03)
		g.box(0,-.425,.51,width-.012,.15,.21,Color("525b70" if conduit else "787785"),.03)
		g.box(0,-.008,.54,width-.026,.677,.23,Color("414454" if conduit else "a79d96"),.064)
		if conduit:
			_conduit(g,width)
		else:
			_panel(g,steel[cell]==Map.Steel.GRILLE)
	var metal := ShaderMaterial.new()
	metal.shader = preload("res://arcade/rock/landing_pad.gdshader")
	metal.set_shader_parameter("weathered_deck",true)
	g.finish(parent,"Steel deck",metal)
	return covered

static func _bolt(g: Facets, p: Vector3, r: float) -> void:
	g.tube(p,p+Vector3.BACK*.015,r*1.35,r*1.25,Color("28232e"),8)
	g.tube(p+Vector3.BACK*.016,p+Vector3.BACK*.032,r,r*.88,Color("d4c0a1"),6)

static func _conduit(g: Facets, width: int) -> void:
	g.box(0,0,.665,width-.12,.53,.04,Color("151b2a"))
	var end := width*.5-.05
	for i in PIPES.size():
		var y := .145-i*.145
		g.tube(Vector3(-end,y,.716),Vector3(end,y,.716),.062,.062,PIPES[i],10)
	for side in [-1,1]:
		var x: float = side*(width*.5-.23)
		g.box(x,0,.77,.24,.63,.1,Color("302e39"))
		g.box(x,0,.825,.16,.6,.061,Color("a69b90"))
		for k in [-1,1]:
			_bolt(g,Vector3(x,.19*k,.86),.028)
	if width>2:
		g.box(0,0,.76,.14,.53,.11,Color("655156"))
		g.box(0,0,.82,.078,.51,.025,Color("c1895f"))

static func _panel(g: Facets, vent: bool) -> void:
	for i in [-1,1]:
		for j in [-1,1]:
			_bolt(g,Vector3(.376*i,.196*j,.66),.034)
	if vent:
		g.box(0,0,.668,.6,.38,.04,Color("3e3a43"))
		g.box(0,0,.689,.54,.32,.022,Color("161b29"))
		for j in 3:
			g.box(0,.10-j*.1,.709,.51,.048,.036,Color("828389"),.011)
	else:
		g.box(0,0,.67,.40,.19,.04,Color("514954"))
		g.box(0,0,.70,.31,.095,.03,Color("c98436"))
