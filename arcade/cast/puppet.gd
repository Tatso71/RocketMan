extends Node3D

## All poses are local to the art. The game positions the actor and owns its collider.
var kind: String
var mirror: Node3D
var body: Node3D
var head: Node3D
var hand: Node3D
var free_hand: Node3D
var pack: Node3D
var grips: Node3D
var climb_limbs: Array[Node3D] = []
var sleeves: Array[Node3D] = []
var forearms: Array[Node3D] = []
var gloves: Array[Node3D] = []
var thighs: Array[Node3D] = []
var boots: Array[Node3D] = []
const RUNG := preload("res://arcade/burrow.gd").RUNG
var shoulder: Node3D
var shoulder_anchor := Vector3(.037,-.136,0.)
var sleeve: Node3D
var arm: Node3D
var tip: Node3D
var launchers: Array[Node3D] = []
var funnel: Node3D
var turbine: Node3D
var intake_open := 0.
var aurora: Node3D
var rings: Array[Node3D] = []
var legs: Array[Node3D] = []
var knees: Array[Node3D] = []
var soles: Array[Node3D] = []
const Stride = preload("res://arcade/cast/stride.gd")
var _stride := Stride.new()
var _running := false
var elbows: Array[Node3D] = []
var fins: Array[Node3D] = []
var _stroke := 0.
var _kick := 0.
var _swim_time := -1.
var wings: Array[Node3D] = []
var jets: Array[Node3D] = []
var clog := 0.
var bubbles: Array[Node3D] = []
var swimming := false
var climbing := false
var projecting := false
var speaking := false
var mouth: Node3D
const MOUTH_SHAPES := [Vector2(1.,.22),Vector2(.92,.9),Vector2(.62,1.15),Vector2(1.05,.48),
	Vector2(.85,.96),Vector2(1.,.22),Vector2(.74,1.1),Vector2(1.04,.5)]
var celebration := -1.
var _eye_aperture := .46
var _suit: Array[ShaderMaterial] = []
var _stain := Vector4.ZERO
var _flash: StandardMaterial3D
var _flashing := false
var _uncloaked := {}
var belt_lights: Array[MeshInstance3D] = []

func set_cloak(active: bool) -> void:
	var cloaked := not _uncloaked.is_empty()
	if active==cloaked:
		return
	if active:
		var cloak := ShaderMaterial.new()
		cloak.shader = preload("res://arcade/cast/cloak.gdshader")
		for part in find_children("*","MeshInstance3D",true,false):
			if part.mesh is QuadMesh:
				continue
			_uncloaked[part] = part.material_override
			part.material_override = cloak
	else:
		for part in _uncloaked:
			part.material_override = _uncloaked[part]
		_uncloaked.clear()

func pose(t: float, velocity: Vector2, facing: float, grounded: bool, thrust: bool,
		aim: Vector2, charge: float, squash: float, hit: float) -> void:
	var side := -1. if facing < 0. else 1.
	mirror.basis = Basis.from_scale(Vector3(side,1,1))
	var speed := clampf(absf(velocity.x)*.24,0.,1.)
	var hop := sin(t*5.)
	var compression := clampf(squash,-1.,1.)*.22
	body.scale = Vector3(1.+compression*.65, 1.-compression, 1.)
	_flash_hit(hit)
	if kind == "hero":
		_explore(t,velocity,side,grounded,thrust,aim,clampf(charge,0.,1.),compression)
		return
	body.position.y = .023*hop - compression*.51
	body.rotation.z = hop*.044 + hit*.14
	match kind:
		"echofin", "mossback", "sporello":
			if grounded:
				speed = minf(1.,speed*3.)
			var fall := clampf(-velocity.y/7.,0.,1.) if not grounded else 0.
			speed *= 1.-fall
			body.position.y = (absf(sin(t*11.))*.052*speed) - compression*.51
			body.rotation.z = body.rotation.z*.52-.10*fall
			for i in legs.size():
				var phase := i%2!=int(i/2)%2
				var spread := signf(legs[i].position.x)
				legs[i].rotation.z = speed * (.27 if phase else -.27) * cos(t*11.) + fall*.35*spread
			if head:
				head.rotation.z = .08*sin(t*4.)
			for fin in wings:
				fin.rotation.z = .142*sin(t*7.)
		"luccivola":
			wings[0].rotation.z = .22 + sin(t*23.)*.31
			wings[1].rotation.z = -.55 + sin(t*23.)*.32
			body.rotation.z = .073*hop - speed*.115
		"robbie":
			body.rotation.z -= speed*.2
			if celebration>=0.:
				# Two turns around the local vertical axis, easing to a stop.
				var turn := 1.-pow(1.-clampf(celebration,0.,1.),3.)
				mirror.basis = Basis(Vector3.UP,TAU*2.*turn)*mirror.basis
				body.position.y = 0.
				body.rotation.z = 0.
			var blink := clampf((1.-cos(t*1.93+1.))*180.,.09,1.)
			_eye_aperture = lerpf(_eye_aperture,1. if projecting else .46,.28)
			head.scale.y = _eye_aperture if projecting else _eye_aperture*blink
			if mouth:
				mouth.visible = speaking and not projecting
				head.position.y = lerpf(head.position.y,.045 if mouth.visible else 0.,.32)
				if mouth.visible:
					var syllable := posmod(floori(t*9.),8)
					var shape: Vector2 = MOUTH_SHAPES[syllable]
					mouth.scale = mouth.scale.lerp(Vector3(shape.x,shape.y,1.),.55)
				else:
					mouth.scale = Vector3(1.,.22,1.)
			wings[0].rotation.z = sin(t*21.)*.28
			wings[1].rotation.z = -sin(t*21.)*.28

