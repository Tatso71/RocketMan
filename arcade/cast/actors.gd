extends "res://arcade/cast/sculpt.gd"

const Puppet = preload("res://arcade/cast/puppet.gd")
const GOLD = "ffb719"
const SUN = "ffdc4c"
const RUBBER = "252336"
const SLATE = "4f5263"
const IVORY = "fff4da"
const ALLOY = "cbd2e1"
const SIGNAL = "4fffff"
const BERRY = "ae56ae"
const INK = "180d28"

func make(kind: String) -> Node3D:
	var a := Puppet.new()
	a.kind = kind
	a.mirror = joint(a)
	a.body = joint(a.mirror)
	match kind:
		"hero":
			_explorer(a)
			_storm_orb(a)
		"robbie":
			_robbie(a)
		"crab", "flybot":
			_bots(a)
		"luccivola", "mossback", "echofin":
			_fauna(a)
		_:
			push_error("Missing actor model for " + kind)
	group_parts(a,kind)
	if kind == "hero":
		a.bind_suit(_finish)
	a.pose(0., Vector2.ZERO, 1., true, false, Vector2.RIGHT, 0., 0., 0.)
	return a

func _explorer(a: Puppet) -> void:
	var b := a.body
	part(b, GOLD, 0,-.18,0, .56,.58,.5, PUFF)
	part(b, RUBBER, 0,-.36,0, .58,.13,.51, BAND)
	part(b, ALLOY, .115,-.36,.25, .16,.115,.06, BLOCK)
	part(b, SLATE, 0,-.03,0, .67,.28,.59, BAND)
	part(b, IVORY, 0,.03,0, .69,.17,.62, BAND)
	a.head = joint(b,.05,.38,.07)
	var h := a.head
	h.rotation.y = .52
	part(h, GOLD, 0,0,0, 1.04,.98,1., .86)
	part(h, GOLD, 0,-.029,.272, 1.012,.735,.693, PUFF, GLASS)
	part(h, SIGNAL, -.302,.076,.598, .047,.088,.034, OVAL, LED).rotation.z = -.26
	part(h, "1f95c6", -.338,.029,.582, .021,.041,.018, OVAL, LED)
	for i in [-1,1]:
		var ear := joint(h,.51*i,-.028,.01)
		ear.rotation.z = PI*.5
		part(ear, "924728", 0,0,0, .381,.102,.38, BAND)
		part(ear, GOLD, 0,-.033*i,0, .35,.12,.35, BAND)
		part(ear, SLATE, 0,-.089*i,0, .219,.035,.219, BAND)
		part(ear, ALLOY, 0,-.1*i,0, .151,.035,.151, BAND)
		for j in 3:
			part(h, "8c440e", (.053*j+.087)*i,-.374,.447, .024,.045,.051, PUFF)
			part(h, "a04d12", .467*i,-.107+.077*j,.405, .022,.03,.021, PUFF)
	var lamp := joint(h,0,.37,.391)
	lamp.rotation.x = PI*.5
	part(lamp, "b76111", 0,0,0, .287,.23,.287, BAND)
	part(lamp, GOLD, 0,.034,0, .261,.235,.261, BAND)
	part(lamp, "fff6b8", 0,.153,0, .187,.018,.187, BAND,LED)
	part(lamp, "ffffff", 0,.16,0, .141,.025,.141, BAND,LED)
	glow(h,"ffcb53",0,.37,.617,.522,.55,.49)
	# Rear shell detail visible when the astronaut turns towards the ladder.
	part(h,"d97810",0,-.038,-.464,.66,.277,.112,PUFF)
	part(h,SLATE,0,-.038,-.503,.547,.194,.073,PUFF)
	for slot in [-1,0,1]:
		part(h,SIGNAL,.127*slot,-.038,-.547,.084,.047,.021,BLOCK,LED)
	for side in [-1,1]:
		part(h,IVORY,side*.31,.208,-.338,.093,.233,.08,PUFF).rotation.z = .27*side
	for i in [-1,1]:
		# 0.321 m to the hip, 0.496 m to the sole and half its 0.106 m thickness.
		var leg := joint(b,.173*i,-.321,-.125*i)
		a.legs.append(leg)
		part(leg, GOLD, 0,-.138,0, .252,.345,.258, PUFF)
		part(leg, "ce6916", 0,-.214,0, .262,.061,.274, BAND)
		var knee := joint(leg,0,-.214,0)
		a.knees.append(knee)
		part(knee, RUBBER, 0,-.102,0, .269,.18,.27, PUFF)
		# Pivot at the centre of the sole, so only a raised boot can roll.
		var sole := joint(knee,.042,-.335,0)
		a.soles.append(sole)
		part(sole, SLATE, 0,.133,0, .4,.213,.314, PUFF)
		part(sole, RUBBER, 0,.053,0, .418,.106,.337, BLOCK)
		part(sole, "a58e78", 0,.088,.01, .41,.034,.336, BLOCK)
		var fin := joint(sole,-.019,.044,.0)
		a.fins.append(fin)
		part(fin, GOLD, .018,-.015,0, .318,.102,.323, PUFF)
		part(fin, "ff7510", 0,-.172,0, .144,.411,.36, PUFF)
		for side in [-1,1]:
			part(fin, SUN, 0,-.178,side*.164, .084,.43,.075, PUFF).rotation.x = -.25*side
		part(fin, IVORY, 0,-.268,.012, .151,.058,.399, PUFF)
	a.hand = joint(b)
	a.free_hand = joint(b,.211,-.116,-.128)
	for hand in [a.hand,a.free_hand]:
		part(hand, IVORY, 0,0,0, .309,.341,.31, PUFF)
		part(hand, GOLD, .015,-.151,.062, .27,.33,.31, PUFF)
		var elbow := joint(hand,.017,-.209,.087)
		a.elbows.append(elbow)
		part(elbow, SUN, 0,-.035,0, .309,.108,.323, BAND)
		part(elbow, SLATE, 0,-.061,0, .31,.04,.325, BAND)
		part(elbow, RUBBER, .002,-.144,.03, .299,.272,.299, PUFF)
		part(elbow, SLATE, .126,-.095,.132, .141,.163,.116)
		for finger in 3:
			part(elbow, "454054", -.083+.068*finger,-.196,.133,.076,.128,.077,PUFF)
	for i in 4:
		var bubble := joint(a.mirror)
		part(bubble,"88f5fa",0,0,0,.39,1.,1.,RING,LED).rotation.y = PI*.5
		part(bubble,"f6ffff",-.228,.288,.087,.267,.147,.179,OVAL,LED).rotation.z = .54
		a.bubbles.append(bubble)
	var pack := joint(b,-.439,-.055,-.126)
	a.pack = pack
	part(pack, SLATE, 0,0,0, .434,.73,.573, BLOCK)
	part(pack, IVORY, -.025,.215,0, .479,.343,.605, PUFF)
	for i in [-1,1]:
		var tank := joint(pack,-.139+.132*i,0,.244*i)
		part(tank, RUBBER, 0,0,0, .322,.728,.321, PUFF)
		part(tank, IVORY, 0,.072,0, .336,.628,.341, PUFF)
		part(tank, GOLD, 0,.262,0, .329,.076,.341, BAND)
		part(tank, SLATE, 0,.049,0, .354,.136,.359, BAND)
		for i_light in [-1,0,1]:
			part(tank, SIGNAL, i_light*.057,.049,.177, .033,.067,.028, BLOCK,LED)
		part(tank, ALLOY, 0,-.209,0, .344,.052,.349, BAND)
		part(tank, SLATE, 0,-.298,0, .332,.156,.329, BAND)
		part(tank, SIGNAL, 0,-.377,0, .267,.067,.254, BAND,LED)
		glow(tank,"07edff",0,-.401,.136,.405,.274,.51)
		var jet := joint(tank,0,-.388,0)
		a.jets.append(jet)
		glow(jet,"00bfff",0,-.604,.156,.856,2.127,.84)
		glow(jet,"08eeff",0,-.174,.196,.575,.986,.94)
		part(jet, "058bf8", 0,-.582,0, .306,1.234,.23, FLAME, LED)
		part(jet, "04efff", 0,-.45,.078, .245,.992,.197, FLAME, LED)
		part(jet, "ceffff", 0,-.28,.154, .178,.621,.164, FLAME, LED)
		part(jet, "ffffff", 0,-.133,.182, .141,.342,.143, OVAL, LED)
		part(jet, "9dffff", .08*i,-1.147,.052, .042,.204,.044, CUT, LED)
	_climbing_gear(a)

