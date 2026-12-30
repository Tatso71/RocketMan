extends Node3D
const Beast = preload("res://arcade/verme.gd")
const JAWS = preload("res://arcade/cast/worm_jaws.png")
const BODY = preload("res://arcade/duna_worm.png")
var head := Node3D.new()
var plates: Array[Sprite3D] = []
var exposed: Array[Sprite3D] = []
var upper: Sprite3D
var lower: Sprite3D
var side: Sprite3D

func _piece(parent: Node3D, tex: Texture2D, region: Rect2, width: float, z: float) -> Sprite3D:
	var part := Sprite3D.new()
	part.texture = tex
	part.region_enabled = true
	part.region_rect = region
	part.pixel_size = width/region.size.x
	part.position.z = z
	part.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	parent.add_child(part)
	return part

func _init() -> void:
	for i in 1+3*(Beast.PRESSURE.size()-1):
		exposed.append(_piece(self,BODY,Rect2(1570,126,492,493),1.,0.))
	for i in Beast.PRESSURE.size():
		plates.append(_piece(self,BODY,Rect2(1570,126,492,493),.68+.037*i,.018*i))
	add_child(head)
	_piece(head,JAWS,Rect2(86,40,462,575),.78,0.)
	upper = _piece(head,JAWS,Rect2(665,148,520,318),.77,.04)
	lower = _piece(head,JAWS,Rect2(65,776,498,309),.75,.05)
	side = _piece(head,JAWS,Rect2(750,747,401,363),.44,.08)

func _ground_pose(w: Beast) -> void:
	transform = Transform3D.IDENTITY
	var count := 1+(w.exposed.size()-1)*3
	var squash := sin(PI*w.impact/.16)
	var breath := sin(w.age*11.)
	var tint := Color.WHITE.lerp(Color(2.,1.45,1.22),smoothstep(0.,.13,w.flash))
	# The red collar already belongs to the head. Compress the rings behind
	# its socket when a wall pushes the jaws back towards the tail.
	var offset := minf(.14,w.jaw_space-.76)
	var neck := w.exposed[0]+Vector2((offset-.49)*w.crawl_dir,0.)
	# Intermediate rings overlap the joints, even on bends and landings.
	for i in exposed.size():
		var part := exposed[i]
		part.visible = i<count
		if not part.visible:
			continue
		var index := floori(i/3.)
		var a := w.exposed[index]
		var b := w.exposed[mini(index+1,w.exposed.size()-1)]
		var along := float(i)/maxi(1,count-1)
		var at := a.lerp(b,float(i%3)/3.)
		var axis := b.direction_to(a)
		if axis==Vector2.ZERO:
			axis = w.exposed[index].direction_to(w.exposed[index-1]) if index>0 else Vector2(w.crawl_dir,0.)
		var wave := sin(w.age*12.-i*.77)
		var behind := (neck.x-at.x)*w.crawl_dir
		if behind<.0 and absf(at.y-neck.y)<.65 and (at.x-w.exposed[0].x)*w.crawl_dir<.32:
			at.x = neck.x
			if i>0 and absf(at.y-neck.y)<.15:
				part.visible = false
				continue
		at.y += .035*wave+.07*sin(PI*along)-.05*squash
		part.position = Vector3(at.x,at.y,-.32-.012*i)
		part.flip_h = axis.x>0.
		part.rotation.z = atan2(axis.y,absf(axis.x))*signf(axis.x if axis.x!=0. else -1.)+.06*wave
		var size := (.87-.37*along*along)*(1.+.045*wave)
		part.scale = Vector3(size*(1.+.09*squash),size*(1.-.2*squash),1.)
		part.modulate = tint.darkened(.16*along+.055*(i%2))
	var at := w.exposed[0]
	head.position = Vector3(at.x+offset*w.crawl_dir,at.y+.09+.03*breath-.06*squash,-.15)
	head.rotation.z = w.crawl_dir*(.1+.055*breath-.44*smoothstep(0.,10.,w.fall_speed))
	if w.burrowing:
		head.rotation.z -= w.crawl_dir*smoothstep(0.,.15,w.age)
	_jaws(w,.32+.14*breath+.26*squash)
	head.scale *= Vector3(-w.crawl_dir*.9,.87*(1.-.17*squash),1.)
func sync(w: Beast) -> void:
	var uncovered := w.phase==Beast.Phase.EXPOSED
	for plate in plates:
		plate.visible = not uncovered
	head.visible = true
	if uncovered:
		_ground_pose(w)
		return
	for part in exposed:
		part.visible = false
	position = Vector3(w.base.x,w.base.y,-.36)
	# Local Y points out of the rock. The head turns from that axis
	# towards local -X as the neck bends during emergence.
	basis = Basis(Vector3.BACK,w.normal.angle()-PI*.5)*Basis.from_scale(Vector3(-w.facing,1.,1.))
	var y := (w.center-w.base).dot(w.normal)
	for i in plates.size():
		var u := float(i)/plates.size()
		var p := plates[i]
		p.position.x = .18*sin(PI*u)*w.bend-w.reach*u*u
		p.position.y = lerpf(lerpf(-.34,y-.22,u),lerpf(-.23,y,sin(u*PI*.5)),w.bend)
		p.rotation.z = lerpf(.07*sin(u*PI),u*.83,w.bend)
		p.scale = Vector3(.9-.06*w.bend,1.,1.)
	head.position = Vector3(-w.reach,y,.14)
	head.rotation.z = lerpf(-PI*.5,-.45*(1.-w.lift)-.12*w.gape,w.bend)
	_jaws(w,w.gape)

func _jaws(w: Beast,g: float) -> void:
	# Rotate around the two rear hinges, then drive the near chisel forward.
	upper.rotation.z = .39-.74*g
	lower.rotation.z = -.38+.69*g
	upper.position = Vector3(.04,.17,.04)+Vector3(-.32-.09*g,0,0).rotated(Vector3.BACK,upper.rotation.z)
	lower.position = Vector3(.04,-.17,.05)+Vector3(-.32-.09*g,0,0).rotated(Vector3.BACK,lower.rotation.z)
	side.position.x = -.20+.21*g
	side.rotation.z = .18*g
	head.scale = Vector3(1.+.11*g,1.-.06*g,1.)
	for part in head.get_children():
		part.modulate = Color.WHITE.lerp(Color(2.4,1.8,1.5),smoothstep(0.,.13,w.flash))