func _explore(t: float, velocity: Vector2, side: float, grounded: bool,
		thrust: bool, aim: Vector2, charge: float, compression: float) -> void:
	var on_ladder := climbing and not swimming and not thrust
	var on_land := grounded and not (on_ladder or swimming or thrust)
	if not on_land:
		_stride.reset()
	var run := on_land and _stride.advance(t,position.x,side,scale.y,velocity.x)
	if _running and not run:
		for i in 2:
			legs[i].transform = Transform3D(Basis.IDENTITY,Vector3(.173*(2*i-1),-.321,-.125*(2*i-1)))
			knees[i].transform = Transform3D(Basis.IDENTITY,Vector3(0,-.214,0))
			soles[i].transform = Transform3D(Basis.IDENTITY,Vector3(.042,-.335,0))
		elbows[0].rotation.z = 0.
		arm.position.y = 0.
	_running = run
	for fin in fins:
		fin.visible = swimming
	arm.visible = not swimming and (not on_ladder or charge > .001 or funnel.visible)
	grips.visible = on_ladder
	hand.visible = not on_ladder
	free_hand.visible = swimming
	for leg in legs:
		leg.visible = not on_ladder
	if not on_ladder:
		pack.position = Vector3(-.439,-.055,-.126)
		pack.rotation = Vector3.ZERO
		pack.scale = Vector3.ONE
		body.position.x = 0.
		head.position = Vector3(.05,.38,.07)
		head.scale = Vector3.ONE
		head.rotation = Vector3(0,.52,0)
	for bubble in bubbles:
		bubble.visible = swimming
	for i in jets.size():
		jets[i].visible = thrust and not swimming
		var sputter := .46+.19*sin(24.*t+2.*i)+.09*sin(49.*t)
		jets[i].scale.y = (1.+.14*sin(37.*t+2.*i))*(1.-clog*sputter)
		jets[i].rotation.z = -.37*clampf(velocity.x*.26*side,-1.,1.) + .087*(i-(jets.size()-1)*.5)
	if swimming:
		_swim(t,velocity)
		return
	if _swim_time>=0.:
		_swim_time = -1.
		for i in 2:
			knees[i].rotation.z = 0.
			elbows[i].rotation.z = 0.
			legs[i].position = Vector3(.173*(2*i-1),-.321,-.125*(2*i-1))
	for leg in legs:
		leg.position.y = -.321
	# Keep even the glove and its raised fingers behind the torso in profile.
	hand.position = Vector3(.102,-.116,-.585)
	free_hand.position = Vector3(.211,-.116,-.128)
	hand.scale.y = 1.
	free_hand.scale.y = 1.
	head.position.y = .38
	if on_ladder:
		_climb(velocity.y,side,1. if funnel.visible else charge)
	elif run:
		_run(side,aim,charge,compression)
	else:
		_stand_or_fly(t,grounded,thrust,aim,charge,compression)
	if arm.visible:
		_aim(t,Vector2(aim.x*side,aim.y),charge)

