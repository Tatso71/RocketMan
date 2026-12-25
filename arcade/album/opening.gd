extends Node3D
signal finished
var delivery := false
const NAMES := ["Luccivola","Viridia","Saltabaccello","Elio"]
const ART := [preload("cards.png"),preload("../story/planets/viridia.png"),preload("cards.png"),preload("elio.png")]
const BACK := preload("back.png")
enum Kind { FAUNA, PLANET, MONSTER, CHARACTER, WEAPON, SECRET }
const KINDS := [Kind.FAUNA,Kind.PLANET,Kind.MONSTER,Kind.CHARACTER]
const CATEGORIES := ["FAUNA","PIANETA","MOSTRO","PERSONAGGIO","ARMA","SEGRETO"]
const ACCENTS := ["6affad","59dcff","ff793f","ffd366","ff475f","c794ff"]
const CARD := preload("card.gdshader")
const CASE := preload("pack.gdshader")
const SKY := preload("sky.gdshader")
const PACK := preload("pack.png")
const WIDTH := 2.0
const HEIGHT := 3.28
@export_range(1,4) var count := 3
var camera := Camera3D.new()
var box := Node3D.new()
var lid := Node3D.new()
var digit: Label3D
var locks := []
var mouth: MeshInstance3D
var cards := []
var revealed := []
var panels := []
var motes := []
var sky: ShaderMaterial
var button := Button.new()
var hint := Label.new()
var clock := 0.
var active := -1
var turning := 0.
var auto := false
var hover := -1
var sounds := {}

