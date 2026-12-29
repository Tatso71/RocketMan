extends Node3D
const Beast = preload("res://arcade/corazzap.gd")
const Sculpt = preload("res://arcade/cast/sculpt.gd")
var shell := MeshInstance3D.new()
var coat := ShaderMaterial.new()
var legs: Array[Node3D] = []
var aura: Node3D
var pivot := Node3D.new()

func build(a: Sculpt) -> void:
	add_child(pivot)
	aura = a.joint(self,0,.42,-.23)
	a.glow(aura,"28eaff",0,0,0,2.45,1.85,.95)
	var quad := QuadMesh.new()
	quad.size = Vector2(1.32,.88)
	shell.mesh = quad
	shell.position.z = .17 # In front of both leg pairs, including the raised knees.
	coat.shader = preload("res://arcade/cast/corazzap.gdshader")
	coat.set_shader_parameter("skin",preload("res://arcade/cast/corazzap_body.png"))
	shell.material_override = coat
	pivot.add_child(shell)
	for i in 4:
		var near := i<2
		var leg := a.joint(pivot,0,.255,-.88 if near else -1.08)
		legs.append(leg)
		a.part(leg,"343985" if near else "212749",0,-.045,0,.196,.18,.15)
		a.part(leg,"494ea1" if near else "252d5a",.005,-.123,0,.174,.13,.138)
		a.part(leg,"252963",.023,-.18,0,.174,.123,.14)
		for j in 3:
			a.part(leg,"cf7544" if near else "7e4634",.064-j*.028,-.211,.022+j*.017,.11,.053,.05).rotation.z = -.55
		a.group_parts(leg,"corazzap_leg_"+str(near))

func sync(b: Beast,t: float) -> void:
	position = Vector3(b.center.x,b.center.y-Beast.HALF.y,.14)
	var running := smoothstep(1.2,Beast.DASH_SPEED,b.speed)
	var charging := b.state==Beast.State.CHARGE
	var warning := smoothstep(0.,Beast.WARNING,b.age) if charging else 0.
	pivot.scale.x = b.facing
	var power := maxf(running,warning)
	aura.visible = power>.01
	aura.scale = Vector3.ONE*(.45+.55*power)*(.97+.08*sin(t*24.))
	var step_size := smoothstep(0.,.9,b.speed)
	for i in 4:
		var phase := b.stride+(PI if i in [1,2] else 0.)
		var leg := legs[i]
		var lift := maxf(0.,sin(phase))*step_size
		leg.position.x = (-.225 if i%2==0 else .19)+(.075 if i>=2 else 0.)
		leg.position.y = .255+.052*lift
		leg.rotation.z = -.11+cos(phase)*step_size*(.44+.25*running)
	var walk := step_size*(1.-running) if b.falling==0. else 0.
	var bob := .032*walk*sin(2.*b.stride-.55)
	shell.position.x = warning*.037*sin(t*113.)
	shell.position.y = .385+.017*warning*sin(t*87.)+bob+.012*running*sin(2.*b.stride)-.036*warning
	shell.rotation.z = .045*walk*sin(b.stride)-.085*running+.045*warning
	coat.set_shader_parameter("front",warning if charging else -1.)
	coat.set_shader_parameter("power",running)
	coat.set_shader_parameter("clock",t)
