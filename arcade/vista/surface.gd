extends Node3D

const Facets = preload("res://arcade/vista/facets.gd")
const Cabin = preload("res://arcade/vista/cabin.gd")
const SKY := preload("res://arcade/vista/ocra_sky.gdshader")
const CANYON := preload("res://arcade/vista/canyon.gdshader")

var _sky := MeshInstance3D.new()
var _atmosphere := ShaderMaterial.new()
var _wind := ShaderMaterial.new()
var _layers: Array[Node3D] = []
var _rng := RandomNumberGenerator.new()
var cabin := Cabin.new()


var _planet := "Ocra"
var _training := false

func setup(planet := "Ocra",training := false,side_access := false) -> void:
	planet = "Ocra" if planet=="Ferrum" else planet
	_planet = planet
	_training = training
	_rng.seed = 7331482
	var window := QuadMesh.new()
	window.size = Vector2(36,16)
	_atmosphere.shader = SKY
	if training:
		_atmosphere.shader = preload("res://arcade/vista/training_sky.gdshader")
	elif planet!="Ocra":
		_atmosphere.shader = preload("res://arcade/vista/night.gdshader")
		_atmosphere.set_shader_parameter("nox",planet=="Nox")
	_sky.mesh = window
	_sky.material_override = _atmosphere
	_sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sky)
	if training:
		var landscape := preload("res://arcade/vista/cenere.gd").new()
		for layer in 3:
			_layers.append(landscape.build(self,layer))
		_ash_rubble()
	else:
		_canyon()
		if planet=="Ocra":
			_scrub()
	cabin.build(self,true,training,side_access)
	follow(Vector2.ZERO,0)


func follow(camera_center: Vector2, t: float) -> void:
	var x := camera_center.x
	_sky.position = Vector3(x*0.945,7.99,-34)
	_atmosphere.set_shader_parameter("clock",t)
	if _planet=="Ocra" and not _training:
		_wind.set_shader_parameter("clock",t)
	_layers[0].position.x = x*0.87
	_layers[1].position.x = x*0.73
	_layers[2].position.x = x*0.49
	cabin.animate(t)


func _formation(g: Facets,label: String,haze: float) -> MeshInstance3D:
	var material := ShaderMaterial.new()
	material.shader = CANYON
	material.set_shader_parameter("haze",haze)
	material.set_shader_parameter("night",_planet!="Ocra")
	material.set_shader_parameter("nox",_planet=="Nox")
	return g.finish(self,label,material)


func _canyon() -> void:
	var g := Facets.new()
	g.shade = 0.39
	for i in range(-9,10):
		var x := i*2.7
		var h := _rng.randf_range(0.9,1.8)
		_butte(g,Vector3(x,0,-28),3.1,h*0.77 if absf(x-4)<2 else h,Color("ebacca"))
		if absf(x-4)>2:
			_butte(g,Vector3(x+1.5,0,-26),0.42,_rng.randf_range(1.4,2.38),Color("dda0bd"))
	_layers.append(_formation(g,"Distant spires",0.48))
	g.shade = 0.65
	for i in range(-9,10):
		var x := i*3.2
		_butte(g,Vector3(x,0,-21),3.9,_rng.randf_range(0.67,1.33),Color("e99184"))
	for entry: Vector3 in [Vector3(-19,2.6,3),Vector3(-16,1.1,2.1),Vector3(-11,2.45,1.94),
			Vector3(-3.1,0.5,2.05),Vector3(-2.61,0.35,1.89),Vector3(-1.26,2.0,2.68),
			Vector3(6.6,1.8,1.62),Vector3(7.86,0.89,2.36),Vector3(9.0,0.29,1.9),
			Vector3(13.46,2.7,2.52),Vector3(17.2,0.8,1.77),Vector3(19.2,1.7,3.04)]:
		_butte(g,Vector3(entry.x,0,-18),entry.y,entry.z,Color("d76f5a"))
		if entry.y>1.5:
			for j in 3:
				var x := entry.x+entry.y*(j*0.24-0.18)
				_butte(g,Vector3(x,0,-16.92),0.34+0.125*j,entry.z*(0.78-j*0.072),Color("e27b5e"))
	_layers.append(_formation(g,"Sunlit mesas",0.26))
	g.shade = 0.6
	for i in range(-11,12):
		var x := i*3.0
		_butte(g,Vector3(x,0,-12),3.45,_rng.randf_range(0.28,0.93),Color("ea9465"))
		_butte(g,Vector3(x-1,0,-9),3.46,_rng.randf_range(0.17,0.46),Color("ffb472"))
	_layers.append(_formation(g,"Alluvial fans",0.12))


