extends Node3D
const Swarm = preload("res://arcade/lapilli.gd")
var bodies: Array[MeshInstance3D] = []

func _init(swarm: Swarm) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(1.05,.68)
	for i in swarm.positions.size():
		var body := MeshInstance3D.new()
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://arcade/cast/lapilli.gdshader")
		mat.set_shader_parameter("tint",sin(i*2.4))
		# Preserve transparent draw order through crossings and camera motion.
		mat.render_priority = 2+i
		body.mesh = quad
		body.material_override = mat
		body.scale = Vector3.ONE*(.88+.12*sin(2.4*i))
		add_child(body)
		bodies.append(body)

func sync(swarm: Swarm,t: float) -> void:
	for i in bodies.size():
		var body := bodies[i]
		var angle := swarm.angles[i]
		var center := swarm.positions[i]-Vector2.from_angle(angle)*.18*body.scale.x
		body.position = Vector3(center.x,center.y,.08+i*.001)
		body.rotation.z = angle
		body.material_override.set_shader_parameter("anger",swarm.anger)
		body.material_override.set_shader_parameter("stun",smoothstep(0.,.3,swarm.stunned[i]))
		body.material_override.set_shader_parameter("warning",swarm.flash(i))
		body.material_override.set_shader_parameter("phase",t*9.+i*2.4)
