extends Node3D
## Volumes from the arcade simulation. The rear layer is occluded by
## actors, while a second thin veil and the particles pass in front of them.

enum Medium { FALL, GAS }
const SURFACES := [preload("res://arcade/rock/cascade.gdshader"), preload("res://arcade/rock/vapor.gdshader")]
const MOTES := preload("res://arcade/rock/motes.gdshader")
const Liquid = preload("res://arcade/rock/fluid_surface.gd")
const GasPocket = preload("res://arcade/gas_pocket.gd")
const GasBurst = preload("res://arcade/gas_burst.gd")
const Facets = preload("res://arcade/vista/facets.gd")
const BEND := .21

class Zone extends Node3D:
	var area: Rect2
	var sheet := QuadMesh.new()
	var spray: MeshInstance3D
	var spring: MeshInstance3D
	var offsets := Vector3.ZERO
	var medium := ShaderMaterial.new()
	var motes := ShaderMaterial.new()
	var gas: GasPocket
	var gas_texture: ImageTexture
	var gas_revision := 0

var _zones: Array[Zone] = []
var _bursts: Dictionary[GasBurst,Zone] = {}
var _particles: ArrayMesh
var _liquid := Liquid.new()
var _stone := StandardMaterial3D.new()


func setup(world) -> void:
	_particles = spray_mesh()
	_stone.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_stone.vertex_color_use_as_albedo = true
	_stone.vertex_color_is_srgb = true
	_stone.cull_mode = BaseMaterial3D.CULL_DISABLED
	add_child(_liquid)
	_liquid.setup(world.liquid.water, world.liquid.kinds, world.cells)
	for area in world.falls:
		var zone := _build(area, Medium.FALL)
		zone.medium.set_shader_parameter("bend",BEND)
		zone.spring = _spring(zone,world.planet)
	update_terrain(world)
	for i in world.gas_zones.size():
		var cloud := _build(world.gas_zones[i], Medium.GAS, world.site.gas_kinds[i]==2)
		cloud.gas = world.pockets[i]


func update_terrain(world) -> void:
	_liquid.terrain_changed()
	for i in world.falls.size():
		var zone := _zones[i]
		if zone.area!=world.falls[i]:
			_fit(zone,world.falls[i],Medium.FALL)
		if zone.offsets!=world.fall_offsets[i]:
			zone.offsets = world.fall_offsets[i]
			zone.medium.set_shader_parameter("floor_offsets",zone.offsets)
			zone.motes.set_shader_parameter("floor_offsets",zone.offsets)


func _update_gas(zone: Zone) -> void:
	if not zone.gas_texture:
		zone.gas_texture = ImageTexture.create_from_image(zone.gas.mask)
		for material in [zone.medium,zone.motes]:
			material.set_shader_parameter("density_mask",zone.gas_texture)
	else:
		zone.gas_texture.update(zone.gas.mask)
	zone.gas_revision = zone.gas.revision

func sync_bursts(bursts: Array[GasBurst], world, terrain_changed: bool) -> void:
	for old: GasBurst in _bursts.keys():
		if not bursts.has(old):
			var expired := _bursts[old]
			_zones.erase(expired)
			_bursts.erase(old)
			expired.queue_free()
	for burst in bursts:
		if not _bursts.has(burst):
			var half := Vector2.ONE*burst.radius
			_bursts[burst] = _build(Rect2(burst.center-half,2.*half),Medium.GAS,burst.color==2)
			if burst.color==GasBurst.SCORPION:
				_bursts[burst].medium.set_shader_parameter("scorpion",true)
				var base := Color(GasBurst.PETROL)
				var glint := Color(GasBurst.AQUA)
				_bursts[burst].medium.set_shader_parameter("petrol",Vector3(base.r,base.g,base.b))
				for layer in [_bursts[burst].medium,_bursts[burst].motes]:
					layer.set_shader_parameter("scorpion_glint",Vector3(glint.r,glint.g,glint.b))
				_bursts[burst].motes.set_shader_parameter("scorpion",true)
		var zone := _bursts[burst]
		if not zone.gas_texture or terrain_changed:
			# Clip the temporary volume against the same walls as its area of effect.
			const RES := 48
			var mask := Image.create_empty(RES,RES,false,Image.FORMAT_R8)
			for y in RES:
				for x in RES:
					var p := zone.area.position+(Vector2(x,y)+Vector2(.5,.5))*zone.area.size/RES
					if burst.covers(world,p):
						mask.set_pixel(x,y,Color.WHITE)
			if zone.gas_texture:
				zone.gas_texture.update(mask)
			else:
				zone.gas_texture = ImageTexture.create_from_image(mask)
				for material in [zone.medium,zone.motes]:
					material.set_shader_parameter("density_mask",zone.gas_texture)
		var fade := 1. if burst.color==GasBurst.SCORPION else 1.-smoothstep(GasBurst.LIFETIME-1.6,GasBurst.LIFETIME,burst.age)
		var spread := smoothstep(0.,.44,burst.age)
		zone.medium.set_shader_parameter("spread",spread)
		zone.medium.set_shader_parameter("opacity",fade)
		zone.motes.set_shader_parameter("opacity",fade*spread)


func sync(t: float, camera_center: Vector2, revision: int = 0) -> void:
	# All effects share the simulation clock, including when paused.
	_liquid.sync(t, revision)
	var view := Rect2(camera_center - Vector2(13,8), Vector2(26,16))
	for zone in _zones:
		var active := view.intersects(zone.area)
		if zone.visible != active:
			zone.visible = active
		if active:
			if zone.gas and zone.gas_revision!=zone.gas.revision:
				_update_gas(zone)
			zone.medium.set_shader_parameter("clock", t)
			zone.motes.set_shader_parameter("clock", t)


