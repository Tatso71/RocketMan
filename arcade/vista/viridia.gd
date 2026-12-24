extends RefCounted

# Surface moves the three planes at different speeds. Only scenery goes
# here. Grass on destructible ledges belongs to rock/grass.gd.
func build(parent: Node3D, layer: int, planet: String) -> MeshInstance3D:
	var plane := MeshInstance3D.new()
	var quad := QuadMesh.new()
	var mycelium := planet=="Nox"
	var desert := planet=="Ocra"
	var ferrum := planet=="Ferrum"
	var heights := [16.,4.75,1.55] if desert else [16.,3.65,1.6]
	if ferrum:
		heights = [16.,5.3,2.4]
	if mycelium:
		heights = [16.,4.4,1.9]
	quad.size = Vector2(96.,heights[layer])
	plane.mesh = quad
	plane.position = Vector3(0., quad.size.y*.5-.01, -24.+layer*7.)
	# Both outcrop layers share a transparent lower margin. Bury the
	# painted baseline behind the uneven terrain, at each plane’s scale.
	if planet=="Viridia" and layer>0:
		plane.position.y -= 1.73 if layer==1 else .27
		plane.visible = layer != 2
	if desert and layer > 0:
		plane.position.y -= quad.size.y * .14 + .09
	if ferrum and layer > 0:
		plane.position.y -= quad.size.y*.08 + .08
	if mycelium and layer > 0:
		plane.position.y -= quad.size.y*.08 + .08
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://arcade/vista/viridia_canopy.gdshader")
	mat.set_shader_parameter("layer",layer)
	mat.set_shader_parameter("viridia",planet=="Viridia")
	mat.set_shader_parameter("desert",desert)
	mat.set_shader_parameter("ferrum",ferrum)
	mat.set_shader_parameter("mycelium",mycelium)
	if mycelium:
		mat.set_shader_parameter("art",preload("res://arcade/vista/nox_forest.png") if layer==0 else preload("res://arcade/vista/nox_moss.png"))
	elif ferrum:
		mat.set_shader_parameter("art",preload("res://arcade/vista/ferrum_peaks.png") if layer==0 else preload("res://arcade/vista/ferrum_ridge.png"))
	elif desert:
		mat.set_shader_parameter("art",preload("res://arcade/vista/ocra_mesas.png") if layer==0 else preload("res://arcade/vista/ocra_outcrops.png"))
	else:
		mat.set_shader_parameter("art",preload("res://arcade/vista/viridia_forest.png") if layer==0 else preload("res://arcade/vista/viridia_ferns.png"))
	plane.material_override = mat
	parent.add_child(plane)
	return plane
