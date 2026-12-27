extends Node3D
const ART := [preload("res://arcade/cast/cirripede.png"),preload("res://arcade/cast/cirripede_b.png"),preload("res://arcade/cast/cirripede_c.png")]
# Correct the painted tube axis in local space, pivoting at the nozzle.
const LEAN := [.19,.16,.08]
static func alignment(index:int) -> Transform2D:
	var slope:float=LEAN[index]
	return Transform2D(Vector2(1.,-slope),Vector2.DOWN,Vector2(0.,.56*slope))

var tint:=ShaderMaterial.new()
var shell:=Sprite3D.new()
var jet:=MeshInstance3D.new()
var plume:=MeshInstance3D.new()
var residual:=ShaderMaterial.new()
var mat:=ShaderMaterial.new()

func _init(vent):
	shell.texture=ART[vent.variant]
	tint.shader=preload("res://arcade/cast/cirripede_shell.gdshader")
	tint.set_shader_parameter("shell_art",shell.texture)
	shell.material_override=tint
	shell.pixel_size=.92/shell.texture.get_height()
	shell.offset=Vector2(.28 if vent.variant==1 else .33,-.1 if vent.variant==0 else 0.)*shell.texture.get_size()
	rotation.z=vent.normal.angle()
	shell.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shell)
	var a:=alignment(vent.variant)
	shell.transform=Transform3D(Vector3(1.,a.x.y,0),Vector3.UP,Vector3.BACK,Vector3(0,a.origin.y,0))
	jet.visible=false
	jet.mesh=QuadMesh.new()
	jet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mat.shader=preload("res://arcade/cast/cirripede_steam.gdshader")
	mat.set_shader_parameter("vent_seed",vent.mouth.dot(Vector2(17.37,31.71)))
	jet.material_override=mat
	add_child(jet)
	plume.mesh=jet.mesh
	plume.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	residual.shader=mat.shader
	residual.set_shader_parameter("flow",1.)
	plume.material_override=residual
	plume.visible=false
	add_child(plume)

func sync(v):
	jet.visible=not v.charred and v.reach>.001 and (v.heat>0. or v.power>0.)
	plume.visible=not v.charred and v.tail<1. and v.tail_length>.001
	if plume.visible:
		var origin:Vector2=v.nozzle()
		plume.position=Vector3(origin.x+v.tail_length*.5,origin.y,.65)
		plume.scale=Vector3(v.tail_length,1.42,1.)
		residual.set_shader_parameter("clock",v.clock)
		residual.set_shader_parameter("tail",v.tail)
	if v.charred:
		tint.set_shader_parameter("charred",true)
		return
	tint.set_shader_parameter("charge",v.heat)
	tint.set_shader_parameter("firing",smoothstep(0.,.32,v.power))
	if not jet.visible:
		return
	var tip: Vector2=v.nozzle()
	jet.position=Vector3(tip.x+v.reach*.5,tip.y,.65)
	jet.scale=Vector3(v.reach,.48+.94*v.power,1)
	mat.set_shader_parameter("clock",v.clock)
	mat.set_shader_parameter("flow",v.power)
	mat.set_shader_parameter("warning",v.heat)
