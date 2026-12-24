extends Node3D
const Hazard = preload("res://arcade/hazard.gd")
const Sculpt = preload("res://arcade/cast/sculpt.gd")
var bloom := Sprite3D.new()
var stem := ShaderMaterial.new()
var leaves: Array[Node3D] = []
var falling: Array[Node3D] = []
var shed_at := [-10.,-10.]
var last_phase := Hazard.Phase.IDLE
const DRIP_PERIOD := 7.65
const DIVE_LEAVES := 8
const RETURN_LEAVES := 3


var drop: Node3D

var tube: MeshInstance3D

func build(a: Sculpt, harmless := false) -> void:
	var canopy := preload("res://arcade/cast/canopy.gd").new()
	add_child(canopy)
	canopy.build(Vector2(global_position.x,global_position.y))
	bloom.texture = preload("res://arcade/cast/liana.png")
	bloom.hframes = 6
	bloom.vframes = 2
	bloom.pixel_size = 1.13*bloom.vframes/bloom.texture.get_height()
	bloom.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	bloom.modulate = Color(.95,.91,.94)
	bloom.position = Vector3(0,-Hazard.BUD_LENGTH,.16)
	add_child(bloom)
	if harmless:
		return
	tube = MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.height = 1.
	mesh.top_radius = .105
	mesh.bottom_radius = .075
	mesh.rings = 144
	mesh.radial_segments = 16
	stem.shader = preload("res://arcade/cast/liana.gdshader")
	tube.position.z = -.57
	tube.mesh = mesh
	tube.material_override = stem
	tube.custom_aabb = AABB(Vector3(-.6,-56,-.3),Vector3(1.2,57,.6))
	add_child(tube)
	for side in [-1.,1.]:
		var leaf := a.joint(self)
		a.part(leaf,"638b20",side*.14,.06,0,.17,.42,.12,a.FLAME).rotation.z = -side*1.1
		leaves.append(leaf)
	drop = a.joint(self)
	var bead := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = .067
	sphere.height = .205
	sphere.radial_segments = 12
	sphere.rings = 6
	bead.mesh = sphere
	var gel := StandardMaterial3D.new()
	gel.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gel.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gel.albedo_color = Color("f61967aa")
	bead.material_override = gel
	drop.add_child(bead)
	var glint := bead.duplicate() as MeshInstance3D
	glint.position = Vector3(-.026,.006,.072)
	glint.scale = Vector3(.23,.27,.25)
	glint.material_override = gel.duplicate()
	glint.material_override.albedo_color = Color("ffdae7ce")
	drop.add_child(glint)
	for i in DIVE_LEAVES+RETURN_LEAVES:
		var leaf := a.joint(self)
		a.part(leaf,["779925","aaca3e","53791a"][i%3],0,0,0,.09,.19,.06,a.FLAME)
		falling.append(leaf)

func _stem(length: float,t: float,charge: float,extension: float) -> void:
	bloom.position.y = -length
	tube.visible = length>Hazard.BUD_LENGTH+.02
	for leaf in leaves:
		leaf.visible = tube.visible
	if not tube.visible:
		return
	var span := maxf(.22,length-.19)
	var turns := .85+span*.43+.47*charge
	var curl := minf(.25,span*.21)+.085*charge
	curl *= lerpf(1.,.24,extension)
	stem.set_shader_parameter("span",span)
	stem.set_shader_parameter("curl",curl)
	stem.set_shader_parameter("turns",turns)
	for i in leaves.size():
		var u := .28+.34*i
		leaves[i].position = Vector3(curl*sin(TAU*turns*u)*sin(PI*u),-span*u,-.45)
		leaves[i].rotation.z = .14*sin(3.*t+i)

