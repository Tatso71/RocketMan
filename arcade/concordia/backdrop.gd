extends Node3D

# The three planes share a single opaque quad behind the terrain.
const PANORAMA = preload("res://arcade/concordia/backdrop.gdshader")
const LANDING_X := preload("res://arcade/burrow.gd").SHAFT
var material := ShaderMaterial.new()

func _ready() -> void:
	var plane := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(48.,24.)
	quad.center_offset = Vector3(0.,11.,-34.)
	material.shader = PANORAMA
	material.set_shader_parameter("sky",preload("res://arcade/concordia/sky.png"))
	material.set_shader_parameter("ridge",preload("res://arcade/concordia/ridge.png"))
	material.set_shader_parameter("valley",preload("res://arcade/concordia/valley.png"))
	plane.mesh = quad
	plane.material_override = material
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plane)

func sync(camera_center: Vector2, _t: float) -> void:
	position.x = camera_center.x
	material.set_shader_parameter("travel",camera_center.x-LANDING_X)