func _butte(g: Facets,p: Vector3,r: float,h: float,col: Color) -> void:
	# Uneven erosion around the base, steep columns at the rim.
	var shape := [Vector2(1.86,-0.04),Vector2(1.46,0.24),Vector2(0.77,0.49),
		Vector2(0.62,0.57),Vector2(0.59,0.61),Vector2(0.56,0.78),
		Vector2(0.49,0.805),Vector2(0.45,0.93),Vector2(0.38,1.0)]
	var bands := [1.0,0.94,1.08,0.94,1.09,0.91,1.11,1.0,1.20]
	var previous := PackedVector3Array()
	var tilt := _rng.randf_range(-0.09,0.09)
	var count := 15 if r>1.3 else 9
	var crown := _rng.randf_range(0.85,1.24)
	var band_height := _rng.randf_range(0.77,1.29)
	var erosion := PackedFloat32Array()
	for j in count:
		erosion.append(_rng.randf_range(0.86,1.08))
	for i in shape.size():
		var level: Vector2 = shape[i]
		var row := PackedVector3Array()
		for j in count:
			var angle := PI*(float(j)/(count-1)-0.5)
			var radius := r*level.x*erosion[j]*_rng.randf_range(0.93,1.07)*lerpf(1,crown,level.y)
			var y := (level.y + (band_height-1)*level.y*(1.0-level.y)+_rng.randf_range(-0.018,0.018))*h
			row.append(p+Vector3(sin(angle)*radius+y*tilt,y,cos(angle)*radius*0.49))
			if i>0 and j>0:
				var tint := col.lerp(Color("ffbd91"),0.35 if i<4 else 0.0)
				g.face(previous[j-1],previous[j],row[j],row[j-1],tint*float(bands[i]))
				if i==shape.size()-1:
					g.tri(row[j-1],row[j],p+Vector3(tilt*h,0.98*h,0),Color("ffbe90"))
		previous = row


func _scrub() -> void:
	var g := Facets.new()
	for patch: Vector3 in [Vector3(-10,1.28,0),Vector3(-10.68,0.54,1),
			Vector3(-8.99,0.46,1),Vector3(-3.31,0.66,0),Vector3(-2.11,1.4,1),
			Vector3(-1.1,0.93,1),Vector3(4.93,0.62,0),Vector3(10.32,1.05,1)]:
		_plant(g,Vector3(patch.x,0,-4.0 if patch.x>10 else -6.45),patch.y,patch.z>0)
	for i in range(12,48):
		for s in [-1,1]:
			if _rng.randf()>0.25:
				_plant(g,Vector3(i*s+_rng.randf(),0,-5),_rng.randf_range(0.34,1.56),i%3==0)
	_wind.shader = CANYON
	_wind.set_shader_parameter("wind",true)
	g.finish(self,"Fan palms",_wind)
	for i in 172:
		var x := _rng.randf_range(-38,38)
		var r := _rng.randf_range(0.04,0.235)
		_outcrop(g,Vector3(x,0,-6),r,r*_rng.randf_range(0.35,0.99))
	for data: Vector3 in [Vector3(-11.1,0.45,0.23),Vector3(-2.08,1.32,0.68),
			Vector3(-1.12,0.54,0.33),Vector3(6.75,0.68,0.29),Vector3(9.1,1.27,0.72),
			Vector3(11.25,1.41,1.87),Vector3(-17.4,1.96,1.45),Vector3(20.8,1.6,0.74),
			Vector3(-25.8,1.7,1.1),Vector3(-29,1.92,1.81),Vector3(28,1.96,1.48),
			Vector3(-33.7,2.38,1.69),Vector3(31.3,1.1,0.64),Vector3(34,0.75,0.77)]:
		_outcrop(g,Vector3(data.x,0,-5),data.y,data.z)
		for i in 4:
			var x := data.x+data.y*_rng.randf_range(-1.3,1.3)
			var r := data.y*_rng.randf_range(0.12,0.45)
			_outcrop(g,Vector3(x,0,-4.48),r,r*_rng.randf_range(0.48,0.81))
	_formation(g,"Red stone",0.0)