# Preserve apparent area. Anchor at the calyx in flight and at the floor on contact.
func _pose_bloom(h: Hazard) -> void:
	var height := 1.
	var pivot := .42
	match h.phase:
		Hazard.Phase.WARNING:
			height -= .10*smoothstep(.22,.96,h.progress())
		Hazard.Phase.ACTIVE:
			var dive := h.age/Hazard.VINE_DIVE
			height = lerpf(.90,1.14,smoothstep(.02,.84,dive))
		Hazard.Phase.REST:
			if h.rewinding:
				var up := (h.age-h.vine_hold())/Hazard.VINE_RETURN
				height += .14*smoothstep(0.,.76,up)*(1.-smoothstep(.76,1.,up))
			else:
				pivot = -.48
				height -= .16*(1.-smoothstep(.018,.09,h.age))
				height += .05*sin(PI*smoothstep(.07,.16,h.age))
				if h.vine_stunned():
					height -= .022*sin(TAU*2.*h.age)*smoothstep(.16,.27,h.age)
	bloom.scale = Vector3(1./height,height,1.)
	bloom.position.y += pivot*(1.-height)
	if h.floor_depth>0.:
		bloom.position.y = maxf(bloom.position.y,.49*height-h.floor_depth)

func sync(h: Hazard,t: float) -> void:
	var dying := h.phase==Hazard.Phase.DYING
	if h.phase==Hazard.Phase.ACTIVE and last_phase!=h.phase:
		shed_at[0] = t
	elif h.phase==Hazard.Phase.IDLE and last_phase==Hazard.Phase.REST and h.rewinding:
		shed_at[1] = t
	last_phase = h.phase
	_shed(t,h.floor_depth)
	var extension := smoothstep(.7,1.35,h.vine_length)
	_stem(h.vine_length,t,h.progress()*(1.-h.progress())*4.,extension)
	_pose_bloom(h)
	bloom.visible = not h.severed or (dying and h.age<Hazard.HEAD_BURST)
	if h.severed and not dying:
		drop.hide()
		return
	if dying:
		var u := clampf(h.age/Hazard.HEAD_BURST,0.,1.)
		bloom.position.y = -h.vine_start+.13*sin(PI*u)
		bloom.rotation.z = .34*u
		drop.hide()
		return
	var aperture := 0.
	if h.warning():
		aperture = pow(h.progress(),.66)
	elif h.phase==Hazard.Phase.ACTIVE:
		aperture = 0. if h.bitten else 1.-smoothstep(Hazard.VINE_DIVE-.055,Hazard.VINE_DIVE,h.age)
	bloom.frame = roundi(11.*aperture)
	# Rewinding stays latched through idle. Its age starts at canopy contact.
	var delay := DRIP_PERIOD if h.rewinding else .75
	var cycle := fposmod(maxf(0.,h.age-delay),DRIP_PERIOD)
	var fall := maxf(0.,cycle-.57)
	var offset := .5+5.*fall*fall
	drop.visible = h.phase==Hazard.Phase.IDLE and cycle>0. and offset<h.floor_depth-h.vine_length-.06
	if drop.visible:
		drop.position = bloom.position+Vector3(0,-offset,-.10)
		drop.scale = Vector3.ONE*maxf(.01,smoothstep(0.,.48,cycle))

func _shed(t: float,depth: float) -> void:
	for i in falling.size():
		var leaf := falling[i]
		var elapsed: float = t-shed_at[0 if i<DIVE_LEAVES else 1]
		var u := (elapsed-.03*(i%DIVE_LEAVES))/(1.32+.14*(i%3))
		leaf.visible = u>=0. and u<1.
		if not leaf.visible:
			continue
		var side := 1. if i%2 else -1.
		var spread := .17+.25*(i%4)
		var drift := .20*sin(8.*u+i)+side*spread*(.55+sin(u*PI)*.5)
		var fall := .24+minf(2.65,depth-.25)*pow(u,1.48)
		leaf.position = Vector3(drift,-fall,.27)
		leaf.rotation.z = i+side*7.*sin(u*1.9)
		leaf.scale = Vector3.ONE*(1.-smoothstep(.72,1.,u))