func _climbing_gear(a: Puppet) -> void:
	# Rear view, with independent hands and soles so contact points can
	# remain stationary while the hips and shoulders move between rungs.
	a.grips = joint(a.body)
	for side in [-1,1]:
		var limb := joint(a.grips)
		a.climb_limbs.append(limb)
		var upper := joint(limb)
		var lower := joint(limb)
		a.sleeves.append(upper)
		a.forearms.append(lower)
		part(upper,IVORY,0,0,0,.273,1.27,.263,PUFF)
		part(lower,GOLD,0,0,0,.231,1.28,.222,PUFF)
		part(lower,SUN,0,.25,0,.249,.28,.244,BAND)
		var grip := joint(limb)
		a.gloves.append(grip)
		part(grip,RUBBER,0,0,0,.249,.262,.275,PUFF)
		part(grip,SLATE,-.068*side,.02,.094,.119,.162,.126,PUFF)
		for i in 3:
			part(grip,SLATE,.071*side,.082-.078*i,.083,.086,.061,.092,PUFF)
		var thigh := joint(a.grips)
		a.thighs.append(thigh)
		part(thigh,GOLD,0,0,0,.252,1.30,.245,PUFF)
		part(thigh,"eb7713",0,-.13,0,.255,.16,.251,BAND)
		var boot := joint(a.grips)
		a.boots.append(boot)
		part(boot,RUBBER,0,.127,0,.294,.254,.393,PUFF)
		part(boot,SLATE,0,.147,.083,.311,.183,.263,PUFF)
		part(boot,INK,0,.052,0,.323,.106,.445,BLOCK)
		part(boot,IVORY,0,.116,.218,.268,.044,.023,BLOCK)
		for x in [-.081,0.,.081]:
			part(boot,"55465a",x,.049,.223,.043,.058,.024,BLOCK)

