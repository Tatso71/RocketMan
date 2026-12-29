extends "res://arcade/cast/sculpt.gd"

const Puppet = preload("res://arcade/cast/puppet.gd")
const SUIT_WHITE = "f1f6fc"
const MISSION_ORANGE = "ff621d"
const MISSION_BLUE = "163760"
const GOLD = "ffb719"
const SUN = "ffdc4c"
const RUBBER = "252336"
const SLATE = "4f5263"
const IVORY = "fff4da"
const ALLOY = "cbd2e1"
const SIGNAL = "4fffff"
const INK = "180d28"

const Wardrobe = preload("res://arcade/cast/wardrobe.gd")
const Designs = preload("res://arcade/cast/designs.gd")
var designs := Designs.new()
var enamel := GOLD
var trim := IVORY
var accent := SUN

func make(kind: String, look := -1) -> Node3D:
	if look == -1:
		look = Wardrobe.chosen(kind)
	var palette: Array = Wardrobe.SETS[look]
	enamel = palette[2]
	trim = palette[3]
	accent = trim if look else SUN
	var a := Puppet.new()
	a.kind = kind
	a.mirror = joint(a)
	a.body = joint(a.mirror)
	match kind:
		"hero":
			if not look:
				_explorer(a)
			_storm_orb(a,look)
		"robbie":
			if not look:
				_robbie(a)
		"sporello":
			_sporello(a)
		"luccivola", "mossback", "echofin":
			_fauna(a)
		_:
			push_error("Missing actor model for " + kind)
	if look:
		designs.build(a,look)
	else:
		group_parts(a,kind)
	if kind=="robbie":
		a.mouth = joint(a.body,0.,-.092,a.head.position.z+.032)
		part(a.mouth,SIGNAL,0,0,0,.170,.084,.018,OVAL,LED)
		part(a.mouth,"02333f",0,0,.011,.123,.048,.009,OVAL,LED)
		a.mouth.hide()
	if kind == "hero":
		a.bind_suit(_finish)
		# Movable inserts stay independent of the baked belt band.
		for i in 3:
			var insert := part(a.torso if a.torso else a.body,SIGNAL,.155*(i-1),-.36,.28,.113,.105,.055,BLOCK,LED)
			insert.hide()
			a.belt_lights.append(insert)
	a.pose(0., Vector2.ZERO, 1., true, false, Vector2.RIGHT, 0., 0., 0.)
	return a

func sync_belt(a: Puppet, slots: Array[String], cloaked: bool) -> void:
	const COLORS := {"cloak":"66ffbd","recall":"b497ff","heal":"ff5070","magnet":"51e4ff","sonar":"7aff77","lamp":"ffcf51","builder":"339aff","jetpack":"ff9842"}
	for i in a.belt_lights.size():
		var insert := a.belt_lights[i]
		insert.visible = not slots[i].is_empty()
		if insert.visible and not cloaked:
			var paint := _paint(COLORS[slots[i]],LED)
			if insert.material_override!=paint:
				insert.material_override = paint

func _mission_patch(parent: Node3D, size: float) -> void:
	var badge := joint(parent)
	badge.scale = Vector3.ONE*size
	part(badge,MISSION_BLUE,0,0,0,1.,1.,.092,OVAL)
	part(badge,MISSION_ORANGE,0,0,.055,.51,.51,.06,OVAL,LED)
	part(badge,SUIT_WHITE,0,0,.092,.92,.09,.04,PUFF,LED).rotation.z = .4
	part(badge,SUIT_WHITE,-.22,.25,.06,.105,.105,.04,OVAL,LED)