func _ash_rubble() -> void:
	# Fixed to the surface behind the playable blocks, clear of the pad and ladder.
	var g := Facets.new()
	g.sun = Vector3(-1.,.36,.1).normalized()
	g.shade = .74
	for span: Vector2 in [Vector2(-28.,-11.1),Vector2(-2.95,21.)]:
		var x := span.x
		while x<span.y:
			var scale := _rng.randf_range(.27,.83)
			for i in 12:
				var r := scale*_rng.randf_range(.09,.36) if i else scale
				var offset := _rng.randf_range(-1.65,1.65)*scale if i else 0.
				var cx := clampf(x+offset,span.x+r,span.y-r)
				var h := r*_rng.randf_range(.38,.82)
				var z := -3.2 if i else -4.4
				_outcrop(g,Vector3(cx,-.025,z),r,h)
			x += scale*2.+_rng.randf_range(.32,1.15)
	_formation(g,"Cenere scree",0.)


func _outcrop(g: Facets,p: Vector3,r: float,h: float) -> void:
	var col := Color("354561").lerp(Color("85859a"),_rng.randf()) if _training else Color("bd4627").lerp(Color("f78335"),_rng.randf())
	var cap := col.lerp(Color("ffddba"),.52) if _training else Color("ffb455")
	var count := 9 if r > 0.32 else 4
	var brim := p + Vector3(_rng.randf_range(-0.19,0.19)*r,h,0.05)
	var prev := PackedVector3Array()
	for j in count:
		var dir := PI*float(j)/(count-1)
		var side := Vector3(cos(dir)*r,0,sin(dir)*minf(0.72,r))
		var row := PackedVector3Array([
			p+side+Vector3.DOWN*0.04,
			p+side*_rng.randf_range(0.75,0.97)+Vector3.UP*h*_rng.randf_range(0.35,0.66),
			brim+side*_rng.randf_range(0.45,0.76)-Vector3.UP*h*_rng.randf_range(0.06,0.21)])
		if j>0:
			g.face(prev[0],row[0],row[1],prev[1],col*0.92)
			g.face(prev[1],row[1],row[2],prev[2],col)
			g.tri(prev[2],row[2],brim,cap)
		prev = row


func _plant(g: Facets,p: Vector3,h: float,gold: bool) -> void:
	var c := Color("ffba0a") if gold else Color("e34717")
	for i in range(-2,3):
		var dir := Vector3(i*0.24,_rng.randf_range(0.9,1.1)-0.21*absi(i),i*0.12)*h
		var q := p+dir*0.68
		g.tube(p,q,h*0.046,h*0.026,c*0.76,5)
		for j in range(-1,2):
			var axis := dir*0.33 + Vector3(j*0.16,-absi(j)*0.1,0.0)*h
			var a := q-dir*(absi(j)*0.15)
			g.tube(a,a+axis*0.44,h*0.02,h*0.078,c,5)
			g.tube(a+axis*0.44,a+axis,h*0.078,0.001,c*1.14,5)