func _storm_orb(a: Puppet) -> void:
	# Front depth plane, including clearance for the widest tilted ring.
	a.arm = joint(a.mirror,0,0,1.89)
	var arm := a.arm
	a.shoulder = joint(arm)
	part(a.shoulder, SLATE, 0,0,0,.31,.316,.293, PUFF)
	part(a.shoulder, IVORY, 0,0,.034,.288,.287,.29, PUFF)
	a.sleeve = joint(a.shoulder)
	part(a.sleeve, GOLD, .504,0,.031, 1.18,.246,.235, PUFF)
	part(a.sleeve, SUN, .758,0,.047,.287,.224,.269,BAND).rotation.z = PI*.5
	part(arm, RUBBER, .343,0,0, .273,.334,.325, PUFF)
	part(arm, IVORY, .514,0,0,.368,.447,.441, PUFF)
	part(arm, "174463", .588,0,0, .474,.15,.474,BAND).rotation.z = PI*.5
	part(arm, GOLD, .474,0,.201, .183,.183,.081)
	part(arm, "093455", .474,0,.242, .132,.132,.026)
	part(arm, SIGNAL, .474,0,.256, .081,.081,.017,OVAL,LED)
	part(arm, "036a90", .824,0,0, .53,.276,.276,PUFF)
	part(arm, SIGNAL, .872,0,.094, .535,.148,.166,PUFF,LED)
	# Three floating gyroscopes around a luminous spindle.
	for i in 3:
		var ring := joint(arm,.675+i*.157)
		a.rings.append(ring)
		var size := .59-i*.066
		part(ring,GOLD,0,0,0,.577,size,size,RING,1.16)
		part(ring,SIGNAL,0,0,0,.173,size+.013,size+.013,RING,LED)
		for side in [-1,1]:
			part(ring,"c7741e",0,size*.43*side,0,.113,.132,.152, PUFF)
			part(ring,"dfffff",0,size*.464*side,.034,.084,.093,.094,CUT,LED)
	a.tip = joint(arm,1.15)
	part(a.tip,"05bdfc",0,0,0,.301,.316,.311,OVAL,1.14)
	part(a.tip,"04ffed",0,0,.081,.224,.239,.226,OVAL,.88)
	part(a.tip,"ffffff",0,0,.201,.137,.251,.118,CUT,LED)
	part(a.tip,"ffffff",0,0,.203,.232,.097,.112,CUT,LED)
	glow(a.tip,"01eefa",0,0,.278,.895,.894,.58)
	a.aurora = joint(arm,1.15,0,.279)
	glow(a.aurora,"00f9ec",0,0,0,1.684,1.63,.73)
	glow(a.aurora,"72ffff",-.123,0,0,1.26,.823,.37)
	for i in 4:
		var spark := joint(a.aurora)
		spark.rotation.z = PI*.5*i+.51
		part(spark,"ffffd4",0,.243,0,.045,.201,.039,CUT,LED)