# The open C-shaped shell follows the middle design on the 2172 x 724 sheet.
# Keep the aperture empty so the portrait can rotate behind its inner lip.
func _helmet_frame(frame: Node3D) -> void:
	var key := "elio_cowl"
	if not _solids.has(key):
		var outline := PackedVector2Array([
			Vector2(1370,185), Vector2(1363,158), Vector2(1347,136), Vector2(1321,108),
			Vector2(1270,79), Vector2(1214,51), Vector2(1152,31), Vector2(1096,23),
			Vector2(1027,23), Vector2(977,35), Vector2(932,55), Vector2(884,86),
			Vector2(839,133), Vector2(808,187), Vector2(789,254), Vector2(781,297),
			Vector2(781,350), Vector2(793,396), Vector2(826,454), Vector2(880,507),
			Vector2(941,542), Vector2(1002,562), Vector2(1056,572), Vector2(1124,591),
			Vector2(1184,596), Vector2(1241,588), Vector2(1299,567), Vector2(1325,541),
			Vector2(1335,515), Vector2(1338,495), Vector2(1325,504), Vector2(1300,473),
			Vector2(1276,469), Vector2(1208,472), Vector2(1180,477), Vector2(1140,510),
			Vector2(1088,501), Vector2(1062,490), Vector2(1039,430), Vector2(1019,410),
			Vector2(954,375), Vector2(947,305), Vector2(937,267), Vector2(982,226),
			Vector2(1021,199), Vector2(1064,178), Vector2(1119,163), Vector2(1176,161),
			Vector2(1268,173), Vector2(1323,182), Vector2(1358,202)])
		var vertices := PackedVector3Array()
		var uvs := PackedVector2Array()
		var sheet := preload("res://arcade/cast/elio_helmets.png")
		for pixel in outline:
			var p := (pixel-Vector2(1085,309))*.00172
			vertices.append(Vector3(p.x,-p.y,.22-.32*p.x*p.x))
			uvs.append(pixel/sheet.get_size())
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_INDEX] = Geometry2D.triangulate_polygon(outline)
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var coating := ShaderMaterial.new()
		coating.shader = preload("res://arcade/cast/helmet_frame.gdshader")
		coating.set_shader_parameter("shell",sheet)
		mesh.surface_set_material(0,coating)
		_solids[key] = mesh
	var shell := MeshInstance3D.new()
	shell.mesh = _solids[key]
	shell.material_override = shell.mesh.surface_get_material(0)
	frame.add_child(shell)

# Convex armour profiles in the camera plane, with a bevel facing the player.
# Cache the indexed mesh for the same rigid batching as the suit primitives.
func _plate(parent: Node3D, key: String, color: String, at: Vector3,
		xy: PackedVector2Array, depth: float, bevel := .18) -> MeshInstance3D:
	if not _solids.has(key):
		var points := PackedVector3Array()
		var normals := PackedVector3Array()
		var indices := PackedInt32Array()
		var count := xy.size()
		# Separate normals at each bevel edge preserve crisp, individually lit facets.
		for i in count:
			points.append(Vector3(xy[i].x,xy[i].y,0.))
			normals.append(Vector3.FORWARD)
		for i in count:
			var p := xy[i]*(1.-bevel)
			points.append(Vector3(p.x,p.y,depth))
			normals.append(Vector3.BACK)
		for i in range(1,count-1):
			indices.append_array(PackedInt32Array([0,i+1,i,count,count+i,count+i+1]))
		var lip := minf(depth*.55,.034)
		for i in count:
			var j := (i+1)%count
			var edge := xy[j]-xy[i]
			var outward := Vector3(-edge.y,edge.x,0.).normalized()
			var high := Vector3.BACK*(depth-lip)
			for side in 2:
				var first := points.size()
				var slope := (outward*.82+Vector3.BACK*.72).normalized()
				for k in [i,j]:
					points.append(points[k] if side==0 else points[k]+high)
					points.append(points[k]+high if side==0 else points[count+k])
					normals.append(outward if side==0 else slope)
					normals.append(outward if side==0 else slope)
				for offset in [0,1,2,2,1,3]:
					indices.append(first+offset)
		_solids[key] = _build(points,normals,indices)
		_arrays[_solids[key]] = _solids[key].surface_get_arrays(0)
	var plate := MeshInstance3D.new()
	plate.mesh = _solids[key]
	plate.material_override = _paint(color,.38)
	plate.position = at
	parent.add_child(plate)
	return plate

