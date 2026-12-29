extends Node3D
const Welder = preload("res://arcade/welder.gd")
const ATLAS = preload("res://arcade/cast/welders.png")
const REGIONS := [Rect2(116,96,540,524),Rect2(810,96,540,524),Rect2(1506,96,540,578)]
# The heavy collar occupies 202 pixels inside the atlas, excluding empty margins.
const COLLAR := Rect2(1664,482,224,192)
const MOUTH_PX := 202.
var cart := Sprite3D.new()
var beams: Array[MeshInstance3D] = []
var material := ShaderMaterial.new()

static func icon(kind: String) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = ATLAS
	texture.region = REGIONS[Welder.TYPES.find(kind)]
	texture.filter_clip = true
	return texture

func setup(w: Welder, art) -> void:
	position = Vector3(w.home.x,w.home.y,-.32)
	var rail: Node3D = art.joint(self)
	art.part(rail,"263442",0,-.17,0,5.,.13,.09,art.BAND)
	art.part(rail,"9dabb4",0,-.14,.05,5.,.022,.025,art.BAND)
	art.part(rail,"b56736",0,-.221,.05,5.,.019,.025,art.BAND)
	for side in [-1.,1.]:
		art.part(rail,"263442",side*2.39,-.17,-.12,.21,.33,.23,art.BLOCK)
		art.part(rail,"576579",side*2.39,-.17,.046,.15,.28,.05,art.BLOCK)
		art.part(rail,"ffac54",side*2.39,-.17,.082,.065,.065,.02)
	for i in range(-2,3):
		art.part(rail,"ffac54",i,-.17,.064,.057,.057,.02)
	art.group_parts(rail,"welding_track")
	cart.texture = icon(w.kind)
	cart.pixel_size = .00158
	cart.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	cart.position = Vector3(0,-.17-(cart.texture.get_height()*.5-90.)*cart.pixel_size,.16)
	add_child(cart)
	if w.kind==Welder.HEAVY:
		# Keep the housing and wheels at their original size. Scale only the torch.
		var region: Rect2 = REGIONS[2]
		var torch := Sprite3D.new()
		var crop := AtlasTexture.new()
		crop.atlas = ATLAS
		crop.region = COLLAR
		crop.filter_clip = true
		torch.texture = crop
		torch.texture_filter = cart.texture_filter
		torch.pixel_size = cart.pixel_size
		torch.scale.x = w.width/(MOUTH_PX*cart.pixel_size)
		torch.position.y = (region.get_center().y-COLLAR.get_center().y)*cart.pixel_size
		cart.add_child(torch)
		cart.region_enabled = true
		cart.region_rect = Rect2(0,0,region.size.x,COLLAR.position.y-region.position.y)
		cart.offset.y = COLLAR.size.y*.5
	material.shader = preload("res://arcade/cast/welder.gdshader")
	material.set_shader_parameter("width",w.width)
	for i in w.directions.size():
		var ray := MeshInstance3D.new()
		ray.mesh = QuadMesh.new()
		ray.material_override = material
		ray.rotation.z = w.directions[i].angle()+PI*.5
		add_child(ray)
		beams.append(ray)
	sync(w,0.)

func sync(w: Welder,t: float) -> void:
	cart.position.x = w.x-w.home.x
	if w.age<0.:
		for ray in beams:
			ray.hide()
		return
	material.set_shader_parameter("charge",smoothstep(0.,w.charge,w.age))
	material.set_shader_parameter("firing",w.age>=w.charge)
	material.set_shader_parameter("clock",t)
	for i in beams.size():
		var length := w.starts[i].distance_to(w.ends[i])
		var ray := beams[i]
		ray.visible = length>.001
		if ray.visible:
			var p := (w.starts[i]+w.ends[i])*.5-w.home
			ray.position = Vector3(p.x,p.y,.87)
			ray.scale = Vector3(1.,length,1.)
