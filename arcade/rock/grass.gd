extends MultiMeshInstance3D
## One two-sided patch per exposed ledge. Y points up in the burrow.
const Flora = preload("res://arcade/duna_wetland.gd")
const Map = preload("res://arcade/burrow.gd")
const Rush = preload("res://arcade/rush.gd")
const ABOVE := Vector2i(0,1)
const PALETTES := {
	"Concordia":[Color("294b2a"),Color("83a73e"),Color("e2ec88")],
	"Cenere":[Color("413f44"),Color("82847b"),Color("cbc7ac")],
	"Duna":[Color("53402b"),Color("89933b"),Color("d4d479")],
	"Fulmen":[Color("19294c"),Color("29769f"),Color("62ebff")],
	"Viridia":[Color("237535"),Color("93d92e"),Color("ffef79")],
	"Ferrum":[Color("643821"),Color("c98128"),Color("ffde83")],
	"Ocra":[Color("52462b"),Color("94b836"),Color("ffea70")],
	"Nox":[Color("432786"),Color("b765f6"),Color("ffb9f4")],
	"Abisso":[Color("342467"),Color("9766de"),Color("ffafe3")],
}
var nests := {}
var _painted: Dictionary[Vector2,Transform3D] = {}
var _roots: Dictionary[Vector2i,Transform3D] = {}
var _material := ShaderMaterial.new()
var _plants: MultiMeshInstance3D
var _leaves: ShaderMaterial
var _revision := -1

func _supports_patch(world: Map, cell: Vector2i) -> bool:
	var kind: int = world.cells.get(cell,0)
	if world.planet=="Duna":
		return world.cells.has(cell)
	# On the story route the canyon floor is mostly solid bedrock.
	return kind in [Map.DIRT,Map.STONE] or (world.expedition_world and kind==Map.CORE)

func setup(s: Rush) -> void:
	var world := s.world
	for h in s.hazards:
		if h.seedling:
			nests[h.support] = true
	var rng := RandomNumberGenerator.new()
	# Keep both rows of blades in front of foliage and of the complete hero rig.
	if world.planet!="Concordia":
		for c: Vector2 in world.marsh_grass:
			rng.seed = hash(c)
			var width := 1.14 if rng.randf()<.5 else -1.14
			var basis := Basis.from_scale(Vector3(width,rng.randf_range(.85,1.12),.085))
			_painted[c] = Transform3D(basis,Vector3(c.x,c.y-.045,Flora.GRASS_Z))
	for cell: Vector2i in world.cells:
		if world.planet in ["Duna","Fulmen","Concordia"] or world.practice_world or not _supports_patch(world,cell) or world.cells.has(cell+ABOVE):
			continue
		rng.seed = hash(Vector3i(cell.x,cell.y,Map.SEEDS[world.planet]))
		var density := .45 if cell.y==-1 else .19
		if world.planet=="Nox":
			density = .62 if cell.y==-1 else .46
		if world.planet=="Ferrum":
			density = .42 if cell.y==-1 else .30
		if world.expedition_world:
			density = .32 if cell.y==-1 else .24
		if world.planet=="Viridia":
			density = .94 if cell.y==-1 else .62
		if not nests.has(cell) and (rng.randf() > density or _reserved(s,cell)):
			continue
		var width := rng.randf_range(.62,1.)
		var x := cell.x+.5+rng.randf_range(-.25,.25)*(1.-width)
		if rng.randf()<.5:
			width = -width
		var basis := Basis.from_scale(Vector3(width,rng.randf_range(.78,1.18),.085))
		_roots[cell] = Transform3D(basis,Vector3(x,cell.y+.95,Flora.GRASS_Z))
	_material.shader = preload("res://arcade/rock/grass.gdshader")
	material_override = _material
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = _patch(PALETTES["Cenere" if world.practice_world else world.planet])
	multimesh.instance_count = _roots.size()+_painted.size()
	if world.planet=="Viridia":
		_setup_plants(preload("res://arcade/rock/viridia_plants.png"))
	elif world.planet=="Nox":
		_setup_plants(preload("res://arcade/rock/nox_plants.png"))
	elif world.planet=="Ferrum":
		_setup_plants(preload("res://arcade/rock/ferrum_plants.png"))
	elif world.planet=="Ocra" and not world.practice_world:
		_setup_plants(preload("res://arcade/rock/ocra_plants.png"))
	refresh(world)

