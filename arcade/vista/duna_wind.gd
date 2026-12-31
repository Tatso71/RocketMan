extends Node3D

const Storm = preload("res://arcade/duna_storm.gd")
const Wind = preload("res://arcade/vista/duna_wind.gdshader")
var storm: Storm
var cells: Dictionary
var sheets: Array[MeshInstance3D] = []

func _ready() -> void:
	_sheet(Rect2(-13.,0.,26.,7.),-1.6)

func configure(network: Storm, terrain: Dictionary) -> void:
	storm = network
	cells = terrain
	for jet in storm.jets:
		_sheet(jet.area,-.75,jet)

func _sheet(area: Rect2, depth: float, jet: Storm.Jet = null) -> void:
	var plane := MeshInstance3D.new()
	var shape := QuadMesh.new()
	shape.size = area.size
	plane.mesh = shape
	var mat := ShaderMaterial.new()
	mat.shader = Wind
	if jet:
		mat.set_shader_parameter("mode",1 if jet.axis.x else 2)
		mat.set_shader_parameter("reverse_flow",jet.axis.x>0 or jet.axis.y<0)
		mat.set_shader_parameter("inset",jet.inset)
		mat.set_shader_parameter("lane_offset",jet.offset)
	mat.set_shader_parameter("span",area.size)
	plane.material_override = mat
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plane.position = Vector3(area.get_center().x,area.get_center().y,depth)
	add_child(plane)
	sheets.append(plane)

func sync(x: float,t: float) -> void:
	sheets[0].position.x = x
	if not storm:
		sheets[0].visible = false
		return
	var gust := Storm.force(t,storm.period)
	var warning := Storm.warning(t,storm.period)
	for i in sheets.size():
		var plane := sheets[i]
		plane.visible = plane!=sheets[0] or gust+warning>0.
		var mat: ShaderMaterial = plane.material_override
		if i>0:
			var jet := storm.jets[i-1]
			jet.trace(cells)
			mat.set_shader_parameter("stops",jet.stops)
		mat.set_shader_parameter("clock",t)
		mat.set_shader_parameter("front",Storm.front(t,storm.period))
		mat.set_shader_parameter("gust",gust)
		mat.set_shader_parameter("warning",warning)