func _robbie(a: Puppet) -> void:
	var b := a.body
	b.rotation.y = .37
	part(b, IVORY, 0,0,0, .644,.506,.546, BLOCK)
	part(b, "bdab8f", 0,0,.245, .47,.402,.132, BLOCK)
	part(b, RUBBER, 0,0,.263, .426,.366,.139, BLOCK)
	part(b, "073339", 0,0,.278, .391,.343,.121, BLOCK)
	a.head = joint(b,0,0,.343)
	part(a.head,SIGNAL,0,0,0,.187,.191,.027,OVAL,LED)
	part(a.head,"02333f",0,0,.016,.082,.084,.012)
	glow(a.head,"00ffff",0,0,.043,.522,.522,.471)
	for i in [-1,1]:
		var wing := joint(b,.317*i,0,0)
		a.wings.append(wing)
		part(wing,SLATE,0,0,0,.18,.18,.173,PUFF)
		part(wing,GOLD,.146*i,0,0,.345,.137,.289,PUFF)
		part(b,SLATE,.142*i,-.248,0,.141,.096,.159,BAND)
		part(b,SIGNAL,.142*i,-.292,0,.099,.042,.118,BAND,LED)
	part(b,SLATE,-.082,.302,0,.023,.174,.025)
	part(b,SUN,-.082,.389,0,.085,.085,.085)

