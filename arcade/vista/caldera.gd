extends Node3D
const Mine = preload("res://arcade/vulcania_mine.gd")
const Facets = preload("res://arcade/vista/facets.gd")
var crystals: Dictionary[Vector2i,MeshInstance3D] = {}
var plates: Array[ShaderMaterial] = []
var ridge := Sprite3D.new()

func _ready() -> void:
	ridge.texture = preload("res://arcade/vista/vulcania_ridge.png")
	ridge.pixel_size = 34./ridge.texture.get_width()
	ridge.scale.y = .39
	ridge.position = Vector3(0,1.45,-8)
	add_child(ridge)
	for plate: Vector4 in Mine.PLATES:
		var face := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(plate.z,2.4)
		quad.center_offset = Vector3(0.,.3,0.)
		face.mesh = quad
		face.position = Vector3(plate.x+plate.z*.5,plate.y,.84)
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://arcade/vista/basalt.gdshader")
		mat.set_shader_parameter("width",plate.z)
		mat.set_shader_parameter("seed_offset",plate.x*.31)
		face.material_override = mat
		add_child(face)
		plates.append(mat)
	var variety := 0
	var light := preload("res://arcade/cast/sculpt.gd").new()
	var stone := StandardMaterial3D.new()
	stone.vertex_color_use_as_albedo = true
	stone.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# Only blend the front skin of each prism, never its back face.
	stone.cull_mode = BaseMaterial3D.CULL_BACK
	stone.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	stone.albedo_color = Color(1.,1.,1.,.9)
	for row in [[0,-22,-15,-11,0,4,9,13,19,24,32],[-5,-4,-1,5,10,14,18],[-10,-7,-2,5,7,13,15,18]]:
		for x in row.slice(1):
			var cell := Vector2i(x,row[0]-1)
			var g := Facets.new()
			var rng := RandomNumberGenerator.new()
			rng.seed = hash(cell)
			_crystals(g,rng,Vector3(x+.5,row[0]-.07,-1.7),variety)
			var cluster := g.finish(self,"Obsidian",stone)
			crystals[cell] = cluster
			# Parent the halo to its rock so digging removes both in the same frame.
			var bounds := cluster.mesh.get_aabb()
			var center := bounds.get_center()
			var tint: String = HALOS[variety%HALOS.size()]
			light.glow(cluster,tint,center.x,center.y,-1.02,
					bounds.size.x+1.15,bounds.size.y+1.05,.34)
			variety = (variety+1)%(FORMATIONS.size()+OUTCROPS.size())

var floors := {}
var rails := {}
var ladder_heat := ShaderMaterial.new()
var mine
var run
var rock_material: ShaderMaterial
# Local texels only. The 12.6 m camera has a generous margin on all sides.
const WINDOW := Vector2i(32,20)
var window := Rect2i()
var field := Image.create_empty(WINDOW.x,WINDOW.y,false,Image.FORMAT_RGBA8)
var thermal := ImageTexture.create_from_image(field)

var paths := Image.create_empty(WINDOW.x,WINDOW.y,false,Image.FORMAT_RGBAF)
var network := ImageTexture.create_from_image(paths)
var splits: Dictionary
var seams := MeshInstance3D.new()
var molten := ShaderMaterial.new()
var last_cycle := -1
var anchor_cycle := -1
var anchor := Vector2.ZERO
var vents: Dictionary
var sources := Image.create_empty(8,6,false,Image.FORMAT_RGBAF)
var outlets := ImageTexture.create_from_image(sources)

func bind_rock(mat: ShaderMaterial,state,junctions: Dictionary,outlines: Dictionary) -> void:
	paths.fill(Color(0.,0.,-1.,0.))
	network.update(paths)
	splits = outlines
	ladder_heat.shader = preload("res://arcade/vista/hot_ladder.gdshader")
	molten.shader = preload("res://arcade/rock/magma_seam.gdshader")
	molten.set_shader_parameter("start",Mine.WARNING)
	molten.set_shader_parameter("end_heat",Mine.END)
	molten.set_shader_parameter("cooling",Mine.COOLING)
	molten.set_shader_parameter("stagger",Mine.STAGGER)
	seams.material_override = molten
	seams.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(seams)
	mat.set_shader_parameter("cooling_stagger",Mine.STAGGER)
	mat.set_shader_parameter("thermal_paths",network)
	mat.set_shader_parameter("steam_start",Mine.STEAM)
	mat.set_shader_parameter("cooling_time",Mine.COOLING)
	vents = junctions
	mat.set_shader_parameter("vent_sources",outlets)
	run = state
	rock_material = mat
	mat.set_shader_parameter("thermal_field",thermal)
	mat.set_shader_parameter("wave_timing",Vector4(run.world.event_interval,Mine.END,Mine.WARNING,Mine.IGNITION))

