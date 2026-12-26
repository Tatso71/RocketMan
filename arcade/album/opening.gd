extends "res://arcade/album/pack_model.gd"
signal finished
var delivery := false
var more_boxes := false
var read_time := 0.
var selection := [3,4,5,1]
var rewards := {}
var magic := preload("res://arcade/album/duplicate_fx.gd").new()
# Provisional rarity and payout, independent of box size.
const RARITY := [1,0,2,3,1,4]
const PAYOUT := [{"gem":"blue","amount":1},{"gem":"green","amount":1},{"gem":"red","amount":1},
	{"gem":"violet","amount":1},{"gem":"gold","amount":1}]

static func pack_cards(n: int, cell: Vector2i) -> Array:
	if n==3:
		return [3,4,5]
	if n==4:
		return [0,1,2,4]
	var result := []
	for i in n:
		result.append(posmod(cell.x+cell.y+i,NAMES.size()))
	return result
const NOTES := [
	"Sulle rocce di Ocra\nbrilla anche al buio.\nSegui la sua scia.",
	"Tra radici e felci\nsi nasconde la\nLiana affamata.",
	"Il guscio lo protegge.\nColpiscilo in volo\nquando si apre.",
	"Pilota e papà di Nina.\nInsieme a Robbie\ncerca la via di casa.",
	"Porta i tesori a bordo.\nSa come Nina vuole\nla pizza. Ma come?",
	"Due colpi vicini,\npoi una pausa. È il\nsaluto di papà."
]
const NAMES := ["Luccivola","Viridia","Saltabaccello","Elio","Robbie","Nina"]
const ART := [preload("stickers/luccivola_card.png"),preload("../story/planets/viridia.png"),preload("stickers/saltabaccello_card.png"),preload("stickers/elio_card.png"),preload("stickers/robbie_card.png"),preload("stickers/nina_card.png")]
const BACK := preload("back.png")
enum Kind { FAUNA, PLANET, MONSTER, CHARACTER, WEAPON, SECRET }
const KINDS := [Kind.FAUNA,Kind.PLANET,Kind.MONSTER,Kind.CHARACTER,Kind.CHARACTER,Kind.CHARACTER]
const CATEGORIES := ["FAUNA","PIANETA","MOSTRO","PERSONAGGIO","ARMA","SEGRETO"]
const ACCENTS := ["6affad","59dcff","ff793f","ffd366","ff475f","c794ff"]
const CARD := preload("card.gdshader")
const SKY := preload("sky.gdshader")
var camera := Camera3D.new()
var cards := []
var revealed := []
var motes := []
var sky: ShaderMaterial
var button := Button.new()
var hint := Label.new()
var clock := 0.
var active := -1
var turning := 0.
const FLIP_DELAY := .10
var batch: Array[int] = []
var effects := {}
var hover := -1
var sounds := {}

func build_motes():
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
	build_motes()
	for i in selection:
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
		title(front,CATEGORIES[kind],Vector3(0,-.415,.042),.00218).modulate = accent
		title(front,NAMES[i],Vector3(0,1.094,.041),.00335 if i==2 else .0041)
		var note := title(front,NOTES[i],Vector3(0,-.911,.043),.00247)
		note.outline_size = 3
		note.modulate = Color("e6f4ff")
		cards.append({"node":card,"mat":mat,"back":back,"focus":0.})
	var ui := CanvasLayer.new()
	add_child(ui)
	ui.add_child(magic)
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
	set_count(count)
	clock = 0.
	active = -1
	batch.clear()
	magic.hide()
	for effect in effects.values(): effect.hide()
	hover = -1
	revealed.clear()
	button.hide()
	hint.hide()
	for card in cards:
		card.focus = 0.
		card.node.hide()
	_process(0.)

func action():
	if active>=0 or not batch.is_empty() or clock<3.:
		return
	if revealed.size()==count:
		if delivery:
			finished.emit()
		else:
			restart()
	else:
		for i in count:
			if i in revealed:
				continue
			batch.append(i)
			if rewards.has(i) and not effects.has(i):
				effects[i] = magic.get_script().new()
				magic.get_parent().add_child(effects[i])
		turning = 0.
		tone(390.,.18,1.8)

