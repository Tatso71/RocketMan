extends Node3D

const Facets = preload("res://arcade/vista/facets.gd")
const Cabin = preload("res://arcade/vista/cabin.gd")
const SKY := preload("res://arcade/vista/ocra_sky.gdshader")
const CANYON := preload("res://arcade/vista/canyon.gdshader")

const DunaWind = preload("res://arcade/vista/duna_wind.gd")
const Caldera = preload("res://arcade/vista/caldera.gd")
var _caldera: Caldera
var _basin: Node3D
var _wind: DunaWind
var _fulmen_ridge: MeshInstance3D
var _sky := MeshInstance3D.new()
var _atmosphere := ShaderMaterial.new()
var _layers: Array[Node3D] = []
var _rng := RandomNumberGenerator.new()
var cabin := Cabin.new()


# Silhouette of the gold dunes, in pixels of the 1983 x 793 panorama.
func _duna_ridge() -> CurveTexture:
	var profile := Curve.new()
	for point in [Vector2(0,393),Vector2(79,377),Vector2(155,369),Vector2(217,371),
			Vector2(377,388),Vector2(453,397),Vector2(545,413),Vector2(654,444),
			Vector2(732,436),Vector2(800,425),Vector2(935,390),Vector2(999,368),
			Vector2(1037,359),Vector2(1055,359),Vector2(1127,371),Vector2(1214,387),
			Vector2(1320,399),Vector2(1390,407),Vector2(1462,397),Vector2(1520,401),
			Vector2(1582,390),Vector2(1648,395),Vector2(1715,368),Vector2(1753,364),
			Vector2(1804,369),Vector2(1920,395),Vector2(1983,407)]:
		profile.add_point(point/Vector2(1983,793),0.,0.,Curve.TANGENT_LINEAR,Curve.TANGENT_LINEAR)
	var texture := CurveTexture.new()
	texture.width = 1024
	texture.curve = profile
	return texture

var _planet := "Ocra"
var _training := false
var _illustrated := false

func setup(planet := "Ocra",training := false) -> void:
	_illustrated = not training and planet in ["Ocra","Viridia","Ferrum","Nox"]
	_planet = planet
	_training = training
	_rng.seed = 7331482
	var window := QuadMesh.new()
	window.size = Vector2(36,16)
	_atmosphere.shader = SKY
	if planet=="Concordia":
		_sky.hide()
		_basin = preload("res://arcade/concordia/backdrop.gd").new()
		add_child(_basin)
	elif planet=="Vulcania":
		window.size = Vector2(31.,11.6)
		_atmosphere.shader = preload("res://arcade/vista/vulcania.gdshader")
		_atmosphere.set_shader_parameter("panorama",preload("res://arcade/vista/vulcania.png"))
		_caldera = Caldera.new()
		add_child(_caldera)
	elif planet=="Duna":
		window.size = Vector2(29,11.6)
		_atmosphere.shader = preload("res://arcade/vista/duna.gdshader")
		_atmosphere.set_shader_parameter("ridge",_duna_ridge())
		_atmosphere.set_shader_parameter("panorama",preload("res://arcade/vista/duna.png"))
	elif planet=="Fulmen":
		_fulmen_ridge = preload("res://arcade/vista/fulmen_ridge.gd").new()
		add_child(_fulmen_ridge)
		window.size = Vector2(34.5,9.2)
		_atmosphere.shader = preload("res://arcade/vista/fulmen.gdshader")
		_atmosphere.set_shader_parameter("valley",preload("res://arcade/vista/fulmen.png"))
		_atmosphere.set_shader_parameter("lightning",preload("res://arcade/vista/fulmen_flash.png"))
	elif training:
		_atmosphere.shader = preload("res://arcade/vista/training_sky.gdshader")
	elif planet=="Viridia":
		_atmosphere.shader = preload("res://arcade/vista/viridia_sky.gdshader")
	elif planet not in ["Ocra","Ferrum"]:
		_atmosphere.shader = preload("res://arcade/vista/night.gdshader")
		_atmosphere.set_shader_parameter("nox",planet=="Abisso")
	_sky.mesh = window
	_sky.material_override = _atmosphere
	_sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sky)
	if training:
		var landscape := preload("res://arcade/vista/cenere.gd").new()
		for layer in 3:
			_layers.append(landscape.build(self,layer))
		_ash_rubble()
	elif _illustrated:
		var scenery := preload("res://arcade/vista/viridia.gd").new()
		for layer in 3:
			_layers.append(scenery.build(self,layer,planet))
	elif planet=="Duna":
		_wind = DunaWind.new()
		add_child(_wind)
		var bank := Node3D.new()
		add_child(bank)
		_layers.append(bank)
		for index in range(-13,14):
			var plant := Sprite3D.new()
			plant.texture = preload("res://arcade/vista/duna_fans.png")
			plant.hframes = 3
			plant.frame = posmod(index,3)
			var width := _rng.randf_range(1.25,2.25)
			plant.pixel_size = width*3./plant.texture.get_width()
			plant.position = Vector3(index*3.4+_rng.randf_range(-.65,.65),width*.30,-3.6)
			bank.add_child(plant)
	elif planet not in ["Fulmen","Vulcania","Concordia"]:
		_canyon()
	_soil_edge()
	cabin.build(self,true)
	follow(Vector2.ZERO,0)


