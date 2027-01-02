extends Node3D

## All poses are local to the art. The game positions the actor and owns its collider.
var kind: String
var mirror: Node3D
var body: Node3D
var head: Node3D
var hand: Node3D
var free_hand: Node3D
var window_rest: Vector3
var face_window: Node3D
var torso: Node3D
var shins: Array[Node3D] = []
var gun_light := false
var _turn_time := -1.
var _turn_amount := 0.
var _hold_aim_until := -1.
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
var shoulder_guard: Node3D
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

var lens: Node3D
var art_scale := 1.0
var boot_offset: float:
	get: return _stride.boot_offset
	set(value): _stride.boot_offset = value
var _jump_start := -1.
var nape: Node3D
var visor: ShaderMaterial
enum Face { REST, AIM, SURPRISE, PAIN, JOY }
var face := Face.REST
var face_until := 0.
var face_start := 0.
var aim_until := 0.

func react(event: String, now: float) -> void:
	if not visor:
		return
	var next := Face.REST
	var duration := .55
	match event:
		"zap":
			aim_until = now+.28
			return
		"hurt":
			next = Face.PAIN
		"elio_yelp","rattle_loud","burrow_break","agave_snap","spine_burst":
			next = Face.SURPRISE
			duration = .46
		"collect","rare","friend","gadget_found","heal":
			next = Face.JOY
			duration = .75
		_:
			return
	if now<face_until and (face==next or face==Face.PAIN or (face==Face.SURPRISE and next==Face.JOY)):
		return
	face = next
	face_start = now
	face_until = now+duration

func _express(t: float,charge: float) -> void:
	if not visor:
		return
	if t>=face_until:
		face = Face.AIM if charge>.01 or t<aim_until else Face.REST
	visor.set_shader_parameter("expression",5 if face==Face.REST and fmod(t,3.8)>3.69 else face)
	var nod := sin(PI*clampf((t-face_start)/.24,0.,1.)) if face_start>0. else 0.
	nape.rotation.z = .012*sin(t*3.) + nod*(-.09 if face==Face.PAIN else .075)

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
	mirror.basis = Basis.from_scale(Vector3(side,1,1)*art_scale)
	# Scale about the soles without moving the simulation or its collision box.
	mirror.position.y = .87*(art_scale-1.)
	var speed := clampf(absf(velocity.x)*.24,0.,1.)
	var hop := sin(t*5.)
	var compression := clampf(squash,-1.,1.)*.22
	body.scale = Vector3(1.+compression*.65, 1.-compression, 1.)
	_flash_hit(hit)
	if kind == "hero":
		_express(t,charge)
		_explore(t,velocity,side,grounded,thrust,aim,clampf(charge,0.,1.),compression)
		if visor:
			# Scale the complete helmet about the neck after posing.
			var neck: Vector3 = nape.get_parent().transform * nape.position
			head.position += head.basis * neck * .1
			head.scale *= .9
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
	if visor:
		if grounded or swimming or on_ladder or thrust:
			_jump_start = -1.
		elif _jump_start < 0.:
			_jump_start = t
	var on_land := grounded and not (on_ladder or swimming or thrust)
	if not on_land:
		_stride.reset()
	var run := on_land and _stride.advance(t,position.x,side,scale.y*art_scale,velocity.x)
	if _running and not run:
		for i in 2:
			legs[i].transform = Transform3D(Basis.IDENTITY,Vector3(.173*(2*i-1),-.321,-.125*(2*i-1)))
			knees[i].transform = Transform3D(Basis.IDENTITY,Vector3(0,-.214,0))
			soles[i].transform = Transform3D(Basis.IDENTITY,Vector3(boot_offset,-.335,0))
		elbows[0].rotation.z = 0.
		arm.position.y = 0.
	_running = run
	for fin in fins:
		fin.visible = swimming
	var aiming := charge > .001 or funnel.visible or gun_light
	# Keep the muzzle responsive while the helmet catches up and settles.
	if on_ladder and face_window:
		var dt := clampf(t-_turn_time,0.,.05) if _turn_time>=0. else 0.
		_turn_time = t
		if aiming:
			_hold_aim_until = t+.18
		aiming = aiming or t<_hold_aim_until or t<aim_until
		_turn_amount = move_toward(_turn_amount,1. if aiming else 0.,dt/(.22 if aiming else .26))
	else:
		_turn_time = -1.
		_turn_amount = 0.
		_hold_aim_until = -1.
	arm.visible = not swimming and (not on_ladder or aiming)
	if face_window:
		# From the rear the weapon passes between the torso and the ladder.
		arm.rotation.y = 0.
		arm.position = Vector3(0,0,-.32 if on_ladder else 1.89)
		face_window.visible = not on_ladder
		face_window.position = window_rest
		face_window.rotation.y = -.52
		face_window.scale = Vector3.ONE
		torso.rotation.y = PI if on_ladder else 0.
		for shin in shins:
			shin.visible = on_ladder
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
		_climb(velocity.y,side,1. if aiming else 0.)
	elif run:
		_run(side,aim,charge,compression)
	else:
		_stand_or_fly(t,grounded,thrust,aim,charge,compression)
		if visor:
			_jump_pose(t,velocity.y)
	if visor:
		head.scale *= .85
		if not on_ladder:
			head.position.x -= .087
			head.position.y += .009
			# Keep the neck anchored when the helmet follows the gun.
			var local_neck: Vector3 = nape.get_parent().transform * nape.position
			var anchor := (head.scale * local_neck).rotated(Vector3.UP,head.rotation.y)
			head.position += anchor - anchor.rotated(Vector3.BACK,head.rotation.z)
			nape.rotation.z += .06*aim.y
	if arm.visible:
		_aim(t,Vector2(aim.x*side,aim.y),charge)

