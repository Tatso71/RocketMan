extends Node3D
const Rumble = preload("res://arcade/rimbombo.gd")
const SHEET = preload("res://arcade/album/stickers/rimbombo_cube.png")
var poses: Array[MeshInstance3D] = []

# Silhouettes in the original sticker sheet, preserving the aspect of each pose.
func pose(coords: PackedInt32Array, width: float, tilt := 0.) -> void:
	var points := PackedVector2Array()
	for i in range(0,coords.size(),2):
		points.append(Vector2(coords[i],coords[i+1]))
	var vertices := PackedVector3Array()
	var uv := PackedVector2Array()
	var bounds := Rect2(points[0],Vector2.ZERO)
	for p in points:
		bounds = bounds.expand(p)
	for p in points:
		var v := ((p-bounds.get_center())*Vector2(1,-1)).rotated(tilt)*width/bounds.size.x
		vertices.append(Vector3(v.x,v.y,0))
		uv.append(p/Vector2(SHEET.get_size()))
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_TEX_UV] = uv
	data[Mesh.ARRAY_INDEX] = Geometry2D.triangulate_polygon(points)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var part := MeshInstance3D.new()
	part.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://arcade/cast/rimbombo.gdshader")
	mat.set_shader_parameter("sheet",SHEET)
	mat.set_shader_parameter("dormant",poses.is_empty())
	part.material_override = mat
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	poses.append(part)

func _init() -> void:
	# Single-cell rock, airborne shell, open furnace, exhausted and fleeing.
	pose(PackedInt32Array([188,327,197,311,331,311,342,323,344,441,335,452,199,452,188,444]),1.)
	pose(PackedInt32Array([1195,252,1206,206,1237,169,1261,166,1370,195,1385,210,1376,278,1368,278,1363,322,1353,335,1344,361,1338,341,1321,335,1301,363,1297,333,1252,322,1237,353,1226,327,1231,309,1209,312,1187,335,1189,314,1193,296]),.99)
	pose(PackedInt32Array([73,736,96,676,146,622,175,622,312,643,327,659,311,713,287,727,281,768,310,777,305,807,330,813,351,877,323,840,302,838,276,854,220,856,204,895,195,855,103,826,81,837,59,874,67,824,84,807,93,774]),1.35)
	pose(PackedInt32Array([638,805,662,727,726,681,866,715,878,729,867,815,881,820,914,876,870,848,857,874,812,876,800,901,773,872,695,869,658,847,641,865,598,860,618,832,650,819]),1.31)
	pose(PackedInt32Array([1127,730,1149,668,1164,659,1190,656,1260,665,1310,680,
		1324,698,1308,761,1294,757,1302,773,1293,802,1308,836,1286,819,
		1247,814,1244,844,1224,821,1212,808,1181,803,1171,822,1164,800,
		1148,808,1116,824,1126,793,1142,785,1120,775,1126,742,1143,737]),1.08)

func sync(r: Rumble,t: float) -> void:
	var index := 0
	match r.state:
		Rumble.State.LEAP: index = 1
		Rumble.State.SCREAM: index = 2
		Rumble.State.STUN: index = 3
		Rumble.State.SEARCH,Rumble.State.RUN: index = 4
		Rumble.State.BURROW: index = 1 if r.age<.14 else 0
	for i in poses.size():
		poses[i].visible = i==index
	var part := poses[index]
	var size := Vector2.ONE
	var angle := 0.
	var shift := Vector2.ZERO
	var facing := r.facing
	match index:
		0:
			facing = 1.
			size.y = 1.1
			var charge := float(r.plates)
			if r.state==Rumble.State.HIDDEN and r.plates>0:
				charge -= 1.-smoothstep(0.,.4,r.quiet_left)
			part.material_override.set_shader_parameter("charge",charge)
			part.material_override.set_shader_parameter("pulse",.28+.72*pow(.5+.5*sin(t*TAU/5.),2.))
			var vibration := .035 if r.state==Rumble.State.WARN else r.shake*.14
			shift.x = sin(t*96.)*vibration
			shift.y = absf(sin(t*51.))*vibration
		1:
			angle = -.22*sin(r.age*8.)
			size.y += .19*sin(PI*smoothstep(0.,.43,r.age))
		2:
			var blast := sin(r.age*29.)*exp(-r.age*6.)
			size = Vector2(1.+.13*blast,.86-.15*blast)
			shift.y = size.y*.63-.47
			angle = -.07*blast
		3:
			angle = sin(r.age*18.)*.09*exp(-r.age*2.)
			shift.y = -.025
		4:
			var step := sin(r.age*PI/Rumble.STRIDE) if r.state==Rumble.State.RUN else 0.
			angle = .12*step
			shift.y = .09*absf(step)+.035
	part.scale = Vector3(size.x*facing,size.y,1.)
	part.rotation.z = angle*facing
	part.position = Vector3(shift.x,shift.y,.2)