func _suit(a: Puppet, empty := false) -> void:
	a.art_scale = 1.14
	a.boot_offset = .085
	var b := a.body
	a.torso = joint(b)
	part(a.torso, RUBBER, 0,-.204,0,.535,.55,.49,PUFF)
	part(a.torso, SLATE, 0,.015,0,.61,.177,.54,BAND)
	_plate(a.torso,"chest",SUIT_WHITE,Vector3(.013,-.118,-.18),[
		Vector2(-.33,.092),Vector2(-.188,.173),Vector2(.192,.155),Vector2(.342,.082),
		Vector2(.29,-.092),Vector2(.192,-.168),Vector2(-.195,-.168),Vector2(-.3,-.08)],.436)
	_plate(a.torso,"breastplate","e6e2eb",Vector3(.048,-.109,.25),[
		Vector2(-.268,.065),Vector2(-.185,.121),Vector2(.179,.116),Vector2(.268,.024),
		Vector2(.19,-.09),Vector2(-.15,-.09)],.042,.21)
	part(a.torso,RUBBER,0,-.353,0,.624,.153,.51,BAND)
	part(a.torso,SLATE,0,-.346,0,.635,.109,.53,BAND)
	for slot in [-1,1]:
		part(a.torso, RUBBER, .167*slot,-.36,.222,.1,.105,.054,BLOCK)
	part(a.torso,RUBBER,0,-.36,.25,.185,.166,.04,BLOCK)
	part(a.torso,MISSION_ORANGE,0,-.36,.266,.157,.147,.049,BLOCK)
	# Recessed back plate beneath the removable tank.
	part(a.torso,SUIT_WHITE,0,-.155,-.257,.397,.227,.072,PUFF)
	part(a.torso,SLATE,0,-.155,-.296,.256,.139,.023,BLOCK)
	for y in [-.182,-.13]:
		part(a.torso,RUBBER,0,y,-.31,.177,.024,.016,BLOCK)
	a.head = joint(b,.05,.38,.07)
	a.head.rotation.y = .52
	var h := joint(a.head)
	h.scale = Vector3.ONE*.86
	part(h, SUIT_WHITE, 0,0,0, 1.04,.98,1., OVAL)
	# The stripes wrap over the crown and down the back of the helmet.
	for side in [-1,1]:
		part(h,MISSION_ORANGE,.252*side,0,0,.936,.112,.946,BAND).rotation.z = PI*.5
		part(h,MISSION_BLUE,.34*side,0,0,.842,.039,.85,BAND).rotation.z = PI*.5
	# A recessed portrait card and a separate convex window share the helmet frame.
	var window := joint(a.head,-.188,.005,.451)
	a.face_window = window
	a.window_rest = window.position
	window.rotation.y = -.52
	part(window,"021525" if empty else "083241",.084,-.014,0,.886,.817,.12,OVAL)
	if not empty:
		part(window,"ad6745",-.125,-.286,.065,.185,.20,.02,OVAL)
		a.nape = joint(window,-.126,-.251,.08)
		var portrait := MeshInstance3D.new()
		var card := QuadMesh.new()
		card.size = Vector2(.7942,.7942)*1.08
		portrait.mesh = card
		a.nape.add_child(portrait)
		portrait.position = Vector3(.0898,.252,0.)
		a.visor = ShaderMaterial.new()
		a.visor.shader = preload("res://arcade/cast/elio_face.gdshader")
		a.visor.set_shader_parameter("expressions",preload("res://arcade/cast/elio_faces.png"))
		portrait.material_override = a.visor
	var glass := part(window,SUIT_WHITE,.084,-.014,.06,.895,.83,.225,OVAL,GLASS)
	var pane := ShaderMaterial.new()
	pane.shader = preload("res://arcade/cast/elio_visor.gdshader")
	glass.material_override = pane
	_helmet_frame(window)
	for i in [-1,1]:
		var ear := joint(h,.51*i,-.028,.155)
		ear.rotation.z = PI*.5
		part(ear, MISSION_BLUE, 0,0,0, .381,.102,.38, BAND)
		part(ear, SUIT_WHITE, 0,-.033*i,0, .35,.12,.35, BAND)
		part(ear, MISSION_ORANGE, 0,-.089*i,0, .285,.035,.285, BAND)
		var patch := joint(h,.623*i,-.028,.155)
		patch.rotation.y = PI*.5*i
		_mission_patch(patch,.238)
	# Rear shell detail visible when the astronaut turns towards the ladder.
	part(h,MISSION_ORANGE,0,-.038,-.464,.66,.277,.112,PUFF)
	part(h,SLATE,0,-.038,-.503,.547,.194,.073,PUFF)
	for slot in [-1,0,1]:
		part(h,SIGNAL,.127*slot,-.038,-.547,.084,.047,.021,BLOCK,LED)
	for side in [-1,1]:
		part(h,SUIT_WHITE,side*.31,.208,-.338,.093,.233,.08,PUFF).rotation.z = .27*side
	for i in [-1,1]:
		# Keep the boot pivot at the original ground contact.
		var leg := joint(b,.173*i,-.321,-.125*i)
		a.legs.append(leg)
		part(leg, SUIT_WHITE, 0,-.127,0,.271,.245,.26,.49)
		var knee := joint(leg,0,-.214,0)
		a.knees.append(knee)
		part(knee, RUBBER, 0,-.096,0,.219,.268,.24,PUFF)
		_plate(knee,"greave",SUIT_WHITE,Vector3(.013,-.103,-.113),[
			Vector2(-.145,-.079),Vector2(-.13,.027),Vector2(-.061,.125),
			Vector2(.084,.125),Vector2(.144,.034),Vector2(.139,-.079)],.265)
		var sole := joint(knee,a.boot_offset,-.335,0)
		a.soles.append(sole)
		part(sole,RUBBER,-.085,.153,0,.218,.193,.277,PUFF)
		part(sole,SLATE,.04,.131,0,.324,.127,.31,.52)
		part(sole,"69758c",.133,.128,.004,.151,.117,.319,.53)
		part(sole,RUBBER,-.085,.15,.166,.177,.177,.051,OVAL)
		part(sole,MISSION_ORANGE,-.085,.15,.193,.143,.143,.056,OVAL)
		part(sole, RUBBER,0,.057,0,.397,.101,.331,BLOCK)
		part(sole,"667187",.003,.1,.036,.392,.023,.278,BLOCK)
		for lug in 4:
			part(sole,"535468",-.144+.096*lug,.05,.024,.075,.1,.348,BLOCK)
		var fin := joint(sole,.155,.018,.0)
		a.fins.append(fin)
		part(fin, SUIT_WHITE, .018,-.015,0, .318,.102,.323, PUFF)
		part(fin, "ff7510", 0,-.172,0, .144,.411,.36, PUFF)
		for side in [-1,1]:
			part(fin, MISSION_ORANGE, 0,-.178,side*.164, .084,.43,.075, PUFF).rotation.x = -.25*side
		part(fin, SUIT_WHITE, 0,-.268,.012, .151,.058,.399, PUFF)
	a.hand = joint(b)
	a.free_hand = joint(b,.211,-.116,-.128)
	for hand in [a.hand,a.free_hand]:
		part(hand, SUIT_WHITE, 0,0,0, .309,.341,.31, PUFF)
		part(hand, SUIT_WHITE, .015,-.151,.062, .27,.33,.31, PUFF)
		var elbow := joint(hand,.017,-.209,.087)
		a.elbows.append(elbow)
		part(elbow, MISSION_ORANGE, 0,-.035,0, .309,.108,.323, BAND)
		part(elbow, SLATE, 0,-.061,0, .31,.04,.325, BAND)
		part(elbow, RUBBER, .002,-.144,.03, .299,.272,.299, PUFF)
		part(elbow, SLATE, .126,-.095,.132, .141,.163,.116)
		for finger in 3:
			part(elbow, "454054", -.083+.068*finger,-.196,.133,.076,.128,.077,PUFF)

