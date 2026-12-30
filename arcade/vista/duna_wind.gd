extends Node3D

const Storm = preload("res://arcade/duna_storm.gd")
const Wind = preload("res://arcade/vista/duna_wind.gdshader")
var sheets: Array[MeshInstance3D] = []

func _ready() -> void:
	_sheet(Rect2(-13.,0.,26.,7.),-1.6)
	_sheet(Storm.TUNNEL,-.75)
	_sheet(Storm.COLUMN,-.75)

func _sheet(area: Rect2, depth: float) -> void:
	var plane := MeshInstance3D.new()
	var shape := QuadMesh.new()
	shape.size = area.size
	plane.mesh = shape
	var mat := ShaderMaterial.new()
	mat.shader = Wind
	mat.set_shader_parameter("mode",sheets.size())
	mat.set_shader_parameter("span",area.size)
	mat.set_shader_parameter("inset",Storm.JET_INSET if sheets.size()==1 else Storm.COLUMN_INSET)
	plane.material_override = mat
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plane.position = Vector3(area.get_center().x,area.get_center().y,depth)
	add_child(plane)
	sheets.append(plane)

func sync(x: float,t: float) -> void:
	sheets[0].position.x = x
	var gust := Storm.force(t)
	var warning := Storm.warning(t)
	for plane in sheets:
		plane.visible = plane!=sheets[0] or gust+warning>0.
		var mat: ShaderMaterial = plane.material_override
		mat.set_shader_parameter("clock",t)
		mat.set_shader_parameter("front",Storm.front(t))
		mat.set_shader_parameter("gust",gust)
		mat.set_shader_parameter("warning",warning)