# Called after pose, so the usual rig restores all joints next frame.
func geode_tuck(amount: float) -> void:
	# Stow the rifle before the helmet disappears between the jaws.
	var fold := smoothstep(0.,.64,amount)
	var pivot := arm.transform*shoulder.position
	arm.rotation.z = lerpf(arm.rotation.z,-.36,fold)
	arm.rotation.y = fold*PI*.5
	arm.position = pivot-arm.basis*shoulder.position
	arm.visible = arm.visible and fold<.99
	head.rotation.z -= .26*amount
	pack.rotation.y = -1.26*amount
	pack.position.x *= cos(pack.rotation.y)
	pack.position.z += .36*sin(pack.rotation.y)
	_tuck_legs(amount)

func silk_struggle(wrap: float, age: float) -> void:
	geode_tuck(wrap)
	pack.hide()
	if wrap >= .86:
		hand.hide()
		for leg in legs:
			leg.hide()
		return
	var effort := smoothstep(0.,.047,age)*(1.-smoothstep(.48,.86,wrap))
	var kick := TAU*(5.8*age+2.6*age*age)
	head.rotation.z += effort*(.18+.16*sin(kick+.5))
	# The rifle folds away as the near glove comes up.
	free_hand.visible = wrap>.12
	free_hand.position.z = .38
	for i in 2:
		var phase := kick+PI*i
		legs[i].rotation.z += effort*(.38+.96*sin(phase))
		knees[i].rotation.z -= effort*(.49+.54*sin(phase-.85))
		var glove := hand if i==0 else free_hand
		glove.rotation.z = effort*(1.12+.92*sin(phase+.98))
		elbows[i].rotation.z = effort*(.68+.46*sin(phase+.21))