func _explorer(a: Puppet) -> void:
	_suit(a)
	for i in 4:
		var bubble := joint(a.mirror)
		part(bubble,"88f5fa",0,0,0,.39,1.,1.,RING,LED).rotation.y = PI*.5
		part(bubble,"f6ffff",-.228,.288,.087,.267,.147,.179,OVAL,LED).rotation.z = .54
		a.bubbles.append(bubble)
	a.pack = jetpack(a.body,a)
	a.pack.position = Vector3(-.439,-.055,-.126)
	_climbing_gear(a)

func jetpack(parent: Node3D, wearer: Puppet = null) -> Node3D:
	var pack := joint(parent)
	part(pack,MISSION_BLUE,.115,.025,0,.24,.49,.32,BLOCK)
	for y in [-.14,.20]:
		part(pack,ALLOY,.066,y,0,.36,.061,.34,BLOCK)
	var tank := joint(pack,-.168,0,0)
	part(tank,SLATE,0,.343,0,.143,.105,.143,BAND)
	part(tank,ALLOY,0,.397,0,.178,.044,.178,BAND)
	part(tank,SUIT_WHITE,0,.069,0,.399,.624,.399,PUFF)
	part(tank,MISSION_BLUE,0,.247,0,.402,.031,.402,BAND)
	part(tank,MISSION_ORANGE,0,.199,0,.413,.073,.413,BAND)
	part(tank,MISSION_BLUE,0,-.153,0,.407,.066,.407,BAND)
	part(tank,ALLOY,0,-.195,0,.36,.027,.36,BAND)
	# Keep the gauge and the flag on the camera-facing side of the cylinder.
	part(tank,MISSION_BLUE,-.112,.022,.172,.078,.223,.037,PUFF)
	for k in 3:
		part(tank,SIGNAL,-.112,-.039+.061*k,.194,.039,.042,.012,BLOCK,LED)
	part(tank,MISSION_BLUE,.046,.069,.198,.186,.111,.018,BLOCK)
	for k in 3:
		part(tank,["07966f","ffffff","ed3538"][k],.046+.052*(k-1),.069,.21,.052,.075,.009,BLOCK,LED)
		part(tank,SLATE,.046,-.024-.032*k,.198,.119,.015,.013,BLOCK)
	part(tank,RUBBER,0,-.24,0,.216,.12,.216,BAND)
	part(tank,MISSION_ORANGE,0,-.247,0,.234,.032,.234,BAND)
	part(tank,SLATE,0,-.305,0,.291,.089,.291,BAND)
	part(tank,MISSION_BLUE,0,-.356,0,.342,.067,.342,BAND)
	part(tank,ALLOY,0,-.387,0,.358,.026,.358,BAND)
	part(tank,SIGNAL,0,-.404,0,.303,.034,.303,BAND,LED)
	glow(tank,"07edff",0,-.42,.156,.444,.19,.38)
	if not wearer:
		return pack
	var jet := joint(tank,0,-.414,0)
	wearer.jets.append(jet)
	glow(jet,"00bfff",0,-.604,.156,1.04,2.127,.84)
	glow(jet,"08eeff",0,-.174,.196,.72,.986,.94)
	part(jet,"058bf8",0,-.582,0,.392,1.234,.29,FLAME,LED)
	part(jet,"04efff",0,-.45,.078,.31,.992,.236,FLAME,LED)
	part(jet,"ceffff",0,-.28,.154,.222,.621,.188,FLAME,LED)
	part(jet,"ffffff",0,-.133,.182,.16,.342,.143,OVAL,LED)
	part(jet,"9dffff",-.062,-1.147,.052,.042,.204,.044,CUT,LED)
	return pack