func _stand_or_fly(t: float, grounded: bool, thrust: bool, aim: Vector2,
		charge: float, compression: float) -> void:
	var airborne := 0. if grounded else 1.
	# Keep both soles at -0.87 m throughout the idle and landing poses.
	body.position.y = -compression*.87
	body.rotation.z = (charge*.084-(.27 if thrust else .113))*airborne
	legs[0].rotation.z = (-.29 if thrust and jets.size()==1 else -.97)*airborne
	legs[1].rotation.z = 1.04*airborne
	hand.rotation.z = -.09 + airborne*.69
	head.rotation.z = -body.rotation.z*.39 + aim.y*.14
	head.position.y = .38 + .006*sin(t*3.)

func _run(side: float, aim: Vector2, charge: float, compression: float) -> void:
	var squash := compression+_stride.squeeze
	body.scale = Vector3(1.+squash*.65,1.-squash,1.)
	body.position.y = _stride.bounce-.87*compression
	body.rotation.z = -.158*_stride.lean+.043*_stride.counter
	head.rotation.z = -.6*body.rotation.z+aim.y*.14
	head.position.y = .38-.32*_stride.squeeze
	pack.position.y -= .44*_stride.squeeze
	pack.rotation.z = .09*_stride.counter
	# The far arm advances with the near boot.
	hand.rotation.z = -.09-.94*_stride.counter
	elbows[0].rotation.z = .53*absf(_stride.lean)-.21*_stride.counter
	arm.position.y = _stride.bounce*.74*(1.-charge)
	for i in 2:
		_place_boot(i,_stride.feet[i],side)

func _place_boot(i: int, foot: Vector3, side: float) -> void:
	# Work in the actor frame. The boot is independent of the torso's lean
	# and squash, and its lowest corner clears the floor as the toe rolls.
	var depth := -.125*(2*i-1)
	var centre := Vector3((foot.x-position.x)*side/scale.x,
			-.87+foot.y/scale.y+.209*absf(sin(foot.z)),depth)
	var shoe := Transform3D(Basis(Vector3.BACK,foot.z),centre)
	var ankle := shoe*Vector3(-.042,.15,0.)
	# Rotate the hips into the step so the short legs never cross at full reach.
	var hip_x := lerpf(.173*(2*i-1),centre.x*.38,absf(_stride.lean))
	var hip := body.transform*Vector3(hip_x,-.321,depth)
	var span := ankle-hip
	var forward := Vector3(-span.y,span.x,0.).normalized()
	var bend := sqrt(maxf(0.,.212*.212-span.length_squared()*.25))
	var knee := hip+span*.536+forward*bend
	var thigh := _bone(hip,knee,.214)
	var shin := _bone(knee,ankle,.185)
	legs[i].transform = body.transform.affine_inverse()*thigh
	knees[i].transform = thigh.affine_inverse()*shin
	soles[i].transform = shin.affine_inverse()*shoe

func _bone(start: Vector3, end: Vector3, length: float) -> Transform3D:
	var axis := end-start
	var orientation := Basis(Vector3.BACK,atan2(axis.x,-axis.y))
	return Transform3D(orientation*Basis.from_scale(Vector3(1.,axis.length()/length,1.)),start)