func refresh(world) -> void:
	mine = world
	window = Rect2i()
	var cells: Dictionary = world.cells
	for cell in crystals:
		crystals[cell].visible = cells.has(cell) and not cells.has(cell+Vector2i(0,1))

func invalidate_ladders() -> void:
	window = Rect2i()

func _focus(center: Vector2) -> void:
	var origin := Vector2i((center/2.).floor())*2-WINDOW/2
	if origin==window.position and window.has_area():
		return
	window = Rect2i(origin,WINDOW)
	last_cycle = -1
	var exposed := {}
	var ladders := {}
	for y in range(origin.y,window.end.y):
		for x in range(origin.x,window.end.x):
			var top := Vector2i(x,y)
			if mine.ladders.has(top):
				ladders[top] = true
			if Mine.wave_floor(mine,top):
				exposed[top] = true
	_vent_positions()
	_update_faces(floors,exposed,false)
	_update_faces(rails,ladders,true)
	rock_material.set_shader_parameter("thermal_origin",Vector2(origin))
	var patch := Vector2i((Vector2(origin)/5.).floor())
	for y in sources.get_height():
		for x in sources.get_width():
			var split: Vector4 = vents.get(patch+Vector2i(x,y),Vector4.ZERO)
			sources.set_pixel(x,y,Color(split.x,split.y,split.z,split.w))
	outlets.update(sources)

var pressure_faces := {}

func _vent_positions() -> void:
	var visible_vents := {}
	for y in range(window.position.y,window.end.y):
		for x in range(window.position.x,window.end.x):
			var cell := Vector2i(x,y)
			if not splits.has(cell) or not splits.has(cell+Vector2i.RIGHT):
				continue
			var outline: PackedVector3Array = splits[cell]
			for direction in [-1,1]:
				var air := cell+Vector2i(0,direction)
				if mine.cells.has(air) or mine.cells.has(air+Vector2i.RIGHT):
					continue
				var key := Vector3i(x,y,direction)
				var seed := posmod(hash(key),1000)*.001
				if seed<.62 or (y==-1 and direction>0):
					continue
				visible_vents[key] = true
				var face: MeshInstance3D = pressure_faces.get(key)
				if not face:
					face = MeshInstance3D.new()
					var quad := QuadMesh.new()
					quad.size = Vector2(1.6,2.1)
					quad.center_offset = Vector3(0.,.93*direction,0.)
					face.mesh = quad
					face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					var mat := ShaderMaterial.new()
					mat.shader = preload("res://arcade/vista/pressure_vent.gdshader")
					mat.set_shader_parameter("seed",(seed-.62)/.38)
					mat.set_shader_parameter("ceiling",direction<0)
					face.material_override = mat
					add_child(face)
					pressure_faces[key] = face
				var edge := outline[3 if direction<0 else 4]
				face.position = Vector3(edge.x,edge.y,-.35)
	for key in pressure_faces.keys():
		if not visible_vents.has(key):
			pressure_faces[key].queue_free()
			pressure_faces.erase(key)

func _sync_vents(phase: float) -> void:
	var age := phase-Mine.STEAM
	for face: MeshInstance3D in pressure_faces.values():
		var at := Vector2(face.position.x,face.position.y)
		var strength := smoothstep(3.3,5.3,at.distance_to(run.pos))*smoothstep(1.1,2.1,absf(at.x-12.5))
		face.visible = age>0. and age<6.7 and strength>.01
		if face.visible:
			face.material_override.set_shader_parameter("age",age)
			face.material_override.set_shader_parameter("strength",strength*(1.-smoothstep(5.8,6.7,age)))

func _update_faces(faces: Dictionary,positions: Dictionary,ladder: bool) -> void:
	for cell in faces.keys():
		if not positions.has(cell):
			faces[cell].queue_free()
			faces.erase(cell)
	for cell: Vector2i in positions:
		if faces.has(cell):
			continue
		var face := MeshInstance3D.new()
		var quad := QuadMesh.new()
		var mat := ladder_heat if ladder else ShaderMaterial.new()
		if ladder:
			quad.size = Vector2(1.16,1.)
			face.position = Vector3(cell.x+.5,cell.y+.5,-.74)
		else:
			quad.size = Vector2(1.,2.4)
			quad.center_offset = Vector3(0.,.3,0.)
			face.position = Vector3(cell.x+.5,cell.y,.84)
			mat.shader = preload("res://arcade/vista/basalt.gdshader")
			mat.set_shader_parameter("width",1.)
			mat.set_shader_parameter("seed_offset",cell.x*.31)
		face.mesh = quad
		face.material_override = mat
		face.visible = false
		add_child(face)
		faces[cell] = face