func lost_explorer(prone := false) -> Puppet:
	var a := Puppet.new()
	a.mirror = joint(a)
	a.body = joint(a.mirror)
	_suit(a,true)
	# Sit on the deck with bent knees, one glove on the ground, visor tipped down.
	a.body.position.y = .565
	a.body.rotation.z = .29
	part(a.torso,RUBBER,-.04,-.455,0,.49,.25,.44,PUFF)
	a.head.position.y -= .065
	a.head.rotation.z = -.61
	a.head.scale = Vector3.ONE*.85
	a.hand.position = Vector3(-.25,-.11,.16)
	a.hand.rotation.z = -.72
	a.free_hand.rotation.z = .43
	for i in 2:
		a.fins[i].hide()
		a.legs[i].position = Vector3(.06+i*.14,-.38,.13-i*.28)
		a.legs[i].rotation.z = 1.48-i*.21
		a.knees[i].rotation.z = -1.11+i*.50
		a.soles[i].rotation.z = .42
	if prone:
		_fallen_pose(a)
	group_parts(a,"fallen_explorer" if prone else "lost_explorer")
	return a

# The prone suit is static. Anchor the joints in deck space so that the
# resting hand, boot soles and fingers on the rung all keep their contacts.
func _suit_segment(root: Node3D, start: Vector3, end: Vector3, width: float, color := SUIT_WHITE) -> Node3D:
	var mid := start.lerp(end,.5)
	var limb := joint(root,mid.x,mid.y,mid.z)
	limb.quaternion = Quaternion(Vector3.UP,start.direction_to(end))
	part(limb,color,0,0,0,width,start.distance_to(end)+.075,width,PUFF)
	return limb

func _fallen_pose(a: Puppet) -> void:
	var root := a.mirror
	a.body.position = Vector3(.14,.32,0)
	a.body.rotation.z = -1.32
	a.head.position = Vector3(-.051,.57,.035)
	a.head.rotation.z = .56
	a.head.scale = Vector3.ONE*.79
	a.hand.hide()
	a.free_hand.hide()
	# The far arm passes behind the visor. The fingers curl over the rung.
	var elbow := Vector3(.93,.366,-.29)
	var wrist := Vector3(1.197,.56,-.39)
	_suit_segment(root,Vector3(.1,.37,-.15),elbow,.217)
	part(root,RUBBER,elbow.x,elbow.y,elbow.z,.23,.22,.215,PUFF)
	var sleeve := _suit_segment(root,elbow,wrist,.198)
	part(sleeve,SLATE,0,.145,0,.207,.064,.209,BAND)
	part(root,RUBBER,1.269,.619,-.386,.24,.167,.18,PUFF)
	for i in 3:
		var x := 1.292+i*.059
		part(root,SLATE,x,.646-i*.009,-.32,.081,.097,.142,PUFF).rotation.z = -.3
		part(root,"403c50",x+.025,.59-i*.009,-.308,.073,.105,.093,PUFF).rotation.z = .31
	# Near shoulder and forearm rest on the floor, just under the visor.
	_suit_segment(root,Vector3(.126,.427,.246),Vector3(-.049,.135,.32),.225)
	var cap := joint(root,.113,.431,.287)
	cap.rotation.z = .5
	part(cap,SUIT_WHITE,0,0,0,.248,.251,.175,.42)
	part(cap,MISSION_ORANGE,.026,.004,.087,.083,.176,.025,BLOCK)
	part(root,RUBBER,-.044,.113,.33,.198,.21,.206,PUFF)
	_suit_segment(root,Vector3(-.03,.099,.35),Vector3(.213,.092,.43),.18)
	part(root,SLATE,.205,.092,.44,.069,.175,.18,BAND)
	part(root,RUBBER,.298,.075,.469,.214,.15,.19,PUFF)
	for i in 3:
		part(root,"504b61",.299+i*.06,.065-i*.007,.551,.085,.131,.086,PUFF).rotation.z = .57
	# Reuse the two boots, with the near sole turned towards the camera.
	for i in 2:
		a.legs[i].hide()
		var boot := a.soles[i]
		boot.reparent(root,false)
		boot.position = Vector3(-1.145,.148,-.11) if i==0 else Vector3(-.698,0,.254)
		boot.rotation = Vector3(0,0,-PI*.5) if i==0 else Vector3(0,-.8,0)
	_suit_segment(root,Vector3(-.292,.176,-.116),Vector3(-1.01,.144,-.116),.238)
	_suit_segment(root,Vector3(-.313,.194,.121),Vector3(-.584,.327,.205),.285)
	_suit_segment(root,Vector3(-.584,.327,.205),Vector3(-.676,.139,.252),.261)
	part(root,RUBBER,-.59,.334,.298,.23,.222,.102,OVAL)
	part(root,MISSION_ORANGE,-.59,.342,.335,.196,.183,.09,OVAL)