func _setup_plants(texture: Texture2D) -> void:
	_plants = MultiMeshInstance3D.new()
	_plants.cast_shadow = SHADOW_CASTING_SETTING_OFF
	var quad := QuadMesh.new()
	quad.subdivide_depth = 5
	quad.center_offset = Vector3(0,.5,0)
	var patches := MultiMesh.new()
	patches.transform_format = MultiMesh.TRANSFORM_3D
	patches.use_custom_data = true
	patches.mesh = quad
	patches.instance_count = _roots.size()
	_plants.multimesh = patches
	_leaves = ShaderMaterial.new()
	_leaves.shader = preload("res://arcade/rock/viridia_plants.gdshader")
	_leaves.set_shader_parameter("plants",texture)
	_leaves.set_shader_parameter("ochre",texture == preload("res://arcade/rock/ocra_plants.png"))
	_leaves.set_shader_parameter("ferrum",texture == preload("res://arcade/rock/ferrum_plants.png"))
	_plants.material_override = _leaves
	add_child(_plants)


func _reserved(s: Rush, cell: Vector2i) -> bool:
	var p := Vector2(cell)+Vector2(.5,1.)
	for h in s.hazards:
		if h.kind!=h.SCORPION and absf(p.x-h.origin.x)<1. and (absf(p.y-h.origin.y)<1. or (h.kind==h.LAVA and p.y<h.origin.y)):
			return true
	for f in s.blobs.fissures:
		if p.distance_to(f.origin)<1.2:
			return true
	return false

func refresh(world: Map) -> void:
	var count := 0
	var plants := 0
	for at: Vector2 in _painted:
		var air := Vector2i(at.floor())
		if Flora.supported(world,air,Flora.GRASS) and not world.liquid.water.has(air):
			multimesh.set_instance_transform(count,_painted[at])
			count += 1
	for cell: Vector2i in _roots.keys():
		# Digging uproots the grass permanently. Covering it only hides it.
		if not _supports_patch(world,cell):
			_roots.erase(cell)
			continue
		if world.cells.has(cell+ABOVE) or world.liquid.water.has(cell+ABOVE):
			continue
		if world.shower(Vector2(cell)+Vector2(.5,1.05)):
			continue
		multimesh.set_instance_transform(count,_roots[cell])
		if _plants and (nests.has(cell) or cell.y < -1 or world.planet in ["Ocra","Ferrum","Nox"]):
			var patch := _roots[cell]
			var seed_value := hash(cell)
			patch.origin.z = Flora.PLANT_Z
			patch.basis = patch.basis.scaled(Vector3(1.38,.85 if nests.has(cell) or seed_value % 3 == 0 else 1.18,1.))
			_plants.multimesh.set_instance_transform(plants,patch)
			_plants.multimesh.set_instance_custom_data(plants,Color((seed_value >> 5) % 3,0,0))
			plants += 1
		count += 1
	if _plants:
		_plants.multimesh.visible_instance_count = plants
	multimesh.visible_instance_count = count
	_revision = world.liquid.revision

func sync(s: Rush) -> void:
	if _revision!=s.world.liquid.revision:
		refresh(s.world)
	if _leaves:
		_leaves.set_shader_parameter("elapsed",s.time)
		_leaves.set_shader_parameter("feet",s.pos-Vector2(0,Rush.HALF.y))
		_leaves.set_shader_parameter("stride",clampf(s.vel.x*.22,-1.,1.))
	_material.set_shader_parameter("elapsed",s.time)
	_material.set_shader_parameter("feet",s.pos-Vector2(0,Rush.HALF.y))
	_material.set_shader_parameter("stride",clampf(s.vel.x*.22,-1.,1.))

func _patch(palette: Array) -> ArrayMesh:
	var mesh_builder := SurfaceTool.new()
	mesh_builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 124
	for front in [false,true]:
		for tuft in 3:
			var x := (tuft-1)*.27+rng.randf_range(-.045,.045)
			var z := .85 if front else -.85
			var height := (.36 if front else .47)*rng.randf_range(.72,1.1)
			for i in 7:
				var spread := (i-3)/3.
				var tip := height*(1.-.35*absf(spread))*rng.randf_range(.72,1.15)
				var root := Vector3(x+spread*.075,rng.randf_range(-.023,.024),z+rng.randf_range(-.07,.07))
				var lean := spread*.145+rng.randf_range(-.036,.036)
				var shade := rng.randf_range(.73,1.06)
				# Two tapered segments, with fixed roots and flexible tips.
				for k in [0,1,2, 2,1,3, 2,3,4]:
					var t: float = [0.,0.,.55,.55,1.][k]
					var side: float = [-.017,.017,-.022,.022,0.][k]
					mesh_builder.set_color(palette[k>>1]*shade)
					mesh_builder.set_uv(Vector2(t,root.x))
					mesh_builder.add_vertex(root+Vector3(lean*t*t+side,tip*t,0.))
	return mesh_builder.commit()
