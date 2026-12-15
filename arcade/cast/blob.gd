extends MeshInstance3D

const Blobs = preload("res://arcade/blobs.gd")
const Jelly = preload("res://arcade/cast/jelly.gdshader")
var jelly := ShaderMaterial.new()

func _init(kind: String) -> void:
	var sphere := SphereMesh.new()
	sphere.radial_segments = 48
	sphere.rings = 24
	mesh = sphere
	jelly.shader = Jelly
	jelly.set_shader_parameter("tint",Vector3(Blobs.COLORS[kind].r,Blobs.COLORS[kind].g,Blobs.COLORS[kind].b))
	jelly.set_shader_parameter("shape",["red","violet","green"].find(kind))
	material_override = jelly
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func pose(t: float, e: Dictionary) -> void:
	var half: Vector2 = Blobs.HALF[e.kind]
	var phase: float = t+e.phase
	var motion: Vector2 = e.v+e.get("push",Vector2.ZERO)
	var stretch: float = .055*sin(phase*8.)+.022*absf(motion.y)-.32*e.charge
	scale = Vector3(half.x*2.35*(1.-.6*stretch),half.y*2.15*(1.+stretch),.85)
	rotation.z = clampf(-motion.x*.055,-.30,.30)+sin(phase*4.)*.044
	position = Vector3(e.p.x,e.p.y,0.)
	if e.kind!="violet" and e.v.y==0.:
		position.y += scale.y*.46-half.y
	jelly.set_shader_parameter("clock",phase)
	jelly.set_shader_parameter("charge",e.charge)
