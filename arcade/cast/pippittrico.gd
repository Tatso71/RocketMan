extends MultiMeshInstance3D
## One rig and draw call per roost. The two fans bend independently about
## shoulder and wrist. Only per-instance motion changes during a wingbeat.
const Colony = preload("res://arcade/pippittrico.gd")
const Storm = preload("res://arcade/fulmen_storm.gd")
const ATLAS = preload("res://arcade/cast/pippittrico.png")
const FOLDED := Rect2(40,143,380,725)
const HEAD := Rect2(472,350,301,423)
const WING := Rect2(818,359,702,343)
const FAN_STEPS := 16

func _init() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1,1]:
		_panel(st,WING,Vector2(.095,-.08),Vector2(.61,.30),side,FAN_STEPS)
	_panel(st,HEAD,Vector2(-.165,-.22),Vector2(.33,.464),0,1)
	_panel(st,FOLDED,Vector2(-.207,-.395),Vector2(.414,.79),2,1)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://arcade/cast/pippittrico.gdshader")
	mat.set_shader_parameter("parts",ATLAS)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = st.commit()
	material_override = mat
	multimesh.instance_count = Colony.COUNT
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = .5

func _panel(st: SurfaceTool, region: Rect2, at: Vector2, dimensions: Vector2, piece: int, steps: int) -> void:
	for i in steps:
		for corner: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
			var uv := Vector2((i+corner.x)/steps,corner.y)
			var p := at+dimensions*uv
			st.set_uv((region.position+Vector2(uv.x,1.-uv.y)*region.size)/ATLAS.get_size())
			st.set_uv2(Vector2(piece,uv.x))
			st.add_vertex(Vector3(-p.x if piece==-1 else p.x,p.y,0.))

func sync(group: Colony, t: float, interval := Storm.PERIOD) -> void:
	var waves := Storm.fronts(t,interval)
	var slot := 0
	# Draw the attacking bat last so its gold silhouette stays legible.
	for pass_index in 2:
		for b in group.bats:
			if b.dead or (b.flash>0.)!=(pass_index==1):
				continue
			var folded := b.phase==Colony.Phase.HANG
			var spread := 0. if folded else 1.
			if b.phase==Colony.Phase.DROP:
				spread = smoothstep(.045,.195,b.age)
			elif b.phase==Colony.Phase.HOME:
				spread = smoothstep(.055,.54,b.p.distance_to(b.home))
			var roll := lerpf(.026*sin(t*2.7+b.seed),-.065*b.velocity.x,spread)
			var scale_bat := 1.+.07*sin(b.seed)
			var crouch := smoothstep(0.,Colony.WINDUP,b.age) if b.phase==Colony.Phase.AIM else 0.
			var basis_bat := Basis(Vector3.BACK,roll).scaled_local(Vector3(1.+.12*crouch,1.-.15*crouch,1.)*scale_bat)
			var place := Vector3(b.p.x,b.p.y+(1.-spread)*(-b.home.y+group.origin.y-.37*scale_bat),.82 if b.flash>0. else -.17)
			var pulse := 0.
			for i in 3:
				pulse = maxf(pulse,1.-smoothstep(.0,1.3,absf(waves[i]+b.p.y)))
			var flash := smoothstep(0.,.16,b.flash)
			# Keep the head and the wing joints visible during a narrow dive.
			var opening := spread*lerpf(1.,.4,smoothstep(0.,1.,b.tuck))
			multimesh.set_instance_transform(slot,Transform3D(basis_bat,place))
			multimesh.set_instance_custom_data(slot,Color(fposmod(b.flap,TAU)/TAU,opening,pulse,flash))
			slot += 1
	multimesh.visible_instance_count = slot