func _bots(a: Puppet) -> void:
	var b := a.body
	var case := joint(b,0,.055,0)
	case.rotation.y = .36
	case.rotation.x = .19
	part(case, RUBBER,0,-.146,0,.68,.283,.583,BLOCK)
	part(case, BERRY,0,.012,0,.783,.498,.634,BLOCK)
	part(case, "e296d7",0,.02,.297,.698,.405,.11,BLOCK)
	part(case, "561331",0,.02,.318,.597,.312,.095,BLOCK)
	part(case, INK,0,.022,.337,.564,.258,.064,BLOCK)
	part(case, SLATE,-.152,.304,0,.12,.144,.131,BAND)
	part(case, ALLOY,-.152,.377,0,.172,.074,.172,BAND)
	part(case, "ff4d32",.132,.272,.039,.127,.097,.124,BAND,LED)
	for i in [-1,1]:
		for j in [-1,1]:
			part(case, SLATE,.302*i,.02+.12*j,.354,.032,.032,.032)
			part(case, SLATE,.39*i,0,.145*j,.129,.124,.118)
			part(case, ALLOY,.42*i,0,.145*j,.092,.093,.092)
		glow(case,"ff0824",.144*i,.012,.411,.536,.493,.619)
		for j in 5:
			part(case,"ff4e25",(.092+.039*absf(j-2))*i,.088-j*.037,.381,.047,.039,.023,BLOCK,LED)
		if a.kind == "crab":
			for j in [-1,1]:
				var leg := joint(b,.235*i,-.113,.194*j)
				a.legs.append(leg)
				var mount := joint(leg)
				mount.rotation.y = PI if i < 0 else 0.
				var offset: float = .249+.088*i*j
				part(mount,SLATE,.134,-.034,0,.384,.117,.127,PUFF)
				part(mount,ALLOY,offset-.058,-.035,0,.154,.144,.153)
				var blade := joint(mount,offset+.048,-.199,0)
				blade.rotation.z = .518
				part(blade,"d669d2",0,0,0,.209,.442,.165,PINCER)
				part(blade,SLATE,-.011,.125,.061*i,.071,.069,.061,BAND).rotation.x = PI*.5
		else:
			var claw := joint(b,.337*i,0,0)
			a.wings.append(claw)
			part(claw,SLATE,.096*i,0,0,.315,.11,.112,PUFF)
			part(claw,ALLOY,.22*i,0,0,.156,.162,.151)
			for j in [-1,1]:
				part(claw,ALLOY,.29*i,.07*j,0,.159,.119,.133,BLOCK).rotation.z = -.57*i*j
			part(b,GOLD,.175*i,-.275,0,.157,.125,.179,PUFF)
			part(b,"ff6a30",.175*i,-.344,0,.11,.144,.125,CUT,LED)
			glow(b,"ff7416",.175*i,-.39,.093,.37,.473,.721)

func _fauna(a: Puppet) -> void:
	var b := a.body
	if a.kind == "mossback":
		_mossback(a)
		return
	var moth := a.kind == "luccivola"
	var skin := "a2f555" if moth else "7fcaff"
	a.head = joint(b,.184,.004 if moth else -.045,.026)
	var h := a.head
	if moth:
		part(h,skin,0,0,0,.573,.539,.556)
		part(b,"51d592",-.071,-.078,-.083,.473,.315,.342)
		glow(h,"96ff00",-.046,0,.007,1.48,1.46,.69)
		for i in [-1,1]:
			var stem := joint(h,.105*i,.19,0)
			stem.rotation.z = -.37*i
			part(stem,"bbf85a",0,.125,0,.029,.317,.033,PUFF)
			part(stem,"ffed36",0,.276,0,.153,.153,.153)
			part(stem,"ffffb5",0,.28,.036,.127,.127,.121,OVAL,LED)
			glow(stem,"eaff16",0,.28,.037,.473,.494,.89)
			part(b,"53d096",-.101*i,-.259,0,.103,.25,.108,CUT).rotation.z = -.4*i
			var wing := joint(b,-.041,-.021,-.078*i)
			a.wings.append(wing)
			part(wing,"a8ffcb",-.238,.029,0,.618,.248,.057,CUT)
			part(wing,"38dbdc",-.246,.035,.021,.575,.199,.043,CUT)
			part(wing,"dbffcf",-.245,.011,.04,.502,.022,.021,PUFF)
			for j in 3:
				part(wing,"feffc5",-.204-.091*j,.065,.044,.031,.03,.021,OVAL,LED)
	else:
		part(h,skin,0,0,0,.679,.645,.647,PUFF)
		part(h,"d4f9fa",.043,-.102,.074,.615,.477,.596)
		part(b,"569be8",-.137,-.147,0,.628,.479,.525)
		part(b,"63b9ed",-.382,-.26,0,.418,.173,.214,PUFF)
		part(b,"8ce9fb",-.551,-.185,0,.115,.252,.148,PUFF).rotation.z = .39
		for i in [-1,1]:
			var fin := joint(h,.207*i,.008,-.204*i)
			a.wings.append(fin)
			for j in 4:
				var plume := joint(fin)
				plume.rotation.z = -(.26+j*.53)*i
				part(plume,"fa5373",0,.169,0,.146,.414,.114,CUT)
				part(plume,"ffc493",0,.289,.01,.079,.157,.085,CUT)
			for j in [-1,1]:
				var leg := joint(b,.197*i-.072,-.253,j*.162)
				a.legs.append(leg)
				part(leg,skin,0,-.116,0,.18,.263,.166,PUFF)
				part(leg,"5294dd",.027,-.204,0,.216,.122,.177,PUFF)
		for i in 4:
			part(h,"4387dd",-.202+.077*i,.172+sin(i)*.047,.212,.064,.048,.048)
	var face := joint(h,.073,0,.252 if moth else .317)
	face.rotation.y = .3
	for i in [-1,1]:
		_eye(face,.117*i,.05,0,.082 if moth else .106)
		part(face,"ffa879",.174*i,-.03,-.011,.052,.025,.018,OVAL,LED)
	part(face,"271327",0,-.041,.037,.147,.117,.057,SMILE)
	part(face,"f44960",0,-.079,.057,.091,.054,.03,OVAL,LED)