func part(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = .45
	mat.roughness = .33
	node.material_override = mat
	parent.add_child(node)
	node.position = pos
	return node

func face(parent: Node3D, size: Vector2, pos: Vector3, shader: Shader, params: Dictionary) -> ShaderMaterial:
	var node := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	node.mesh = q
	var mat := ShaderMaterial.new()
	mat.shader = shader
	for key in params:
		mat.set_shader_parameter(key,params[key])
	node.material_override = mat
	parent.add_child(node)
	node.position = pos
	return mat

func title(parent: Node3D, caption: String, pos: Vector3, pixels: float) -> Label3D:
	var label := Label3D.new()
	label.text = caption
	label.pixel_size = pixels
	label.font_size = 60
	label.outline_size = 9
	label.modulate = Color("fff3d4")
	label.position = pos
	parent.add_child(label)
	return label

func build_pack():
	add_child(box)
	var depth := .68
	var metal := Color("7786a3")
	var navy := Color("192848")
	# Leave the slot hollow. The cards travel between the two walls.
	for z in [-.04,-depth+.04]:
		part(box,Vector3(1.76,2.63,.07),Vector3(0,-.17,z),navy)
	for side in [-1,1]:
		part(box,Vector3(.09,2.18,depth),Vector3(side*.93,-.21,-depth/2),metal)
		var pin := part(box,Vector3(.16,.27,.12),Vector3(side*.86,-.46,.05),metal)
		locks.append(pin)
	mouth = part(box,Vector3(1.7,.054,.06),Vector3(0,1.15,-.04),Color("ffdc86"))
	mouth.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	box.add_child(lid)
	lid.position = Vector3(0,1.14,-depth)
	part(lid,Vector3(1.56,.32,depth),Vector3(0,.24,depth/2),navy)
	for side in [-1,1]:
		part(lid,Vector3(.09,.08,depth),Vector3(.7*side,.06,depth*.5),metal)
	part(lid,Vector3(1.26,.08,.08),Vector3(0,.06,depth*.84),metal)
	var strip := part(lid,Vector3(.95,.05,.05),Vector3(0,.04,depth*.8),Color("ffcc72"))
	strip.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# Two matching UV regions keep the illustration continuous across the hinge.
	panels.append(face(lid,Vector2(WIDTH,.5),Vector3(0,.25,depth+.005),CASE,
		{"art":PACK,"region":Vector4(82,55,856,213)}))
	panels.append(face(box,Vector2(WIDTH,2.78),Vector3(0,-.25,.005),CASE,
		{"art":PACK,"region":Vector4(82,268,856,1186)}))
	digit = title(box,str(count),Vector3(-.39,-.44,.02),.008)
	var rng := RandomNumberGenerator.new()
	rng.seed = 137
	for i in 54:
		var dot := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radial_segments = 6
		mesh.rings = 3
		dot.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color("ffdb83") if i%2 else Color("fffcef")
		dot.material_override = mat
		add_child(dot)
		motes.append([dot,rng.randf_range(-4.4,4.4),rng.randf_range(2.,7.),rng.randf_range(.0,.32)])

func _ready():
	for arg in OS.get_cmdline_user_args():
		if not delivery and arg.begins_with("--cards="):
			count = clampi(arg.get_slice("=",1).to_int(),1,4)
	add_child(camera)
	camera.position.z = 14
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 8
	camera.current = true
	var light := DirectionalLight3D.new()
	add_child(light)
	light.rotation_degrees = Vector3(-28,32,0)
	light.light_energy = 2.
	sky = face(self,Vector2(26,10),Vector3(0,0,-6),SKY,{})
	build_pack()
	for i in NAMES.size():
		var card := Node3D.new()
		add_child(card)
		var core := part(card,Vector3(1.91,2.82,.055),Vector3.ZERO,Color("abbfde"))
		core.scale.x = .96
		var back := face(card,Vector2(2,3),Vector3(0,0,.03),CARD,{"index":-1,"frame":BACK,"shine":-1.3})
		var front := Node3D.new()
		card.add_child(front)
		front.rotation.y = PI
		var kind: int = KINDS[i]
		var accent := Color(ACCENTS[kind])
		var mat := face(front,Vector2(2,3),Vector3(0,0,.03),CARD,
			{"index":i,"art":ART[i],"frame":BACK,"accent":accent})
		title(front,CATEGORIES[kind],Vector3(0,-1.265,.042),.00195).modulate = accent
		title(front,NAMES[i],Vector3(0,-1.02,.041),.0042 if i==2 else .0054)
		cards.append({"node":card,"mat":mat,"back":back,"focus":0.})
	var ui := CanvasLayer.new()
	add_child(ui)
	ui.add_child(button)
	ui.add_child(hint)
	button.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	button.offset_left = -108
	button.offset_right = 108
	button.offset_top = -76
	button.offset_bottom = -26
	button.add_theme_font_size_override("font_size",19)
	for style in ["normal","hover","pressed","focus"]:
		var panel := StyleBoxFlat.new()
		panel.bg_color = Color("173456") if style=="normal" else Color("276d88")
		panel.border_color = Color("65e9ff")
		panel.set_border_width_all(1)
		panel.set_corner_radius_all(24)
		button.add_theme_stylebox_override(style,panel)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	hint.set_anchors_preset(Control.PRESET_CENTER_TOP)
	hint.offset_left = -300
	hint.offset_right = 300
	hint.offset_top = 30
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size",24)
	hint.modulate = Color("fff2d6")
	restart()

func restart():
	digit.text = str(count)
	digit.visible = count!=3
	for mat in panels:
		mat.set_shader_parameter("count",count)
	clock = 0.
	active = -1
	auto = false
	hover = -1
	revealed.clear()
	button.hide()
	hint.hide()
	for card in cards:
		card.focus = 0.
		card.node.hide()
	_process(0.)

func action():
	if active>=0 or clock<3.:
		return
	if revealed.size()==count:
		if delivery:
			finished.emit()
		else:
			restart()
	else:
		auto = true
		choose_next()

func choose_next():
	for i in count:
		if i not in revealed:
			choose(i)
			return

func choose(i: int):
	active = i
	turning = 0.
	tone(390.,.18,1.8)

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if not delivery and event.keycode>=KEY_1 and event.keycode<=KEY_4:
			count = event.keycode-KEY_1+1
			restart()
		elif not delivery and event.keycode==KEY_R:
			restart()
		elif event.keycode==KEY_SPACE:
			action()
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		if active<0 and clock>=3.:
			var i := pick(event.position)
			if i>=0 and i not in revealed:
				choose(i)

func pick(point: Vector2) -> int:
	var pos := camera.project_position(point,14.)
	for i in count:
		var node: Node3D = cards[i].node
		var d := (pos-node.position).abs()
		if d.x<node.scale.x and d.y<1.5*node.scale.y:
			return i
	return -1

func tone(hz: float, duration: float, sweep: float):
	if not sounds.has(hz):
		var stream := AudioStreamWAV.new()
		stream.mix_rate = 22050
		stream.format = AudioStreamWAV.FORMAT_16_BITS
		var bytes := PackedByteArray()
		var n := int(duration*stream.mix_rate)
		bytes.resize(n*2)
		for j in n:
			var u := float(j)/n
			var phase := TAU*hz*duration*(u+.5*(sweep-1.)*u*u)
			var sample := sin(phase)+.28*sin(phase*2.02)
			bytes.encode_s16(j*2,int(5300.*sample*smoothstep(0.,.03,u)*pow(1.-u,2.)))
		stream.data = bytes
		sounds[hz] = stream
	var player := AudioStreamPlayer.new()
	add_child(player)
	player.stream = sounds[hz]
	player.finished.connect(player.queue_free)
	player.play()

func animate_pack(prev: float):
	box.visible = clock<2.96
	var arrival := smoothstep(0.,.61,clock)
	var drop := smoothstep(1.26,1.98,clock)
	var exit := smoothstep(2.39,2.96,clock)
	box.position = Vector3(0,5.*(1.-arrival)-1.9*drop-5.*exit,0)
	box.rotation = Vector3(-.14-.18*drop,-.72*(1.-arrival)-.12+.05*sin(clock*4.),.2*(1.-arrival))*(1.-drop)
	box.scale = Vector3.ONE*(.64+.88*arrival-.77*drop)
	mouth.visible = clock>1.36
	var unlock := smoothstep(1.02,1.26,clock)
	for i in 2:
		locks[i].position.x = (2*i-1)*(.86+.21*unlock)
		locks[i].rotation.z = (2*i-1)*unlock*.63
	lid.rotation.x = -1.99*smoothstep(1.24,1.67,clock)+.21*smoothstep(1.67,1.86,clock)
	var lit := 0
	for i in count:
		var beat := .55+.44*i/count
		if clock>=beat:
			lit+=1
			if prev<beat: tone(660.+i*110.,.13,1.05)
	panels[1].set_shader_parameter("lights",lit)
	if prev<1.09 and clock>=1.09: tone(160.,.14,.18)
	if prev<1.34 and clock>=1.34: tone(240.,.43,3.)
	for mote in motes:
		var u := clampf((clock-1.42-mote[3])/1.27,0.,1.)
		var dot: Node3D = mote[0]
		dot.visible = u>0. and u<1.
		dot.position = Vector3(mote[1]*u, .1+u*mote[2]-4.*u*u,2.)
		dot.scale = Vector3.ONE*.065*sin(PI*u)

func _process(dt):
	var prev := clock
	clock += dt
	var aspect := get_viewport().get_visible_rect().size.aspect()
	camera.size = maxf(8.,(count*2.9+.5)/aspect)
	animate_pack(prev)
	if clock>=3. and prev<3. and count==1:
		choose(0)
	if active>=0:
		turning += dt
		if turning>=.34 and active not in revealed:
			revealed.append(active)
			tone(880.,.52,1.04)
		if turning>=1.24:
			active = -1
			if auto: choose_next()
	var ready_now := clock>=3. and active<0
	var complete := revealed.size()==count
	button.visible = ready_now
	button.text = ("Torna a bordo" if delivery else "Riapri il box") if complete else "Scopri tutte"
	hint.visible = ready_now
	hint.text = ("Figurine a bordo" if delivery else "Raccolta completa") if complete else "Scegli una figurina"
	hover = pick(get_viewport().get_mouse_position()) if ready_now else -1
	var flare := smoothstep(1.24,1.65,clock)*(1.-smoothstep(1.9,2.8,clock))
	var zoom := 0.
	if active>=0:
		zoom = smoothstep(0.,.45,turning)*(1.-smoothstep(.88,1.24,turning))
	sky.set_shader_parameter("glow",flare+.6*zoom)
	for i in count:
		var card: Dictionary = cards[i]
		var node: Node3D = card.node
		var offset := i-(count-1)*.5
		var start := 1.78+.074*i
		var lift := smoothstep(start,start+.39,clock)
		var spread := smoothstep(start+.39,start+.72,clock)
		var settle := smoothstep(2.56+.027*i,2.98,clock)
		node.visible = lift>0.
		var focus := 1. if hover==i and i not in revealed else 0.
		card.focus = lerpf(card.focus,focus,1.-exp(-dt*15.))
		# Local half-height 1.17. At release the lower edge is at 1.49,
		# above the rim at 1.14. Only then can lateral motion begin.
		var slot := box.to_global(Vector3(0,lerpf(-.17,2.66,lift),-.17-.105*i))
		var fan := slot.lerp(Vector3(offset*1.72,1.32-.23*offset*offset,-.1*i),spread)
		var row := Vector3(offset*2.92,.17*card.focus,0.)
		# Let the stack settle first. Ease each card to rest as it is picked.
		var drift := smoothstep(2.94,3.55,clock)*(1.-zoom)
		drift *= 1.-float(card.focus)
		if i==active:
			drift *= 1.-smoothstep(0.,.16,turning)
		elif i in revealed:
			drift = 0.
		var phase := clock*(1.46+.085*i)+i*2.15
		row.y += .105*sin(phase)*drift
		var tilt := Vector3(.033*cos(phase),.085*sin(.83*phase),.029*sin(.72*phase))*drift
		var rot := PI if i in revealed else 0.
		var size: float = 1.28+.09*card.focus
		if i==active:
			row = row.lerp(Vector3(0,0,3.),zoom)
			rot = PI*smoothstep(.12,.56,turning)
			size = lerpf(size,1.86,zoom)
		elif active>=0:
			# Preserve order on each side, even when the outside card is chosen.
			var rank := i if i<active else i-1
			var side := -1. if rank<(count-1)/2. else 1.
			var dist := rank if side<0. else count-2-rank
			row = row.lerp(Vector3(side*((4.55 if count==4 else 3.47)-dist*1.86),-.18,-1.),zoom)
			size = lerpf(size,.83,zoom)
		node.position = fan.lerp(row,settle)
		node.rotation = tilt+box.rotation*(1.-spread)+Vector3(0,rot,-offset*.32*spread*(1.-settle))
		node.scale = Vector3.ONE*lerpf(lerpf(.78*box.scale.x,.82,spread),size,settle)
		card.back.set_shader_parameter("shine",-1.3+drift*(.64+.53*sin(phase*.83)))
		card.mat.set_shader_parameter("shine",1.3-2.6*smoothstep(.3,.86,turning) if i==active else -1.3)