func _swim(t: float, velocity: Vector2) -> void:
	# Keep phase continuous while switching from treading water to a full stroke.
	var dt := clampf(t-_swim_time,0.,.10) if _swim_time>=0. else 0.
	_swim_time = t
	var drive := smoothstep(.1,4.65,velocity.length())
	var forward := smoothstep(.0,4.3,absf(velocity.x))
	var lift := clampf(velocity.y/4.65,-1.,1.)
	_stroke = fposmod(_stroke+dt*lerpf(3.35,6.15,drive),TAU)
	_kick = fposmod(_kick+dt*lerpf(5.1,13.2,drive),TAU)
	var lean := -.12-.99*forward-.42*maxf(0.,-lift)+.29*lift
	lean += .035*sin(_stroke*2.)
	body.rotation.z = lean
	body.scale = Vector3.ONE
	body.position = Vector3(-.035*forward,.028*cos(_stroke)+.017,0.)
	# Turn the helmet independently. The face is always above the hand path.
	head.position = Vector3(.06*(1.-forward),.407+.083*forward,.07)
	head.basis = Basis(Vector3.BACK,-lean+.21*lift+.034*sin(_stroke-.25))*Basis(Vector3.UP,.51)
	# Retract the turbines and keep the compact oxygen tanks on the back.
	pack.scale = Vector3(.66,.79,.78)
	pack.position = Vector3(-.373,-.155,-.175)
	for i in 2:
		var sign_side := 2.*i-1.
		var phase := _stroke+i*PI
		var fin_phase := _kick+i*PI
		# Extend, pull back, then tuck the elbow while bringing the glove forward.
		var upper: Node3D = hand if i==0 else free_hand
		var idle := sign_side*.98+.23*sin(phase)
		var reach := -.19+1.19*cos(phase)
		upper.position = Vector3(lerpf(sign_side*.238,.174,forward),-.126,-sign_side*.305)
		upper.rotation.z = lerpf(idle,reach,drive)-lean
		upper.scale.y = 1.+.13*drive
		elbows[i].rotation.z = lerpf(.34+.23*sin(phase-.9),.29+.93*maxf(0.,-sin(phase)),drive)
		# The foot follows the thigh with a slight delay and the blade flexes last.
		legs[i].position = Vector3(lerpf(.18,.13,forward)*sign_side,-.265-.044*forward,-.158*sign_side)
		legs[i].rotation.z = .20+lerpf(.13,.38,forward)*sin(fin_phase)+.24*sign_side*(1.-forward)
		knees[i].rotation.z = -.37+lerpf(.12,.27,forward)*sin(fin_phase-.83)
		fins[i].rotation.z = lerpf(-1.13,-.28,forward)+.26*sin(fin_phase-1.6)
		fins[i].rotation.y = .61*sign_side+.12*sin(fin_phase)
		fins[i].scale.y = .66+.40*forward
	var nozzle := body.transform * (pack.position+Vector3(-.10,.23,0.))
	for i in bubbles.size():
		var u := fposmod(t*.94+i*.257,1.)
		bubbles[i].position = nozzle+Vector3(-u*(.24+forward*1.14)+.058*sin(t*6.+i), .07+.95*u, -.27)
		bubbles[i].scale = Vector3.ONE*(.006+(.083+.022*i)*sin(u*PI))

# Each limb remains planted for half the cycle. Its partner catches
# the next rung while it moves two rungs in a smooth arc.
func _contact(height: float, index: int) -> Vector2:
	var travel := fposmod(height/RUNG-.5+index,2.)
	var swing := maxf(0.,travel-1.)
	return Vector2((2.*smoothstep(0.,1.,swing)-travel)*RUNG,sin(PI*swing))

func _link(node: Node3D, a: Vector3, b: Vector3) -> void:
	var axis := b-a
	node.position = (a+b)*.5
	node.basis = Basis(Quaternion(Vector3.UP,axis.normalized()))*Basis.from_scale(Vector3(1.,axis.length(),1.))

func _climb(vertical: float, side: float, charge: float) -> void:
	var unit := scale.y
	var shift := (floorf(position.x)+.5-position.x)*side/unit
	var balance := sin(PI*(position.y+.09)/RUNG)
	body.scale = Vector3.ONE
	body.rotation = Vector3.ZERO
	body.position = Vector3(.048*balance,.013,0.)
	head.position = Vector3(.024*balance,.41,.0)
	head.scale = Vector3.ONE*.93
	var tilt := clampf(vertical*.043,-.102,.102)
	head.rotation = Vector3(tilt,PI-.19-.082*balance,-.037*balance)
	pack.position = Vector3(0.,-.11,.299)
	pack.rotation = Vector3(0.,PI*.5,0.)
	pack.scale = Vector3(.76,.71,.76)
	if charge>.001:
		# Twist to aim while keeping one hand and both boots planted.
		head.rotation = Vector3(0.,.70,.08)
	for i in 2:
		var s := float(i*2-1)
		var grab := _contact(position.y+.244,i)
		var step := _contact(position.y-.293,1-i)
		var grip := Vector3(shift+s*(.411/unit+.076*grab.y),(.244+grab.x)/unit,-.54+.225*grab.y)-body.position
		var foot := Vector3(shift+s*(.161/unit+.037*step.y),(-.293+step.x)/unit,-.377+.233*step.y)-body.position
		var joint := Vector3(.30*s,-.067,.011)
		var elbow := (joint+grip)*.5+Vector3(s*(.158+.045*grab.y),-.118,.113)
		climb_limbs[i].visible = not (i==1 and charge>.001)
		_link(sleeves[i],joint,elbow)
		_link(forearms[i],elbow,grip)
		gloves[i].position = grip
		gloves[i].rotation.z = .19*s*grab.y
		boots[i].position = foot
		boots[i].rotation.x = -.52*step.y
		_link(thighs[i],Vector3(.158*s,-.29,0.),foot+Vector3(0.,.17,.038))