func follow(camera_center: Vector2, t: float, interval := preload("res://arcade/fulmen_storm.gd").PERIOD) -> void:
	var x := camera_center.x
	_sky.position = Vector3(x*0.945,7.99,-34)
	if _basin:
		_basin.sync(camera_center,t)
		cabin.animate(t)
		return
	if _caldera:
		_sky.position = Vector3(x*.95,3.57,-34.)
		_atmosphere.set_shader_parameter("clock",t)
		_caldera.sync(camera_center,t)
		cabin.animate(t)
		return
	if _planet=="Duna":
		_sky.position = Vector3(x,3.05,-34.)
		_atmosphere.set_shader_parameter("camera_x",x/29.)
		_wind.sync(x,t)
		_layers[0].position.x = x*.20
		cabin.animate(t)
		return
	if _planet=="Fulmen":
		_atmosphere.set_shader_parameter("ages",preload("res://arcade/fulmen_storm.gd").ages(t,interval))
		_sky.position = Vector3(x*.91-.27,4.36,-34.)
		_fulmen_ridge.position.x = x*.58
		cabin.animate(t)
		return
	_atmosphere.set_shader_parameter("clock",t)
	_layers[0].position.x = x*(.977 if _planet in ["Ocra","Ferrum","Nox"] and not _training else .87)
	_layers[1].position.x = x*0.73
	_layers[2].position.x = x*0.49
	if _illustrated:
		for plane in _layers:
			plane.material_override.set_shader_parameter("clock",t)
	cabin.animate(t)


func _formation(g: Facets,label: String,haze: float) -> MeshInstance3D:
	var material := ShaderMaterial.new()
	material.shader = CANYON
	material.set_shader_parameter("haze",haze)
	material.set_shader_parameter("night",_planet!="Ocra")
	material.set_shader_parameter("nox",_planet=="Abisso")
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


func _soil_edge() -> void:
	var palette: Array = {
		"Concordia":["092f2e","365e44","a7c74d"],
		"Vulcania":["1d101f","502331","b65437"],
		"Duna":["281b18","9f4b24","ffbd56"],
		"Viridia":["18251c","604226","496925"],
		"Nox":["121129","483255","477b91"],
		"Cenere":["191728","463e51","958491"],
		"Ocra":["351820","853927","d98144"],
		"Ferrum":["1c202e","5b4141","b47c58"]
	}.get("Cenere" if _training else _planet,["0b172b","234059","559fa2"])
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://arcade/vista/soil_edge.gdshader")
	for i in 3:
		mat.set_shader_parameter(["shade","soil","rim"][i],Color(palette[i]))
	mat.set_shader_parameter("roots",not _training and _planet in ["Viridia","Nox"])
	var strip := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(98,2.8)
	strip.mesh = quad
	strip.position = Vector3(0,-1.1,-3.15)
	strip.material_override = mat
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(strip)