func _climbing_gear(a: Puppet) -> void:
	# Rear view, with independent hands and soles so contact points can
	# remain stationary while the hips and shoulders move between rungs.
	a.grips = joint(a.body)
	part(a.grips,RUBBER,0,.097,0,.338,.118,.307,BAND)
	for side in [-1,1]:
		var limb := joint(a.grips)
		a.climb_limbs.append(limb)
		var upper := joint(limb)
		var lower := joint(limb)
		a.sleeves.append(upper)
		a.forearms.append(lower)
		part(upper,SUIT_WHITE,0,0,0,.218,1.12,.222,PUFF)
		part(lower,SUIT_WHITE,0,0,0,.195,1.11,.196,PUFF)
		part(lower,MISSION_ORANGE,0,.25,0,.206,.22,.209,BAND)
		var grip := joint(limb)
		a.gloves.append(grip)
		part(grip,RUBBER,0,0,0,.249,.262,.275,PUFF)
		part(grip,SLATE,-.068*side,.02,.094,.119,.162,.126,PUFF)
		for i in 3:
			part(grip,SLATE,.071*side,.082-.078*i,.083,.086,.061,.092,PUFF)
		var thigh := joint(a.grips)
		a.thighs.append(thigh)
		part(thigh,SUIT_WHITE,0,0,0,.252,1.30,.245,PUFF)
		part(thigh,"eb7713",0,-.13,0,.255,.16,.251,BAND)
		var shin := joint(a.grips)
		a.shins.append(shin)
		part(shin,RUBBER,0,0,0,.212,1.23,.216,PUFF)
		part(shin,SUIT_WHITE,0,.1,0,.231,.75,.24,PUFF)
		var boot := joint(a.grips)
		a.boots.append(boot)
		part(boot,RUBBER,0,.127,0,.294,.254,.393,PUFF)
		part(boot,SLATE,0,.147,.083,.311,.183,.263,PUFF)
		part(boot,INK,0,.052,0,.323,.106,.445,BLOCK)
		part(boot,SUIT_WHITE,0,.116,.218,.268,.044,.023,BLOCK)
		for x in [-.081,0.,.081]:
			part(boot,"55465a",x,.049,.223,.043,.058,.024,BLOCK)