func sand_roll(progress: float, turns: int) -> void:
	var tuck := smoothstep(0.,.14,progress)*(1.-smoothstep(.76,1.,progress))
	var spin := turns*smoothstep(0.,.97,progress)
	var arc := absf(sin(PI*spin))
	rotation.z = TAU*spin-.11*sin(progress*TAU)*tuck
	position.y += (.12+.19*arc)*tuck
	head.rotation.z += .27*tuck
	arm.rotation.y = 1.36*tuck
	_tuck_legs(tuck)

func _tuck_legs(tuck: float) -> void:
	for i in 2:
		legs[i].rotation.z = lerpf(legs[i].rotation.z,1.34+.23*i,tuck)
		knees[i].rotation.z = lerpf(knees[i].rotation.z,-1.98,tuck)
		_roll_boot(i,.48*tuck)

func _jump_pose(t: float, rise: float) -> void:
	if _jump_start < 0.:
		for i in 2:
			knees[i].rotation.z = 0.
			_roll_boot(i,0.)
		return
	# Lift the front thigh on takeoff and open the knee for landing.
	var lift := smoothstep(0.,.115,t-_jump_start)
	var tuck := lift * lerpf(.36,1.,smoothstep(-9.,-.8,rise))
	legs[1].rotation.z = 1.43*tuck
	knees[1].rotation.z = -1.68*tuck
	_roll_boot(1,.38*tuck)
	legs[0].rotation.z = -.15*tuck
	knees[0].rotation.z = -.29*tuck
	_roll_boot(0,.29*tuck)

func _roll_boot(i: int, angle: float) -> void:
	# Keep the sole centre for ground contact, but rotate around the ankle.
	var rotation_basis := Basis(Vector3.BACK,angle)
	var ankle := Vector3(0,-.185,0)
	soles[i].transform = Transform3D(rotation_basis,ankle-rotation_basis*Vector3(-boot_offset,.15,0))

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
	var centre := Vector3((foot.x-position.x)*side/(scale.x*art_scale),
			-.87+foot.y/(scale.y*art_scale)+.209*absf(sin(foot.z)),depth)
	var shoe := Transform3D(Basis(Vector3.BACK,foot.z),centre)
	var ankle := shoe*Vector3(-boot_offset,.15,0.)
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
		# Point the whole boot during the kick. The blade extends from the toes.
		if visor:
			_roll_boot(i, -.78*forward + .10*sin(fin_phase-1.25))
		fins[i].rotation = Vector3(0., .12*sign_side, 1.32+.13*sin(fin_phase-1.6))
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
	var unit := scale.y*art_scale
	var lift := mirror.position.y/art_scale
	var shift := clampf((floorf(position.x)+.5-position.x)*side/unit,-.074,.074)
	var balance := sin(PI*(position.y+.09)/RUNG)
	body.scale = Vector3.ONE
	body.rotation = Vector3.ZERO
	body.position = Vector3(.034*balance+shift,.013,0.)
	head.position = Vector3(.018*balance,.433,.0)
	head.scale = Vector3.ONE*.93
	var tilt := clampf(vertical*.043,-.102,.102)
	head.rotation = Vector3(tilt,PI-.065*balance,-.037*balance)
	var turn := smoothstep(0.,1.,_turn_amount) if face_window else charge
	pack.position = Vector3(0.,-.154,.425)
	pack.rotation = Vector3(0.,PI*.5,0.)
	pack.scale = Vector3(.66,.546,.66)
	# Interpolate yaw explicitly so both directions take the same route.
	head.rotation = head.rotation.lerp(Vector3(0.,.52,.08),turn)
	if face_window:
		head.position.y -= .024*sin(PI*turn)
		_project_window(smoothstep(.20,1.,_turn_amount))
	for i in 2:
		var s := float(i*2-1)
		# Transfer opposite limbs together, two rung intervals apart.
		var grab := _contact(position.y+.234,i)
		var step := _contact(position.y+.234-2.*RUNG,1-i)
		var grip := Vector3(shift+s*(.25/unit+.019*grab.y),(.234+grab.x)/unit-lift,-.48+.16*grab.y)-body.position
		var foot := Vector3(shift+s*(.147/unit+.025*step.y),(.234-2.*RUNG+step.x)/unit-lift,-.35+.14*step.y)-body.position
		var joint := Vector3(.273*s,-.072,.005)
		var elbow := (joint+grip)*.5+Vector3(s*(.055+.033*grab.y),-.074,.058)
		climb_limbs[i].visible = not (i==1 and charge>.001)
		_link(sleeves[i],joint,elbow)
		_link(forearms[i],elbow,grip)
		gloves[i].position = grip
		gloves[i].rotation.z = .19*s*grab.y
		boots[i].position = foot
		boots[i].rotation.x = -.28*step.y
		var hip := Vector3(.158*s,-.29,0.)
		var ankle := foot+Vector3(0.,.15,.038)
		if shins.is_empty():
			_link(thighs[i],hip,ankle)
		else:
			var knee := (hip+ankle)*.5+Vector3(s*(.048+.073*step.y),.035,-.13-.09*step.y)
			_link(thighs[i],hip,knee)
			_link(shins[i],knee,ankle)