func _heat_ladders(phase: float) -> void:
	# All segments sample the same clock, including ones just built by Elio.
	var active := phase>=Mine.WARNING and phase<Mine.END+Mine.COOLING
	for face: MeshInstance3D in rails.values():
		face.visible = active
	if active:
		ladder_heat.set_shader_parameter("warmup",inverse_lerp(Mine.WARNING,Mine.IGNITION,phase))
		ladder_heat.set_shader_parameter("cooldown",(phase-Mine.END)/Mine.COOLING)
		ladder_heat.set_shader_parameter("clock",phase)

func _heat_floors(t: float,phase: float) -> void:
	for cell: Vector2i in floors:
		var face: MeshInstance3D = floors[cell]
		var arrival := paths.get_pixelv(cell-window.position).b
		var cool := Mine.cooling_start(maxf(0.,arrival))
		var active := arrival>=0. and phase>=Mine.WARNING and phase<cool+Mine.COOLING
		field.set_pixelv(cell-window.position,Color(1.,float(active),0.,0.))
		face.visible = active
		if not active:
			continue
		var mat: ShaderMaterial = face.material_override
		var fade := smoothstep(Mine.WARNING+arrival,Mine.WARNING+arrival+.45,phase)*(1.-smoothstep(cool,cool+Mine.COOLING,phase))
		var ignition := Mine.IGNITION+Mine.STAGGER*arrival
		var burn := smoothstep(ignition-.06,ignition+.06,phase)*(1.-smoothstep(cool-.05,cool+.08,phase))
		var pulse := .65+.21*cos(phase*10.)
		mat.set_shader_parameter("clock",t)
		mat.set_shader_parameter("heat",fade*lerpf(pulse,1.,burn))
		mat.set_shader_parameter("burn",burn)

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

func _crystals(g: Facets,rng: RandomNumberGenerator,at: Vector3,variant: int) -> void:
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

func _prism(g: Facets,rng: RandomNumberGenerator,base: Vector3,h: float,r: float,tilt: float,hue: Color) -> void:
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

func sync(center: Vector2,t: float) -> void:
	var x := center.x
	ridge.position.x = x-.32*x/(1.+absf(x)*.065)
	if not rock_material:
		return
	_focus(center)
	var phase := Mine.visual_phase(t,run.world.event_interval)
	var cycle := floori((t-2.)/run.world.event_interval)
	_sync_vents(phase)
	molten.set_shader_parameter("phase",phase)
	rock_material.set_shader_parameter("heat_phase",phase)
	seams.visible = phase>=Mine.WARNING
	# Freeze the route at the first tremor, even if the camera moves or
	# digging forces a local rebuild while Elio runs to safety.
	if cycle>=0 and anchor_cycle!=cycle and phase>=Mine.QUAKE:
		anchor = run.pos
		anchor_cycle = cycle
	if anchor_cycle==cycle and last_cycle!=cycle:
		seams.mesh = preload("res://arcade/vista/heat_paths.gd").new().build(mine,window,cycle,splits,anchor,paths)
		# Keep the arrival of each heated floor stable across camera shifts.
		if run.heat_cycle!=cycle:
			run.heat_arrivals.clear()
			run.heat_cycle = cycle
		for top: Vector2i in floors:
			var pixel := top-window.position
			var node := paths.get_pixelv(pixel)
			if node.b<0.:
				run.heat_arrivals.erase(top)
				continue
			if run.heat_arrivals.has(top):
				node.b = run.heat_arrivals[top]
				paths.set_pixelv(pixel,node)
			else:
				run.heat_arrivals[top] = node.b
		network.update(paths)
		last_cycle = cycle
	rock_material.set_shader_parameter("quake",Mine.tremor(t,run.world.event_interval))
	field.fill(Color(0.,0.,0.,0.))
	rock_material.set_shader_parameter("thermal_time",t)
	rock_material.set_shader_parameter("thermal_player",run.pos)
	_heat_floors(t,phase)
	_heat_ladders(phase)
	for i in plates.size():
		var plate: Vector4 = Mine.PLATES[i]
		if not window.intersects(Rect2i(int(plate.x),int(plate.y),int(plate.z),1)):
			continue
		var plate_phase := fposmod(t+plate.w,Mine.PERIOD)
		var heat := smoothstep(Mine.HOT-1.6,Mine.HOT,plate_phase)*(1.-smoothstep(Mine.COOL,Mine.PERIOD,plate_phase))
		plates[i].set_shader_parameter("clock",t)
		plates[i].set_shader_parameter("heat",.055+.945*heat)
		var burn := smoothstep(Mine.HOT-.08,Mine.HOT+.12,plate_phase)*(1.-smoothstep(Mine.COOL-.12,Mine.COOL+.08,plate_phase))
		plates[i].set_shader_parameter("burn",burn)
		for dx in int(plate.z):
			var cell := Vector2i(int(plate.x)+dx,int(plate.y))
			if window.has_point(cell):
				field.set_pixelv(cell-window.position,Color(1.,0.,heat,burn))
	thermal.update(field)