func _build(area: Rect2, kind: Medium, pink := false) -> Zone:
	var zone := Zone.new()
	add_child(zone)
	_zones.append(zone)

	zone.medium.shader = SURFACES[kind]
	_zone_mesh(zone, zone.sheet, zone.medium, -1.32)
	_zone_mesh(zone, zone.sheet, zone.medium, 1.15)

	zone.motes.shader = MOTES
	zone.motes.set_shader_parameter("kind", kind)
	zone.motes.render_priority = 1
	if kind == Medium.GAS:
		zone.medium.set_shader_parameter("pink", pink)
		zone.motes.set_shader_parameter("pink", pink)
	zone.spray = _zone_mesh(zone, _particles, zone.motes, 1.3)
	_fit(zone,area,kind)
	return zone


func _fit(zone: Zone, area: Rect2, kind: Medium) -> void:
	zone.area = area
	zone.position = Vector3(area.get_center().x,area.get_center().y,0)
	if zone.spring:
		# The centre descends when the floor breaks. The opening stays at the roof.
		zone.spring.position.y = area.size.y*.5
	var margin: Vector2 = [Vector2(1.95,.6),Vector2(.96,.96)][kind]
	var size := area.size+margin
	zone.sheet.size = size
	zone.medium.set_shader_parameter("span",area.size)
	zone.motes.set_shader_parameter("span",area.size)
	zone.spray.custom_aabb = AABB(Vector3(-size.x*.5,-size.y*.5,-.6),Vector3(size.x,size.y,1.2))


func _spring(zone: Zone, planet: String) -> MeshInstance3D:
	# Cross sections of the split in the rear wall (x, upper edge, lower edge).
	var cuts := PackedVector3Array([
		Vector3(-1.56,-.30,-.30),Vector3(-1.20,.02,-.05),Vector3(-.92,.10,-.04),
		Vector3(-.71,.13,-.20),Vector3(-.47,.26,-.16),Vector3(-.09,.18,-.26),
		Vector3(.26,.30,-.21),Vector3(.66,.16,-.18),Vector3(.84,.13,-.05),
		Vector3(1.06,.27,.15),Vector3(1.38,.26,.20),Vector3(1.66,.47,.47)])
	var face := Color("392941") if planet in ["Ocra","Ferrum"] else Color("171940" if planet=="Abisso" else "142843")
	var random := RandomNumberGenerator.new()
	random.seed = hash(zone.area.get_center())
	var g := Facets.new()
	g.shade = 0.
	var prev := PackedVector3Array()
	for i in cuts.size():
		var cut := cuts[i]
		var tilt := random.randf_range(-.045,.045)
		var width := clampf(1.5-absf(cut.x),0.,1.)
		var crown := Vector3(cut.x,cut.y+tilt,.02)
		var base := Vector3(cut.x,cut.z+tilt,.02)
		var ridge := crown+Vector3(.07,random.randf_range(.07,.19),.16)*width
		var sill := base+Vector3(-.06,random.randf_range(-.19,-.08),.21)*width
		var row := PackedVector3Array([ridge,crown,base,sill])
		if i>0:
			var wet := 1.-smoothstep(.48,1.19,absf((cut.x+prev[2].x)*.5))
			g.tri(prev[0],ridge,crown,face*random.randf_range(.56,.93))
			g.tri(prev[0],crown,prev[1],face.lerp(Color("1d536a"),wet*.38))
			g.face(prev[1],crown,base,prev[2],Color("050518"))
			var glint := base.lerp(sill,.22)
			g.tri(prev[2],base,glint,face.lerp(Color("93ebef"),wet))
			g.tri(prev[2],glint,sill,face.lerp(Color("428ca1"),wet*.87))
			g.tri(prev[2],sill,prev[3],face.lerp(Color("255473"),wet*.64))
		# Two hairline offshoots tie the opening into the larger rock planes.
		if i==2 or i==9:
			var start := crown if i==2 else base
			var dir := -1. if i==2 else 1.
			var elbow := start+Vector3(.20*dir,-.22*dir,.19)
			var edge := elbow+Vector3(.026,0.,0.)
			var ink := Color("0d0b21")
			g.face(start,start+Vector3(.10,0.,0.),edge,elbow,ink)
			g.tri(elbow,edge,elbow+Vector3(-.04,-.31*dir,0.),ink)
		prev = row
	var opening := g.finish(zone,"Spring",_stone)
	opening.position = Vector3(-BEND,zone.area.size.y*.5,-3.39)
	opening.scale.x = zone.area.size.x/1.4
	return opening


func _zone_mesh(zone: Zone, mesh: Mesh, material: ShaderMaterial, z: float) -> MeshInstance3D:
	var plane := MeshInstance3D.new()
	plane.mesh = mesh
	plane.material_override = material
	plane.position.z = z
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zone.add_child(plane)
	return plane


static func spray_mesh() -> ArrayMesh:
	# One shared set of quads. Each carries four independent seeds. Their
	# trajectories are evaluated in the vertex shader without CPU simulation.
	var batch := SurfaceTool.new()
	var random := RandomNumberGenerator.new()
	random.seed = 225
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 42:
		var seed_color := Color(random.randf(), random.randf(), random.randf(), random.randf())
		for p: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE,
				Vector2.ZERO, Vector2.ONE, Vector2.DOWN]:
			batch.set_color(seed_color)
			batch.set_uv(p)
			batch.add_vertex(Vector3(p.x-.5, p.y-.5, 0))
	return batch.commit()