# Keep the illustrated visor facing the camera as the solid helmet turns.
func _project_window(width: float) -> void:
	face_window.visible = width>.015
	face_window.scale.x = maxf(.01,width)
	face_window.scale.y = sqrt(width*(2.-width)) if face_window.visible else 1.
	face_window.rotation.y = -head.rotation.y
	var front := window_rest.rotated(Vector3.UP,.52)
	front.x = lerpf(.435,front.x,width)
	front.z += .14*(1.-width)
	face_window.position = front.rotated(Vector3.UP,-head.rotation.y)

# Cross the sill with the tool stowed. Use the independent boots and gloves
# from the ladder rig for a rear view on the way in and a front view coming out.
func hatch_pose(t: float, side: float, entering: bool, turn: float, walk: float, squash: float) -> void:
	_stride.reset()
	# Stow the full-size tool by turning it into depth around the shoulder.
	arm.transform = Transform3D(Basis.IDENTITY,Vector3(0,0,1.89))
	pose(t,Vector2.ZERO,side,true,false,Vector2(side,0.),0.,squash,0.)
	if turn<=0.:
		return
	var fold := smoothstep(0.,.53,turn)
	var pivot := arm.transform*shoulder.position
	arm.rotation.y = fold*PI*.5
	arm.position = pivot-arm.basis*shoulder.position
	arm.visible = fold<.99
	hand.visible = false
	grips.visible = true
	var stride := sin(walk*TAU*2.)
	var bounce := .055*stride*stride
	body.position.y += bounce
	body.rotation.z = .055*stride
	head.position.x *= 1.-turn
	head.rotation = Vector3(.06*stride,lerpf(.52,PI if entering else .52,turn),-.08*stride)
	if face_window:
		_project_window(smoothstep(.20,1.,1.-turn) if entering else 1.)
		torso.rotation.y = PI if entering and turn>.5 else 0.
	var angle := turn*PI*.5*(1. if entering else -1.)
	pack.rotation.y = angle
	pack.position = Vector3(-.439*cos(angle),-.09,.30*sin(angle))
	pack.scale = Vector3.ONE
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
	if shoulder_guard:
		shoulder_guard.rotation.z = body.rotation.z - arm.rotation.z
	# The tool pivots about the actor origin. Bridge its wrist to the animated
	# shoulder in the projected XY plane, independently of the depth layer.
	var shoulder_point := Vector3(.09,-.117,0.) if visor and grips.visible else shoulder_anchor
	var anchor := arm.transform.affine_inverse() * body.transform * shoulder_point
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
	for root in [body, arm]:
		for piece in root.find_children("*","MeshInstance3D",true,false):
			var paint := piece.material_override as ShaderMaterial
			if not paint or paint.shader not in [shared.shader,preload("res://arcade/cast/helmet_frame.gdshader")]:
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
