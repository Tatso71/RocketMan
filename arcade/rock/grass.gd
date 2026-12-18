extends MultiMeshInstance3D
## One two-sided patch per exposed ledge. Y points up in the burrow.
const Map = preload("res://arcade/burrow.gd")
const Rush = preload("res://arcade/rush.gd")
const ABOVE := Vector2i(0,1)
const PALETTES := {
	"Ocra":[Color("52462b"),Color("94b836"),Color("ffea70")],
	"Viridia":[Color("134052"),Color("16c993"),Color("caff85")],
	"Nox":[Color("342467"),Color("9766de"),Color("ffafe3")],
}
var _roots: Dictionary[Vector2i,Transform3D] = {}
var _material := ShaderMaterial.new()
var _revision := -1

func setup(s: Rush) -> void:
	var world := s.world
	var rng := RandomNumberGenerator.new()
	for cell: Vector2i in world.cells:
		if world.practice_world or world.cells[cell] not in [Map.DIRT,Map.STONE] or world.cells.has(cell+ABOVE):
			continue
		rng.seed = hash(Vector3i(cell.x,cell.y,Map.SEEDS[world.planet]))
		if rng.randf() > (.45 if cell.y==-1 else .19) or _reserved(s,cell):
			continue
		var width := rng.randf_range(.62,1.)
		var x := cell.x+.5+rng.randf_range(-.25,.25)*(1.-width)
		if rng.randf()<.5:
			width = -width
		var basis := Basis.from_scale(Vector3(width,rng.randf_range(.78,1.18),1.))
		_roots[cell] = Transform3D(basis,Vector3(x,cell.y+.95,0.))
	_material.shader = preload("res://arcade/rock/grass.gdshader")
	material_override = _material
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = _patch(PALETTES[Map.biome(world.planet)])
	multimesh.instance_count = _roots.size()
	refresh(world)

func _reserved(s: Rush, cell: Vector2i) -> bool:
	var p := Vector2(cell)+Vector2(.5,1.)
	for h in s.hazards:
		if absf(p.x-h.origin.x)<1. and (absf(p.y-h.origin.y)<1. or (h.kind==h.LAVA and p.y<h.origin.y)):
			return true
	for f in s.blobs.fissures:
		if p.distance_to(f.origin)<1.2:
			return true
	return false

func refresh(world: Map) -> void:
	var count := 0
	for cell: Vector2i in _roots.keys():
		# Digging uproots the grass permanently. Covering it only hides it.
		if world.cells.get(cell) not in [Map.DIRT,Map.STONE]:
			_roots.erase(cell)
			continue
		if world.cells.has(cell+ABOVE) or world.liquid.water.has(cell+ABOVE):
			continue
		if world.shower(Vector2(cell)+Vector2(.5,1.05)):
			continue
		multimesh.set_instance_transform(count,_roots[cell])
		count += 1
	multimesh.visible_instance_count = count
	_revision = world.liquid.revision

func sync(s: Rush) -> void:
	if _revision!=s.world.liquid.revision:
		refresh(s.world)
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
