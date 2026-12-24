extends MeshInstance3D

const Blobs = preload("res://arcade/blobs.gd")
const Jelly = preload("res://arcade/cast/jelly.gdshader")
var jelly := ShaderMaterial.new()

class Opening extends MeshInstance3D:
	var source: Blobs.Fissure

	func _init(f: Blobs.Fissure, stone: ShaderMaterial, forest := false) -> void:
		source = f
		var sheet := QuadMesh.new()
		sheet.size = Vector2(.88,.82)
		mesh = sheet
		position = Vector3(f.origin.x,f.origin.y,-3.3)
		if forest:
			# The illustrated opening is centred at 58% across, 46% down.
			var art := preload("res://arcade/rock/viridia_nest.png")
			var height := (f.origin.y+.115)/.54
			sheet.size = Vector2(height*art.get_width()/art.get_height(),height)
			position -= Vector3(.08*sheet.size.x,.04*height,0.)
			var nest := StandardMaterial3D.new()
			nest.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			nest.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			nest.albedo_texture = art
			material_override = nest
		else:
			material_override = stone
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

var species := ""

func _init() -> void:
	var sphere := SphereMesh.new()
	sphere.radial_segments = 48
	sphere.rings = 24
	mesh = sphere
	jelly.shader = Jelly
	material_override = jelly
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func pose(t: float, e: Dictionary) -> void:
	if species!=e.kind:
		species = e.kind
		jelly.set_shader_parameter("tint",Vector3(Blobs.COLORS[species].r,Blobs.COLORS[species].g,Blobs.COLORS[species].b))
		jelly.set_shader_parameter("shape",["red","violet","green","coral","electric","egg","thief"].find(species))
	var half := Blobs.half_size(e)
	jelly.set_shader_parameter("empty_core",e.gem.is_empty() and species not in ["egg","thief"])
	if e.kind=="coral":
		jelly.set_shader_parameter("divisible",e.splits>0)
		jelly.set_shader_parameter("separating",e.grace/Blobs.SPLIT_GRACE)
	if e.has("birth"):
		scale = Vector3(half.x*2.35,half.y*2.15,.85*e.birth.size)
		position = Vector3(e.p.x,e.p.y,e.birth.depth)
		rotation.z = e.birth.tilt
		jelly.set_shader_parameter("clock",t)
		jelly.set_shader_parameter("charge",0. if species=="thief" else e.birth.squash*3.)
		return
	var phase: float = t+e.phase
	var motion: Vector2 = e.v+e.get("push",Vector2.ZERO)
	var preload_stretch := .24 if e.get("role")=="jump" else -.32
	var stretch: float = .055*sin(phase*8.)+.022*absf(motion.y)+preload_stretch*e.charge
	scale = Vector3(half.x*2.35*(1.-.6*stretch),half.y*2.15*(1.+stretch),.85*Blobs.SIZES[e.generation])
	rotation.z = clampf(-motion.x*.055,-.30,.30)+sin(phase*4.)*.044
	position = Vector3(e.p.x,e.p.y,0.)
	if e.kind!="violet" and e.v.y==0.:
		position.y += scale.y*.46-half.y
	jelly.set_shader_parameter("clock",phase)
	if species=="thief":
		if e.charge>0.:
			var shake: float = e.charge*TAU*(5.+2.*e.charge)
			position.x += .12*sin(shake)*smoothstep(0.,.55,e.charge)
			position.y += .045*sin(shake*1.25)*e.charge
		elif e.arrival>0.:
			var u: float = 1.-e.arrival/Blobs.Thief.ARRIVAL
			var pop := .05+1.12*smoothstep(0.,.23,u)-.23*smoothstep(.23,.52,u)+.06*smoothstep(.52,.9,u)
			scale *= pop
	jelly.set_shader_parameter("charge",e.charge)