func _storm_orb(a: Puppet, look: int) -> void:
	# Front depth plane, including clearance for the widest tilted ring.
	a.arm = joint(a.mirror,0,0,1.89)
	var arm := a.arm
	a.shoulder = joint(arm)
	a.sleeve = joint(a.shoulder)
	if not look:
		a.shoulder_anchor = Vector3(-.11,-.17,0.)
		part(a.shoulder,RUBBER,0,0,0,.301,.291,.27,PUFF)
		a.shoulder_guard = joint(a.shoulder)
		_plate(a.shoulder_guard,"pauldron",SUIT_WHITE,Vector3(-.028,.075,.056),[
			Vector2(-.193,-.047),Vector2(-.176,.059),Vector2(-.115,.143),
			Vector2(.049,.139),Vector2(.164,.052),Vector2(.117,-.086),Vector2(-.063,-.103)],.114)
		_plate(a.shoulder_guard,"stripe",MISSION_ORANGE,Vector3(-.033,.111,.171),[
			Vector2(-.157,-.023),Vector2(-.13,.033),Vector2(.04,.033),
			Vector2(.136,-.027),Vector2(.114,-.065)],.009,.04)
		_mission_patch(joint(a.shoulder_guard,-.028,-.059,.182),.174)
		# The sleeve spans the live shoulder-to-grip distance at any aim angle.
		part(a.sleeve, RUBBER,.49,0,.031,1.04,.201,.205,PUFF)
		_plate(a.sleeve,"bracer",SUIT_WHITE,Vector3(.556,0.,-.039),[
			Vector2(-.245,.085),Vector2(-.13,.135),Vector2(.20,.124),Vector2(.266,.069),
			Vector2(.228,-.107),Vector2(-.186,-.126)],.23,.19)
		part(a.sleeve,MISSION_ORANGE,.615,0,.195,.122,.163,.019,BLOCK).rotation.z = -.17
		part(arm, RUBBER,.342,-.011,0,.243,.29,.315,PUFF)
		part(arm, SLATE,.356,-.13,0,.097,.225,.117,BLOCK).rotation.z = -.16
		for finger in 3:
			part(arm,"404153",.346,-.117+.065*finger,.144,.139,.064,.082,PUFF)
		part(arm, RUBBER,.303,.063,.149,.134,.093,.092,PUFF).rotation.z = .4
		part(arm, trim, .514,0,0,.368,.447,.441, PUFF)
		part(arm, "174463", .588,0,0, .474,.15,.474,BAND).rotation.z = PI*.5
		part(arm, enamel, .474,0,.201, .183,.183,.081)
		part(arm, "093455", .474,0,.242, .132,.132,.026)
		part(arm, SIGNAL, .474,0,.256, .081,.081,.017,OVAL,LED)
	for tint: String in ["","92ff25","ff26bf"]:
		var launcher := joint(arm,.92)
		a.launchers.append(launcher)
		part(launcher, RUBBER,0,0,0,.83,.56,.58,PUFF)
		part(launcher, trim,-.13,0,0,.38,.63,.61,PUFF)
		part(launcher, tint if tint else ALLOY,.13,0,0,.21,.65,.63,PUFF,LED if tint else .65)
		part(launcher, SLATE,.34,0,0,.65,.23,.65,BAND).rotation.z = PI*.5
		part(launcher, tint if tint else SLATE,-.12,.277,0,.35,.32,.38,OVAL,LED if tint else .65)
		part(launcher, SLATE,-.13,0,.31,.23,.21,.06,PUFF)
		if tint:
			glow(launcher,tint,.12,.02,.37,1.42,1.38,.8)
		launcher.hide()
	a.funnel = joint(arm,.79)
	var nozzle := a.funnel
	part(nozzle, RUBBER,0,0,0,.48,.46,.45,PUFF)
	part(nozzle, enamel,-.06,0,0,.21,.51,.5,PUFF)
	part(nozzle, SIGNAL,.09,0,0,.12,.48,.47,PUFF,LED)
	a.turbine = joint(nozzle,.18)
	for i in 4:
		var span := .45+i*.115
		part(a.turbine, trim if i==3 else "08748e",i*.078,0,0,span,.135,span,BAND).rotation.z = PI*.5
	part(a.turbine, INK,.317,0,0,.69,.07,.69,BAND).rotation.z = PI*.5
	part(a.turbine, SIGNAL,.356,0,0,.38,.76,.76,RING,LED)
	for i in 6:
		var vane := joint(a.turbine)
		vane.rotation.x = TAU*i/6.
		part(vane, accent if i%2 else trim,.128,.296,0,.39,.066,.094,PUFF).rotation.z = .53
	a.funnel.hide()
	if look:
		a.tip = joint(arm,1.15)
	else:
		part(arm,MISSION_BLUE,.87,.29,0,.107,.18,.1,BLOCK)
		var lamp := joint(arm,.87,.408,0)
		lamp.rotation.z = -PI*.5
		part(lamp,MISSION_ORANGE,0,0,0,.219,.292,.219,BAND)
		part(lamp,MISSION_BLUE,0,.112,0,.23,.046,.23,BAND)
		part(lamp,"fff6b8",0,.156,0,.18,.03,.18,BAND,LED)
		a.lens = joint(lamp,0,.178,.04)
		glow(a.lens,"ffce68",0,0,.08,.32,.32,.56)
		part(arm, "036a90", .824,0,0, .53,.276,.276,PUFF)
		part(arm, SIGNAL, .872,0,.094, .535,.148,.166,PUFF,LED)
		# Three floating gyroscopes around a luminous spindle.
		for i in 3:
			var ring := joint(arm,.675+i*.157)
			a.rings.append(ring)
			var size := .59-i*.066
			part(ring,enamel,0,0,0,.577,size,size,RING,1.16)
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
	part(b, trim, 0,0,0, .644,.506,.546, BLOCK)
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
		part(wing,enamel,.146*i,0,0,.345,.137,.289,PUFF)
		part(b,SLATE,.142*i,-.248,0,.141,.096,.159,BAND)
		part(b,SIGNAL,.142*i,-.292,0,.099,.042,.118,BAND,LED)
	part(b,SLATE,-.082,.302,0,.023,.174,.025)
	part(b,accent,-.082,.389,0,.085,.085,.085)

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