func _eye(parent: Node3D, x: float,y: float,z: float, size: float) -> void:
	var p := joint(parent,x,y,z)
	p.scale = Vector3.ONE*size
	part(p,INK,0,0,0,1.,1.24,.75,OVAL,.35)
	part(p,"ffffff",-.15,.23,.326,.298,.324,.16,OVAL,LED)
	part(p,"4888dc",.187,-.211,.299,.165,.161,.102,OVAL,LED)

func _mossback(a: Puppet) -> void:
	var b := a.body
	part(b,"72644d",-.099,-.078,0,1.119,.84,.859,PUFF)
	for i in [-1,1]:
		for j in [-1,1]:
			var leg := joint(b,.373*i-.098+.102*j,-.191,.242*j)
			a.legs.append(leg)
			part(leg,"65544a",.067*i,-.182,0,.306,.408,.295,PUFF).rotation.z = .247*i
			part(leg,"998d7c",.041*i,-.088,0,.312,.309,.31,PUFF)
			for toe in 3:
				part(leg,"a9977d",i*.078+(toe-1)*.067,-.332,.115,.067,.088,.091,PUFF)
	for i in 6:
		var arch := joint(b,-.074,-.13,0)
		arch.rotation.z = -.94+i*.526
		part(arch,"659632",0,.464,.036,.504,.318,.681,PUFF)
		part(arch,["726556","87776b","a59781"][i%3],0,.361,.342,.417,.381,.349,STONE).rotation.z = i*1.52
		for j in 5:
			part(arch,["72b011","8aca21","c4dd21"][j%3],.087*j-.157,.472+sin(i+j)*.052,.427,.17,.184,.185,STONE)
		part(arch,"85ab11",.113,.307,.477,.168,.178,.139,STONE)
	for i in 2:
		var shroom := joint(b,-.326+i*.311,.375+.048*i,.053)
		shroom.rotation.z = .302-.584*i
		part(shroom,IVORY,0,.082,0,.045,.201,.067,BAND)
		part(shroom,SUN,0,.171,0,.175,.131,.178,STONE)
	a.head = joint(b,.426,-.095,.252)
	part(a.head,"534132",0,0,0,.567,.561,.511)
	part(a.head,"fcdb90",.039,0,.044,.535,.509,.532)
	_eye(a.head,.137,.018,.273,.232)