func _turn_batch(dt: float) -> void:
	turning += dt
	var duration := 0.
	for rank in batch.size():
		var i := batch[rank]
		var delay := rank*FLIP_DELAY
		var elapsed := turning-delay
		duration = maxf(duration,delay+(2.65 if rewards.has(i) else .62))
		if elapsed>=.34 and i not in revealed:
			revealed.append(i)
			if rank==0:
				tone(880.,.52,1.04)
		if rewards.has(i) and elapsed>=.42:
			var at := camera.unproject_position(cards[i].node.global_position)
			effects[i].play_at(at,elapsed-.42,rewards[i])
			effects[i].scale *= minf(.78,8./camera.size)
	if turning>=duration:
		for effect in effects.values(): effect.hide()
		batch.clear()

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
		if active<0 and batch.is_empty() and clock>=3.:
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
	if not batch.is_empty():
		_turn_batch(dt)
	elif active>=0:
		turning += dt
		if turning>=.34 and active not in revealed:
			revealed.append(active)
			tone(880.,.52,1.04)
		var duplicate := rewards.has(active)
		if duplicate and turning>=.42:
			magic.play_at(get_viewport().get_visible_rect().size*.5,turning-.42,rewards[active])
		if turning>=(2.65 if duplicate else 1.24):
			magic.hide()
			active = -1
	var ready_now := clock>=3. and active<0 and batch.is_empty()
	var complete := revealed.size()==count
	if ready_now and complete and more_boxes:
		read_time += minf(dt,.1)
		if read_time>=3.:
			set_process(false)
			finished.emit()
			return
	button.visible = ready_now
	button.text = ("Prossimo box" if more_boxes else "Torna a bordo" if delivery else "Riapri il box") if complete else "Apri tutte"
	hint.visible = ready_now
	hint.text = ("Figurine a bordo" if delivery else "Raccolta completa") if complete else "Scegli una figurina"
	hover = pick(get_viewport().get_mouse_position()) if ready_now else -1
	var flare := smoothstep(1.24,1.65,clock)*(1.-smoothstep(1.9,2.8,clock))
	var zoom := 0.
	if active>=0:
		var end := 1.24 if not rewards.has(active) else 2.58
		zoom = smoothstep(0.,.45,turning)*(1.-smoothstep(end-.36,end,turning))
	sky.set_shader_parameter("glow",flare+.6*zoom)
	for i in count:
		var card: Dictionary = cards[i]
		var node: Node3D = card.node
		var offset := i-(count-1)*.5
		var start := 1.78+.074*i
		var lift := smoothstep(start,start+.39,clock)
		var spread := smoothstep(start+.39,start+.72,clock)
		var settle := smoothstep(2.56+.027*i,2.98,clock)
		var batch_index := batch.find(i)
		var flipping := i==active or batch_index>=0
		var elapsed := turning-maxi(0,batch_index)*FLIP_DELAY
		node.visible = lift>0. and not (rewards.has(i) and i in revealed and (not flipping or elapsed>=1.27))
		var focus := 1. if hover==i and i not in revealed and batch.is_empty() else 0.
		card.focus = lerpf(card.focus,focus,1.-exp(-dt*15.))
		# Local half-height 1.17. At release the lower edge is at 1.49,
		# above the rim at 1.14. Only then can lateral motion begin.
		var slot := box.to_global(Vector3(0,lerpf(-.17,2.66,lift),-.17-.105*i))
		var fan := slot.lerp(Vector3(offset*1.72,1.32-.23*offset*offset,-.1*i),spread)
		var row := Vector3(offset*2.92,.17*card.focus,0.)
		# Let the stack settle first. Ease each card to rest as it is picked.
		var drift := smoothstep(2.94,3.55,clock)*(1.-zoom)
		drift *= 1.-float(card.focus)
		if flipping:
			drift *= 1.-smoothstep(0.,.16,elapsed)
		elif i in revealed:
			drift = 0.
		var phase := clock*(1.46+.085*i)+i*2.15
		row.y += .105*sin(phase)*drift
		var tilt := Vector3(.033*cos(phase),.085*sin(.83*phase),.029*sin(.72*phase))*drift
		var rot := PI if i in revealed else 0.
		var size: float = 1.28+.09*card.focus
		if flipping:
			if i==active:
				row = row.lerp(Vector3(0,0,3.),zoom)
			rot = PI*smoothstep(.12,.56,elapsed)
			size = lerpf(size,1.86,zoom)
			if rewards.has(i):
				size *= 1.-.999*smoothstep(1.05,1.27,elapsed)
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
		card.mat.set_shader_parameter("shine",1.3-2.6*smoothstep(.3,.86,elapsed) if flipping else -1.3)