func _sporello(a: Puppet) -> void:
	# A many-legged mushroom with a scalloped violet cap and warm gills.
	a.head = joint(a.body,0,.06,.02)
	var h := a.head
	part(h,"ffdfa8",0,0,0,.61,.55,.55,PUFF)
	var face := joint(h,.075,-.025,.266)
	face.rotation.y = .3
	for side in [-1,1]:
		_eye(face,.113*side,.018,0,.097)
		part(face,"ff809e",.17*side,-.053,0,.073,.035,.02,OVAL,LED)
		for i in 3:
			var leg := joint(a.body,(i-1)*.233,-.098,.124*side)
			a.legs.append(leg)
			part(leg,"b256b6",.033*(i-1),-.085,0,.105,.27,.11,PUFF)
			part(leg,"ffcfb0",.068*(i-1),-.228,0,.143,.17,.14,PUFF)
	part(face,INK,0,-.071,.034,.128,.088,.055,SMILE)
	part(face,"ff5277",0,-.096,.051,.081,.039,.022,OVAL,LED)
	part(h,"8937d6",0,.258,0,1.04,.5,.92,OVAL)
	for i in 10:
		var petal := joint(h)
		petal.rotation.y = i*TAU/10.
		var lobe := joint(petal,0,.234,.358)
		lobe.rotation.x = .55
		part(lobe,"d157f6",0,0,0,.31,.234,.482,PUFF)
		part(lobe,"ff994d",0,-.061,.012,.305,.154,.476,PUFF)
		part(lobe,"fff591",0,-.087,.207,.092,.063,.078,OVAL,LED)
		part(lobe,"ffdefb",0,.124,.042,.087,.043,.115,OVAL,LED)
	glow(h,"ffb550",0,.08,-.2,1.43,1.06,.36)

func _mossback(a: Puppet) -> void:
	var b := a.body
	# A small six-footed seedling with a moss mantle and a pair of budding leaves.
	part(b,"58c19e",-.128,-.065,0,.756,.52,.546,PUFF)
	part(b,"fff2b0",-.086,-.158,.048,.613,.37,.506,OVAL)
	for i in [-1,0,1]:
		for side in [-1,1]:
			var leg := joint(b,-.118+.232*i+.05*side,-.206,.148*side)
			a.legs.append(leg)
			part(leg,"67d5a5",0,-.071,0,.154,.218,.173,PUFF)
			part(leg,"e6ffad",.017,-.142,.016,.18,.122,.18,PUFF)
	for i in 4:
		var bush := joint(b,-.426+.124*i,.07+.105*sin(i*.88),.035)
		bush.rotation.z = .92-.26*i
		part(bush,"25936f",0,0,0,.31,.327,.581,PUFF)
		part(bush,"80d451",0,.057,.006,.267,.324,.567,PUFF)
		part(bush,"d5f568",0,.127,.195,.179,.157,.187,OVAL)
	a.head = joint(b,.152,.037,.14)
	var h := a.head
	part(h,"92e4ab",0,0,0,.691,.60,.59,OVAL)
	part(h,"fff4b7",.039,-.054,.151,.621,.494,.424,OVAL)
	var face := joint(h,.057,-.033,.344)
	face.rotation.y = .22
	for i in [-1,1]:
		_eye(face,.143*i,.043,-.004,.137)
		part(face,"ff8d8a",.198*i,-.039,.002,.088,.044,.036,OVAL,LED)
		var sprout := joint(h,.155*i,.201,0.)
		a.wings.append(sprout)
		var leaf := joint(sprout)
		leaf.rotation.z = -.62*i
		part(leaf,"239479",0,.122,0,.141,.319,.117,OVAL)
		part(leaf,"b2ef59",.022*i,.167,.037,.139,.256,.1,OVAL)
		part(leaf,"f4ffa0",0,.278,.003,.085,.085,.081,OVAL,LED)
	part(face,INK,0,-.063,.028,.155,.106,.066,SMILE)
	part(face,"ff697a",0,-.094,.056,.091,.043,.023,OVAL,LED)