# Cross the sill with the tool stowed. Use the independent boots and gloves
# from the ladder rig for a rear view on the way in and a front view coming out.
func hatch_pose(t: float, side: float, entering: bool, turn: float, walk: float, squash: float) -> void:
	_stride.reset()
	pose(t,Vector2.ZERO,side,true,false,Vector2.RIGHT,0.,squash,0.)
	arm.scale = Vector3.ONE*maxf(.01,1.-smoothstep(0.,.43,turn))
	if turn<=0.:
		return
	arm.visible = turn<.43
	hand.visible = false
	grips.visible = true
	var stride := sin(walk*TAU*2.)
	var bounce := .055*stride*stride
	body.position.y += bounce
	body.rotation.z = .055*stride
	head.position.x = .05*(1.-turn)
	head.rotation = Vector3(.06*stride,lerpf(.52,PI if entering else 0.,turn),-.08*stride)
	var angle := turn*PI*.5*(1. if entering else -1.)
	pack.rotation.y = angle
	pack.position = Vector3(-.439*cos(angle),-.09,.30*sin(angle))
	pack.scale = Vector3.ONE*(1.-.24*turn)
	for i in 2:
		legs[i].hide()
		climb_limbs[i].visible = i==0 or not arm.visible
		var sign_side := float(2*i-1)
		var swing := sign_side*stride
		var lift := maxf(0.,swing)
		var foot := Vector3(.178*sign_side,-.87+.20*lift-bounce,-.133*swing)
		boots[i].position = foot
		boots[i].rotation.x = -.35*lift
		_link(thighs[i],Vector3(.158*sign_side,-.29,0.),foot+Vector3(0.,.17,0.))
		var joint := Vector3(.30*sign_side,-.067,.011)
		var grip := Vector3(.41*sign_side,-.43+.08*absf(swing),.21*swing+.07)
		var elbow := (joint+grip)*.5+Vector3(sign_side*.08,-.06,-.10)
		_link(sleeves[i],joint,elbow)
		_link(forearms[i],elbow,grip)
		gloves[i].position = grip
		gloves[i].rotation.z = .16*swing

func _aim(t: float, direction: Vector2, charge: float) -> void:
	if direction.is_zero_approx():
		direction = Vector2.RIGHT
	arm.rotation.z = direction.angle()
	# The tool pivots about the actor origin. Bridge its wrist to the animated
	# shoulder in the projected XY plane, keeping the whole arm ahead of the visor.
	var anchor := arm.transform.affine_inverse() * body.transform * shoulder_anchor
	shoulder.position = Vector3(anchor.x,anchor.y,-.097)
	var link := Vector2(.339-anchor.x,-anchor.y)
	sleeve.rotation.z = link.angle()
	sleeve.scale.x = maxf(.054,link.length())
	var pulse := .5+.5*sin(t*31.)
	tip.scale = Vector3.ONE*(.93+.036*sin(t*5.)+charge*(.17+.28*pulse))
	aurora.visible = charge > .001
	aurora.scale = Vector3.ONE*maxf(.01,charge*(.87+.28*pulse))
	aurora.rotation.z = .24*sin(t*17.)
	for i in rings.size():
		var phase := i*1.41
		rings[i].rotation = Vector3(t*1.7+phase+charge*sin(27.*t+phase),-.135,.082*sin(6.*t+phase))
		rings[i].scale = Vector3.ONE*(1.+charge*(.19+.129*sin(t*23.-phase)))

func bind_suit(shared: ShaderMaterial) -> void:
	# The visor frame and unbatched limbs have their own enamel materials.
	# Keep them local to this astronaut so Robbie retains his own colours.
	var paints := {}
	for root in [body, shoulder]:
		for piece in root.find_children("*","MeshInstance3D",true,false):
			var paint := piece.material_override as ShaderMaterial
			if not paint or paint.shader!=shared.shader:
				continue
			if not paints.has(paint):
				paints[paint] = paint.duplicate()
				_suit.append(paints[paint])
			piece.material_override = paints[paint]

func set_stain(color: Color) -> void:
	var value := Vector4(color.r,color.g,color.b,color.a)
	if _stain == value:
		return
	_stain = value
	for paint in _suit:
		paint.set_shader_parameter("stain",value)

func _flash_hit(hit: float) -> void:
	var on := hit > .43
	if on == _flashing:
		return
	_flashing = on
	if not _flash:
		_flash = StandardMaterial3D.new()
		_flash.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_flash.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_flash.albedo_color = Color(1.,.51,.39,.61)
	for part in find_children("*","MeshInstance3D",true,false):
		if part.mesh is QuadMesh:
			continue
		part.material_overlay = _flash if on else null
