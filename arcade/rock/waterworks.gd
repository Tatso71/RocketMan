extends Node3D
## Volumes from the arcade simulation. The rear layer is occluded by
## actors, while a second thin veil and the particles pass in front of them.

enum Medium { FALL, GAS }
const SURFACES := [preload("res://arcade/rock/cascade.gdshader"), preload("res://arcade/rock/vapor.gdshader")]
const MOTES := preload("res://arcade/rock/motes.gdshader")
const Liquid = preload("res://arcade/rock/fluid_surface.gd")

class Zone extends Node3D:
	var area: Rect2
	var medium := ShaderMaterial.new()
	var motes := ShaderMaterial.new()

var _zones: Array[Zone] = []
var _particles: ArrayMesh
var _liquid := Liquid.new()


func setup(falls: Array[Rect2], water: Dictionary, gas_zones: Array[Rect2], kinds: Dictionary) -> void:
	_particles = _spray_mesh()
	add_child(_liquid)
	_liquid.setup(water, kinds)
	for area in falls:
		_build(area, Medium.FALL)
	for i in gas_zones.size():
		_build(gas_zones[i], Medium.GAS, i%2 == 1)


func sync(t: float, camera_center: Vector2, revision: int = 0) -> void:
	# All effects share the simulation clock, including when paused.
	_liquid.sync(t, revision)
	var view := Rect2(camera_center - Vector2(13,8), Vector2(26,16))
	for zone in _zones:
		var active := view.intersects(zone.area)
		if zone.visible != active:
			zone.visible = active
		if active:
			zone.medium.set_shader_parameter("clock", t)
			zone.motes.set_shader_parameter("clock", t)


func _build(area: Rect2, kind: Medium, pink := false) -> void:
	var zone := Zone.new()
	zone.area = area
	zone.position = Vector3(area.get_center().x, area.get_center().y, 0)
	add_child(zone)
	_zones.append(zone)

	var sheet := QuadMesh.new()
	var margin: Vector2 = [Vector2(1.95,.6),Vector2(.96,.96)][kind]
	sheet.size = area.size + margin
	zone.medium.shader = SURFACES[kind]
	zone.medium.set_shader_parameter("span", area.size)
	_zone_mesh(zone, sheet, zone.medium, -1.32)
	_zone_mesh(zone, sheet, zone.medium, 1.15)

	zone.motes.shader = MOTES
	zone.motes.set_shader_parameter("span", area.size)
	zone.motes.set_shader_parameter("kind", kind)
	zone.motes.render_priority = 1
	if kind == Medium.GAS:
		zone.medium.set_shader_parameter("pink", pink)
		zone.motes.set_shader_parameter("pink", pink)
	var spray := _zone_mesh(zone, _particles, zone.motes, 1.3)
	spray.custom_aabb = AABB(Vector3(-sheet.size.x*.5, -sheet.size.y*.5, -.6),
			Vector3(sheet.size.x, sheet.size.y, 1.2))


func _zone_mesh(zone: Zone, mesh: Mesh, material: ShaderMaterial, z: float) -> MeshInstance3D:
	var plane := MeshInstance3D.new()
	plane.mesh = mesh
	plane.material_override = material
	plane.position.z = z
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zone.add_child(plane)
	return plane


func _spray_mesh() -> ArrayMesh:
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
