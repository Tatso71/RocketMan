extends Node2D
# World-space billboard layer. Drawn with the same orthographic projection
# as the actor rig so the small effects stay sharp at any window size.
const Rush = preload("res://arcade/rush.gd")
const Regen = preload("res://arcade/regeneration.gd")
const Icons = preload("res://scripts/data/item_icon_catalog.gd")
const BomberArt = preload("res://arcade/cast/bombardino.gd")
const NormalBomb = preload("res://assets/ui/items/arcade_bomb.svg")
const HeartBonus = preload("res://assets/ui/items/arcade_heart.svg")
const SCALE := 720.0/12.6
const CENTER := Vector2(640,360)
const FLIP := Vector2(1,-1)
const MINT := Color("58fff4")
const HONEY := Color("ffbf30")
var center := Vector2.ZERO
var s: Rush
var specks: Array[Dictionary] = []
var flashes: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var glow: GradientTexture2D
var trail := PackedVector2Array()
var rinse_wait := 0.
var smoke_wait := 0.
var suit_smoke := preload("res://arcade/cast/suit_smoke.gd").new()
var acid_drop_wait := 0.
var clean_time := 0.
var bubble_scale := 1.

# ANGLE uploads a separate mesh for each draw_colored_polygon. Small fans
# and quads share the 2D batch instead, even during large chain reactions.
func fill_shape(vertices: PackedVector2Array, tint: Color) -> void:
	var colors := PackedColorArray([tint])
	if vertices.size() <= 4:
		draw_primitive(vertices,colors,[])
		return
	var origin := Vector2.ZERO
	for v in vertices:
		origin += v
	origin /= vertices.size()
	var prev := vertices[-1]
	for v in vertices:
		draw_primitive([origin,prev,v],colors,[])
		prev = v

func segment(a: Vector2, b: Vector2, tint: Color, width: float) -> void:
	var n := a.direction_to(b).orthogonal()*(width*0.5)
	draw_primitive([a+n,b+n,b-n,a-n],[tint],[])

func stroke(points: PackedVector2Array, tint: Color, width: float) -> void:
	for i in range(1,points.size()):
		segment(points[i-1],points[i],tint,width)

func stroke_arc(p: Vector2, r: float, a: float, b: float, n: int, tint: Color, width: float) -> void:
	var prev := Vector2.from_angle(a)
	var outer := r+width*0.5
	var inner := r-width*0.5
	for i in range(1,n+1):
		var v := Vector2.from_angle(lerpf(a,b,float(i)/n))
		draw_primitive([p+prev*outer,p+v*outer,p+v*inner,p+prev*inner],[tint],[])
		prev = v

func disc(p: Vector2, r: float, tint: Color) -> void:
	var n := clampi(ceili(r*1.35),12,48)
	var prev := Vector2.RIGHT*r
	for i in range(1,n+1):
		var v := Vector2.from_angle(TAU*i/n)*r
		draw_primitive([p,p+prev,p+v],[tint],[])
		prev = v

func _ready() -> void:
	glow = GradientTexture2D.new()
	glow.width = 128
	glow.height = 128
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5,0.5)
	glow.fill_to = Vector2(1,.5)
	glow.gradient = Gradient.new()
	glow.gradient.offsets = PackedFloat32Array([0.0,0.24,0.56,1.0])
	glow.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.72),Color(1,1,1,.19),Color(1,1,1,0)])

func screen(p: Vector2) -> Vector2:
	return CENTER+(p-center)*FLIP*SCALE

func halo(p: Vector2, radius: float, color: Color) -> void:
	draw_texture_rect(glow, Rect2(p-Vector2.ONE*radius,Vector2.ONE*radius*2.0),false,color)

func sparkle(p: Vector2, r: float, color: Color) -> void:
	var shape := PackedVector2Array()
	for i in 8:
		shape.append(p+Vector2.from_angle(i*PI/4)*r*(0.24 if i%2 else 1.0))
	fill_shape(shape,color)

func gem_tint(kind: String) -> Color:
	return Rush.Blobs.COLORS.get(kind,HONEY if kind=="gold" else Color("50e2ff"))

func jewel(p: Vector2, r: float, spin: float, kind := "blue") -> void:
	var tint := gem_tint(kind)
	halo(p,r*2.2,Color(tint,0.4))
	var x := r * (0.63+0.29*absf(sin(spin)))
	var a := p+Vector2(0,-r)
	var b := p+Vector2(x,-r*.35)
	var c := p+Vector2(x*.84,r*.42)
	var d := p+Vector2(0,r)
	var e := p+Vector2(-x*.87,r*.4)
	var f := p+Vector2(-x,-r*.34)
	var mid := p+Vector2(x*sin(spin)*0.46,-r*.16)
	if kind!="blue":
		var deep := Color("e57b09") if kind=="gold" else tint.darkened(.32)+Color(0,0,.14,0)
		fill_shape([a,b,c,d,e,f],tint)
		fill_shape([a,b,mid,f],tint.lightened(.47))
		fill_shape([a,mid,f],Color.WHITE)
		fill_shape([b,c,d,mid],deep)
		fill_shape([c,d,mid],tint.darkened(.14))
		fill_shape([mid,d,e],tint.lightened(.46))
		stroke([a,b,c,d,e,f,a],tint.lightened(.75),maxf(1.,r*.09))
		return
	fill_shape([a,b,c,d,e,f],Color("008ced"))
	fill_shape([a,b,mid,f],tint)
	fill_shape([a,mid,f],Color.WHITE)
	fill_shape([f,mid,d,e],Color("07d8ff"))
	fill_shape([b,c,d,mid],Color("0752c9"))
	fill_shape([mid,d,e],Color("84f4ff"))
	stroke([a,b,c,d,e,f,a],Color("d9ffff"),maxf(0.8,r*0.072))

func orb(p: Vector2,r: float, u: float) -> void:
	halo(p,r*2.35,Color(HONEY,.32+.24*u))
	var factor := r/22.
	draw_texture_rect(NormalBomb,Rect2(p-Vector2(27,39)*factor,Vector2.ONE*64.*factor),false)

func spray(p: Vector2, count: int, color: Color, force: float, size: float, shards: bool) -> void:
	for i in count:
		if specks.size()>=300:
			return
		var v := Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(force*.24,force)
		if shards:
			v.y += 2.45
		var life := rng.randf_range(.27,.58)
		specks.append({"p":p,"v":v,"life":life,"total":life,"c":color.lightened(rng.randf()*0.22),"size":size*rng.randf_range(.38,1.22),"shard":shards})

func _scatter_armor(center: Vector2) -> void:
	const PIECES := 12
	var phase := rng.randf_range(0.,TAU)
	for i in PIECES:
		if specks.size()>=300:
			break
		var angle := phase+TAU*(i+rng.randf_range(-.16,.16))/PIECES
		var velocity := Vector2.from_angle(angle)*rng.randf_range(3.2,5.6)
		var life := rng.randf_range(.55,.82)
		specks.append({"p":center,"v":velocity,"life":life,"total":life,
			"c":Color("bb4f1c").lightened(rng.randf_range(0.,.16)),
			"size":rng.randf_range(5.,10.),"shard":true,"spin":rng.randf_range(10.,19.)*(-1 if i%2 else 1)})

func _scatter_stones(center: Vector2) -> void:
	# Cosmetic fragments use the same terrain bounce as shell pieces.
	for i in 22:
		if specks.size()>=300:
			break
		var side := -1. if i%2 else 1.
		var large := i<6
		var v := Vector2(side*rng.randf_range(.8,2.4),rng.randf_range(2.4,4.4))
		var life := rng.randf_range(.57,.8) if large else rng.randf_range(.22,.45)
		specks.append({"p":center+Vector2(side*rng.randf_range(.08,.38),-.12),
			"v":v,"life":life,"total":life,"shard":true,"stone":true,
			"size":rng.randf_range(5.5,8.) if large else rng.randf_range(1.3,3.),
			"spin":side*rng.randf_range(6.,15.),"c":Color("b45624").lightened(rng.randf_range(0.,.16))})

# Vertical colour stops keep the wake as tall as the shell, even over gaps.
const WAKE_HEIGHTS := [-.46,-.34,-.24,.22,.33,.44]
const WAKE_COLORS := [Color("237cff00"),Color("53deff99"),Color("229affaa"),
	Color("175af78c"),Color("3dc8ff88"),Color("236dff00")]

func _corazzap_wake(b: Rush.Hazard.Armadillo) -> void:
	for i in range(1,b.wake.size()):
		var a := b.wake[i-1]
		var z := b.wake[i]
		var start := screen(Vector2(a.x,a.y))
		var end := screen(Vector2(z.x,z.y))
		var fade := smoothstep(0.,b.TRAIL_TIME,a.z-s.time)
		var strength := smoothstep(0.,b.TRAIL_TIME,z.z-s.time)
		for j in WAKE_HEIGHTS.size()-1:
			var top := Vector2(0,WAKE_HEIGHTS[j]*SCALE)
			var bottom := Vector2(0,WAKE_HEIGHTS[j+1]*SCALE)
			var c0: Color = WAKE_COLORS[j]
			var c1: Color = WAKE_COLORS[j+1]
			draw_primitive([start+top,end+top,end+bottom,start+bottom],
				[Color(c0,c0.a*fade),Color(c0,c0.a*strength),Color(c1,c1.a*strength),Color(c1,c1.a*fade)],[])

func _pod_gravel(at: Vector2,count: int,stone := Color("397863"),top := Color("b1e6bf")) -> void:
	for i in count:
		if specks.size()>=300:
			break
		var side := -1. if i%2 else 1.
		var life := rng.randf_range(.33,.51)
		specks.append({"p":at+Vector2(side*rng.randf_range(.14,.31),.06),
			"v":Vector2(side*rng.randf_range(.85,2.1),rng.randf_range(2.2,3.8)),
			"life":life,"total":life,"shard":true,"stone":true,
			"size":rng.randf_range(3.5,6.2),"spin":side*rng.randf_range(7.,19.),
			"c":stone.lightened(rng.randf_range(0.,.24)),"top":top})

func _fragment_flight(a: Dictionary,dt: float) -> void:
	var remaining := dt
	while remaining>0.:
		var step := minf(remaining,.025)
		remaining -= step
		a.v.y -= 17.*step
		var next: Vector2 = a.p+a.v*step
		if s.world.solid(Vector2(next.x,a.p.y)):
			a.v.x *= -.38
		else:
			a.p.x = next.x
		if s.world.solid(Vector2(a.p.x,next.y)):
			a.v.y *= -.36
			a.v.x *= .72
			a.spin *= .8
		else:
			a.p.y = next.y

func _worm_dust(at: Vector2, normal: Vector2, burst: int) -> void:
	var axis := normal if normal!=Vector2.ZERO else Vector2(0,1)
	var tangent := axis.orthogonal()
	for i in burst*3:
		if specks.size()>=300:
			return
		var drift := tangent*rng.randf_range(-1.,1.)
		var life := rng.randf_range(.27,.53)
		var pos := at+drift*.14
		if i%3==0:
			specks.append({"p":pos,"v":axis*rng.randf_range(.5,1.5)+drift,
				"life":life,"total":life,"dust":true,"size":rng.randf_range(14.,25.),
				"c":Color("ab5c47").lerp(Color("ffd59d"),rng.randf_range(.18,.84))})
		else:
			specks.append({"p":pos,"v":axis*rng.randf_range(1.3,3.2)+drift*1.7,
				"life":life*.75,"total":life*.75,"shard":true,"stone":true,
				"size":rng.randf_range(1.6,3.3),"spin":rng.randf_range(-17.,17.),
				"c":Color("863e3b"),"top":Color("e69864")})

func effect(e: Dictionary) -> void:
	match e.kind:
		"flea_dust":
			_worm_dust(e.p,e.value,3)
		"flea_break":
			var first := specks.size()
			spray(e.p,7,Color("f33925"),2.7,2.4,true)
			if e.value>0.:
				for i in range(first,specks.size()):
					specks[i].approach = e.value
		"basalt_soil":
			var first := specks.size()
			_worm_dust(e.p,e.value,4)
			for i in range(first,specks.size()):
				var piece: Dictionary = specks[i]
				if piece.has("dust"):
					piece.c = Color("b0a09b")
				else:
					piece.c = Color("383039")
					piece.top = Color("988a86")
		"frog_soil":
			_worm_dust(e.p,e.value,2)
		"frog_break":
			spray(e.p,12,Color("98ce33"),3.6,4.,true)
			spray(e.p,8,Color("ff329b"),3.1,3.,false)
		"beetle_break":
			spray(e.p,12,Color("552d6d"),4.6,6.,true)
			spray(e.p,10,Color("ffb748"),4.,3.,true)
			spray(e.p,15,Color("b1ef47"),3.1,3.,false)
		"worm_break":
			_scatter_stones(e.p)
			spray(e.p,14,Color("ffb64e"),3.4,4.,true)
		"worm_gravel","worm_warn","worm_rise":
			_worm_dust(e.p,e.value,7 if e.kind=="worm_rise" else (4 if e.kind=="worm_warn" else 2))
		"bat_dust":
			spray(e.p,3,Color("98aaf2"),1.5,1.65,false)
		"bat_pop":
			spray(e.p,7,Color("8c70ea"),3.65,3.,true)
			spray(e.p,4,Color("69e5ff"),2.8,1.6,false)
		"bat_bite":
			spray(e.p,8,Color("fff873"),3.2,1.75,false)
		"weld_debris":
			var axis: Vector2 = e.value.normal
			for i in (6 if e.value.heavy else 3):
				if specks.size()>=300:
					break
				var life := rng.randf_range(.24,.47)
				var hot: bool = e.value.steel or i%3==0
				var size := rng.randf_range(1.3,3.) if hot else rng.randf_range(3.,5.8)
				var spread := .19 if e.value.heavy else .025
				var p: Vector2 = e.p+axis*.045+axis.orthogonal()*rng.randf_range(-spread,spread)
				specks.append({"p":p,"v":axis.rotated(rng.randf_range(-1.22,1.22))*rng.randf_range(1.8,5.1),
					"life":life,"total":life,"shard":true,"stone":true,"size":size,
					"spin":rng.randf_range(-19.,19.),"c":Color("ff992a") if hot else Color("374164").lightened(rng.randf_range(0.,.2)),
					"top":Color("fff09e") if hot else Color("8ba3db")})
		"vent_gravel":
			var axis:Vector2=e.value
			for i in rng.randi_range(5,9):
				if specks.size()>=300:
					break
				var life:=rng.randf_range(.42,.72)
				specks.append({"p":e.p+axis.orthogonal()*rng.randf_range(-.08,.08),
					"v":axis.rotated(rng.randf_range(-.46,.46))*rng.randf_range(3.6,7.2),
					"life":life,"total":life,"shard":true,"stone":true,
					"size":rng.randf_range(3.,6.),"spin":rng.randf_range(-18.,18.),
					"c":Color("633123").lightened(rng.randf_range(0.,.16)),"top":Color("e99154")})
		"pod_dig","pod_gravel":
			_pod_gravel(e.p,4)
		"pod_emerge":
			_pod_gravel(e.p,8)
		"blink_pop":
			flashes.append({"p":e.p,"r":.92,"u":0.,"color":Color("ff9be1"),"speed":4.6,"bounce":true})
			spray(e.p,12,Color("ff8acf"),4.6,3.,false)
		"hatch":
			spray(e.p,12,Color("fff4cc"),3.7,6.,true)
		"spores":
			spray(e.p,31,Color("dcff64"),3.2,6.,false)
			flashes.append({"p":e.p,"r":Rush.Hazard.SPORE_RADIUS,"u":0.,"color":Color("d4ff58"),"speed":3.})
		"pierce":
			spray(e.p,9,Color("ff7e98"),2.,5.,false)
		"bounce":
			spray(e.p,6,HONEY,3.8,5,false)
			flashes.append({"p":e.p,"r":.62,"u":0.,"color":HONEY,"speed":6.2,"bounce":true})
		"gas_release","sample":
			var color: Color = Rush.GAS_TINT[e.value]
			var r := .5 if e.kind=="sample" else 2.
			flashes.append({"p":e.p,"r":r,"u":0.,"color":color,"speed":2.5})
			spray(e.p,23,color,r*4.,8.,false)
		"construct":
			spray(e.p,12,MINT,3.8,5,false)
			flashes.append({"p":e.p,"r":.85,"u":0.,"color":MINT,"speed":4.2})
		"unseal":
			spray(e.p,23,Color("beff56"),3.2,8.,false)
			flashes.append({"p":e.p,"r":1.23,"u":0.,"color":MINT,"speed":2.4})
		"clean":
			clean_time = 1.
			flashes.append({"p":e.p,"r":1.12,"u":0.,"color":MINT,"speed":2.65})
			spray(e.p,14,Color("d4fffc"),3.7,9,false)
		"scorpion_pop":
			spray(e.p,26,Color(Rush.GasBurst.PETROL),3.9,5.,false)
			_scatter_armor(e.p)
			flashes.append({"p":e.p,"r":.8,"u":0.,"color":Color(Rush.GasBurst.AQUA),"speed":5.})
		"corazzap_gravel":
			for i in rng.randi_range(3,5):
				if specks.size()>=300:
					break
				var life := rng.randf_range(.24,.49)
				var side := -float(e.value)
				specks.append({"p":e.p+Vector2(rng.randf_range(-.07,.07),0),
					"v":Vector2(side*rng.randf_range(.9,3.8),rng.randf_range(1.3,3.5)),
					"life":life,"total":life,"shard":true,"stone":true,
					"size":rng.randf_range(1.7,5.3),"spin":side*rng.randf_range(5.,18.),
					"c":Color("475a99").lerp(Color("93ceeb"),rng.randf())})
		"corazzap_shock","corazzap_pop":
			var burst: bool = e.kind=="corazzap_pop"
			spray(e.p,22 if burst else 11,Color("79f6ff"),4.,5.,false)
			if burst:
				for i in 15:
					if specks.size()>=300:
						break
					var life := rng.randf_range(.55,.88)
					var dx := rng.randf_range(-1.,1.)
					specks.append({"p":e.p+Vector2(dx*.3,rng.randf_range(-.12,.18)),
						"v":Vector2(dx*4.2,rng.randf_range(1.6,5.6)),"life":life,"total":life,
						"shard":true,"stone":true,"size":rng.randf_range(6.,12.),
						"spin":rng.randf_range(8.,18.)*(-1 if i%2 else 1),
						"c":Color("4926a4").lerp(Color("914de4"),rng.randf()),"top":Color("bf9aff")})
			flashes.append({"p":e.p,"r":.86 if burst else .48,"u":0.,"color":Color("7efaff"),"speed":6.})
		"carapace":
			spray(e.p,9,Color("ffe497"),3.6,4.,true)
			flashes.append({"p":e.p,"r":.36,"u":0.,"color":Color("fff1ba"),"speed":9.})
		"spine_burst":
			# Short dust plumes between the rays leave the darts visible.
			for i in range(Rush.Hazard.SPINES/2):
				var axis := Vector2.from_angle(TAU*(i+.5)/Rush.Hazard.SPINES)
				var life := rng.randf_range(.18,.32)
				specks.append({"p":e.p+axis*.31,"v":axis*2.7,"life":life,"total":life,
					"size":rng.randf_range(11.,19.),"pollen":true,"shard":false})
			_scatter_stones(e.p)
		"agave_rustle":
			for side in [-1,1]:
				var edge: Vector2 = e.p+Vector2(side*.42,.36)
				spray(edge,4,Color("c53a24"),3.45,5.1,true)
				spray(edge,3,Color("97a338"),2.6,4.2,true)
				spray(edge-Vector2(0.,.25),4,Color("de9348"),2.1,3.8,true)
		"burrow_break":
			for side in [-1,1]:
				var lip: Vector2 = e.p+Vector2(.34*side,.06)
				spray(lip,10,Color("a34c29"),4.6,8.,true)
				spray(lip,7,Color("ffc373"),3.2,6.,true)
		"burrow_puff":
			spray(e.p,24,Color("cd7135"),2.6,7.,true)
			spray(e.p+Vector2(0.,.15),14,Color("f9ba6c"),1.8,5.,false)
		"burrow_soil":
			for side in [-1,1]:
				var edge: Vector2 = e.p+Vector2(.23*side,.04)
				spray(edge,6,Color("a25126"),1.85,5.,true)
				spray(edge,4,Color("e99b4c"),1.25,3.,true)
		"vine_impact":
			spray(e.p,6,Color("947451"),1.35,5,true)
			spray(e.p,4,Color("658322"),1.65,7,true)
		"vine_burst":
			spray(e.p,17,Color("e71957"),4.6,12,true)
			spray(e.p,10,Color("ff6190"),3.7,7,false)
			spray(e.p,6,Color("729728"),3.1,8,true)
		"chips":
			var tint := Color("b4533b" if e.value==1 else "cf723f")
			if s.world.planet=="Nox":
				tint = Color("9262d1" if e.value==1 else "6246ac")
			spray(e.p,4,MINT if e.value==Rush.Burrow.BLUE_CUBE else tint,6.6,10,true)
		"pop","rare":
			var pop: bool = e.kind=="pop"
			var c: Color = Rush.Blobs.COLORS[e.value.kind] if pop else gem_tint(e.value)
			flashes.append({"p":e.p,"r":1.12 if pop else .58,"u":0.,"color":c,"speed":3.6})
			spray(e.p,15 if pop else 7,c,5.6 if pop else 2.8,9,false)
		"stir":
			var chips: Color = {"Vulcania":Color("58494a"),"Duna":Color("994961") if s.pos.y<0. else Color("e37538"),"Viridia":Color("337961"),"Ocra":Color("724337"),"Nox":Color("7953be"),"Abisso":Color("403667")}[Rush.Burrow.biome(s.world.planet)]
			spray(e.p+Vector2(0,-.13),4,chips,1.15,4,true)
		"split":
			spray(e.p,11,Color("ffb454"),4.,6.,false)
		"acid_hit":
			spray(e.p,10,Rush.Blobs.COLORS.green,3.8,7,false)
		"impact","burst","hurt","friend","dash","win":
			if e.kind=="hurt" and s.bite_wait==Rush.Hazard.Colony.BITE_GAP:
				return # The contact already has a localized electric burst.
			var c := [HONEY,Color("ff638d"),Color("ff6252"),MINT,MINT,HONEY][["impact","burst","hurt","friend","dash","win"].find(e.kind)] as Color
			var rad: float = e.value if e.kind == "burst" else 1.32
			if e.kind=="burst":
				flashes.append({"p":e.p,"r":rad+Rush.PRESSURE_MARGIN,"u":0.,"color":Color("ffe1ad"),"speed":3.8,"wave":true})
			flashes.append({"p":e.p,"r":rad,"u":0.0,"color":c,"speed":2.4 if e.kind=="burst" else 3.65})
			spray(e.p,36 if e.kind=="burst" else 13,c,rad*5.2,10,false)
		"overload":
			flashes.append({"p":e.p,"r":e.value,"u":0.,"color":MINT,"speed":3.8,"wave":true})
		"fungus_pop":
			flashes.append({"p":e.p,"r":1.15,"u":0.,"color":Color("74eaff"),"speed":3.2})
			spray(e.p,18,Color("584399"),5.,8.,true)
			spray(e.p,16,Color("c4ffff"),7.,6.,false)
		"ingredient","collect":
			spray(e.p,3,MINT,1.9,6,false)
		"heal":
			spray(e.p,12,Color("ff5674"),3.2,8.,false)
			spray(e.p,6,Color("ffefb5"),2.4,6.,false)
		"cloak","arrive":
			spray(e.p,20,MINT if e.kind=="cloak" else Color("ceb6ff"),3.8,6.,false)
		"land","jump":
			spray(e.p,5,Color("e18e62"),2.6,5,true)

func exhaust(dt: float, jets: Array[Node3D]) -> void:
	if not s.thrust or s.stain<=0. or s.washing:
		smoke_wait = 0.
		return
	smoke_wait -= dt
	if dt<=0. or smoke_wait>0. or specks.size()+jets.size()>300:
		return
	smoke_wait = lerpf(.23,.095,s.stain)
	for jet in jets:
		# Follow the animated nozzle, then let each puff drift in world space.
		var tip := jet.to_global(Vector3(0,-.8,0))
		var dir := -jet.global_basis.y.normalized()
		var velocity := Vector2(dir.x+rng.randf_range(-.45,.45),dir.y)*2.
		var life := rng.randf_range(.33,.47)
		specks.append({"p":Vector2(tip.x,tip.y),"v":velocity,"life":life,"total":life,
				"size":rng.randf_range(9.,13.)*(.65+.35*s.stain),"smoke":true})

func _puff(p: Vector2, size: float, u: float) -> void:
	var radius := size*(.4+u)
	var opacity := .86*(1.-smoothstep(.18,1.,u))
	var ash := Color("454158").lerp(Color("acacc1"),u)
	halo(p,radius*1.6,Color(.1,.08,.2,opacity*.7))
	disc(p,radius*.85,Color(ash,opacity))
	disc(p+Vector2(.6,.11)*radius,radius*.55,Color(ash,opacity*.92))
	disc(p-Vector2(.29,.27)*radius,radius*.61,Color(ash.lightened(.23),opacity))

func update_frame(dt: float, camera: Vector2, allow_acid_drops := true) -> void:
	center = camera
	clean_time = 0. if s.stain>0. else maxf(0.,clean_time-dt)
	# Reuse the existing billboard batch. A single short-lived drop per tick
	# keeps the trail cheap even while sprinting.
	var dripping := allow_acid_drops and s.stain>0. and s.chemical==1 and not s.washing and not s.swimming \
		and s.grounded and not s.climbing and absf(s.vel.x)>2.
	if dripping and dt>0.:
		acid_drop_wait -= dt
		if acid_drop_wait<=0. and specks.size()<299:
			acid_drop_wait = .13
			var side := signf(s.vel.x)
			var p := s.pos+Vector2(-side*.28,rng.randf_range(-.22,.28))
			var v := Vector2(-side*rng.randf_range(.8,2.),rng.randf_range(.4,1.3))
			var life := rng.randf_range(.32,.48)
			specks.append({"p":p,"v":v,"life":life,"total":life,
				"c":Rush.GAS_TINT[1],"size":rng.randf_range(3.,5.),"acid_drop":true})
	elif not dripping:
		acid_drop_wait = 0.
	suit_smoke.update(s,dt,allow_acid_drops,SCALE)
	if s.washing and s.stain>0. and dt>0.:
		rinse_wait -= dt
		if rinse_wait<=0. and specks.size()<299:
			rinse_wait = .047
			for side in [-1,1]:
				var start := s.pos+Vector2(side*.24,rng.randf_range(-.12,.42))
				var v := Vector2(side*rng.randf_range(1.1,2.4),rng.randf_range(.6,1.9))
				specks.append({"p":start,"v":v,"life":.32,"total":.32,"c":Rush.GAS_TINT[s.chemical],
						"size":rng.randf_range(2.6,4.6),"shard":false,"rinse":true})
	else:
		rinse_wait = 0.
	for i in range(specks.size()-1,-1,-1):
		var a: Dictionary = specks[i]
		a.life -= dt
		if a.life <= 0 or (a.has("acid_drop") and s.world.solid(a.p)) or (a.has("smoke") and (s.stain<=0. or s.swimming or s.washing or s.world.solid(a.p))):
			specks.remove_at(i)
		elif a.has("dust"):
			a.p += a.v*dt
			a.v *= exp(-4.5*dt)
			a.v.y += .85*dt
		elif a.has("spin"):
			_fragment_flight(a,dt)
		else:
			a.p += a.v*dt
			if a.has("pollen"):
				a.v *= exp(-4.*dt)
			elif a.has("smoke"):
				a.v.y += dt*6.
			else:
				a.v.y -= dt*(14 if a.has("acid_drop") else (20 if a.shard or a.has("rinse") else 4))
	for i in range(flashes.size()-1,-1,-1):
		var a: Dictionary = flashes[i]
		a.u += dt*a.speed
		if a.u>=1:
			flashes.remove_at(i)
	if dt>0:
		if s.boost>0 or s.thrust:
			trail.append(s.pos - Vector2(s.facing*.5,0.16))
		elif trail.size()>0:
			trail.remove_at(0)
		if trail.size()>10:
			trail.remove_at(0)
	queue_redraw()

# Short-lived forks jitter at a fixed rate independent of the frame rate.
func bolt(a: Vector2, b: Vector2, strength: float, seed_value: int, branches := true) -> void:
	var total := a.distance_to(b)
	if total < 3.0:
		return
	var count := clampi(ceili(total/13),3,38)
	var along := a.direction_to(b)
	var normal := along.orthogonal()
	var path := PackedVector2Array([a])
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var glow_width := 13.0*strength
	var amplitude := minf(11,total*.09)*strength
	for i in range(1,count):
		var u := float(i)/count
		var remaining := total*(1.-u)
		var jitter := minf(amplitude,remaining*.36)
		var point := a.lerp(b,u)+normal*random.randf_range(-jitter,jitter)
		path.append(point)
		if branches and i%5==2 and remaining>18.:
			var sprig := along*random.randf_range(14,39)+normal*random.randf_range(-40,40)
			var origin := center+(point-CENTER)*FLIP/SCALE
			var length := s.world.reach(origin,sprig.normalized()*FLIP,minf(sprig.length(),remaining*.8)/SCALE)
			var tip := point+sprig.normalized()*length*SCALE
			bolt(point,tip,.45,seed_value+i,false)
	path.append(b)
	stroke(path,Color("7134fc78"),glow_width*1.65)
	stroke(path,Color("009affca"),glow_width*.88)
	stroke(path,Color("4fffff"),glow_width*.42)
	stroke(path,Color.WHITE,maxf(.92,strength*2.7))

func electric_arc() -> void:
	var muzzle := s.pos+s.aim*Rush.TIP
	if (s.endpoint-muzzle).dot(s.aim)<0. or not s.world.clear_path(s.pos,muzzle):
		muzzle = s.endpoint
	var start := screen(muzzle)
	var end := screen(s.endpoint)
	var phase := floori(s.time*31.0)
	var intensity := .77+.23*sin(s.time*56)
	halo(start,34*intensity,Color("20faffb8"))
	sparkle(start,12*intensity,Color.WHITE)
	bolt(start,end,s.charge,phase)
	if s.fork_time>0.0:
		bolt(end,screen(s.fork),.8,phase+53)
	halo(end,44*intensity,Color("0ab6ffde"))
	sparkle(end,15+4*sin(phase),Color("aeffff"))
	sparkle(end,8,Color.WHITE)
	for j in 8:
		var u := fposmod(s.time*4.6+.175*j,1.0)
		var n := Vector2.from_angle(2.4*j+s.time*3)
		segment(end+n*(8+u*19),end+n*(11+u*28),Color(MINT,1-u),2.6)

func _bead(p: Vector2, size: float, tint: Color) -> void:
	disc(p,size,tint.lightened(.54))
	disc(p,size*.86,tint)
	disc(p-Vector2(.23,.44)*size,size*.26,Color(Color.WHITE,tint.a))

func _electric_arc(e: Dictionary) -> void:
	var start := screen(e.p)
	var end := screen(e.beam_end)
	var axis := start.direction_to(end)
	var tint: Color = Rush.Blobs.COLORS.electric
	if e.flash<=0.:
		var locked: bool = e.charge*Rush.Blobs.WINDUP>=Rush.Blobs.WINDUP-Rush.Blobs.LOCK
		var length := start.distance_to(end)
		var cursor := 12.
		while cursor<length:
			segment(start+cursor*axis,start+minf(cursor+6.,length)*axis,Color(tint,1. if locked else .55),2. if locked else 1.)
			cursor += 10.
		return
	var alpha: float = e.flash/Rush.Blobs.FLASH_TIME
	var path := PackedVector2Array([start])
	var steps := maxi(2,ceili(start.distance_to(end)/14.))
	for i in range(1,steps):
		var jitter := sin(i*32.1+s.time*110.)*6.
		path.append(start.lerp(end,float(i)/steps)+axis.orthogonal()*jitter)
	path.append(end)
	stroke(path,Color(tint,alpha*.3),13.)
	stroke(path,Color(tint,alpha),6.)
	stroke(path,Color(Color.WHITE,alpha),2.4)
	sparkle(end,10.*alpha,Color.WHITE)

func _shell(p: Vector2, size: float) -> void:
	halo(p,23.*size,Color("53fff29a"))
	var shell := PackedVector2Array()
	for i in 24:
		var v := Vector2.from_angle(i*TAU/24.)
		shell.append(p+Vector2(v.x*(10.+1.8*v.y),13.*v.y)*size)
	fill_shape(shell,Color("fff4cc"))
	shell.append(shell[0])
	stroke(shell,Color("42dcc6"),1.6*size)
	for spot in [Vector2(-4,4),Vector2(4,6),Vector2(3,-4)]:
		disc(p+spot*size,2.4*size,Color("36425a"))
	disc(p+Vector2(-3,-6)*size,2.7*size,Color.WHITE)

func _spider(p: Vector2, e: Dictionary) -> void:
	var up: Vector2 = e.normal*FLIP
	if up==Vector2.ZERO:
		up = Vector2.UP
	var right := -up.orthogonal()
	var ink := Color("0d0918")
	var rim := Color("ad9dda", .2)
	var centre := p-up*3.*float(e.charge)
	var airborne: bool = e.normal==Vector2.ZERO
	# Two alternating sets of four jointed legs. Feet follow the wall.
	for side: float in [-1.,1.]:
		for i in 4:
			var gait := sin(float(e.stride)+PI*i)*side
			var knee := centre+right*side*(7.+i*3.2)+up*(10.-i*3.+gait*2.)
			var foot := p+right*side*(9.+i*4.2+gait*2.)-up*(11.-maxf(gait,0.)*4.)
			if airborne:
				foot += up*(i*4.-3.)
			for width in [4.,2.5]:
				var c := rim if width==4. else ink
				segment(centre,knee,c,width)
				segment(knee,foot,c,width)
	# Pointed tufts break the outline even at the smallest zoom.
	for i in 17:
		var angle := PI*(i-2)/12.
		var tuft := up*sin(angle)+right*cos(angle)
		var base := centre+tuft*8.
		var tip := centre+tuft*(12.+float(i%3))+right*signf(cos(angle))*2.
		fill_shape([base-tuft.orthogonal()*3.,tip,base+tuft.orthogonal()*3.],rim)
		fill_shape([base-tuft.orthogonal()*2.5,tip-tuft,base+tuft.orthogonal()*2.5],ink)
	disc(centre,11.,ink)
	disc(centre+up*3.,7.,Color("21162e"))
	var eyes := Color("ea0715").lerp(Color("ff2222"),e.charge)
	for side: float in [-1.,1.]:
		var eye := centre+right*side*4.
		segment(eye-up*5.,eye-up*8.-right*side,Color("ffecca"),2.)
		if e.charge>0.:
			halo(eye,15.*e.charge,Color.RED)
		disc(eye,3.55+.4*e.charge,eyes)
		disc(eye+right*side*5.6,1.35,eyes)

func _blink_warning(e: Dictionary) -> void:
	var portal := screen(s.pos+e.blink_offset)
	var u: float = e.charge
	var pink := Color("ff69be",minf(1.,u*3.))
	halo(portal,36.,Color(pink,.45*u))
	for i in 3:
		var a: float = s.time*9.+i*TAU/3.
		stroke_arc(portal,30.-9.*u,a,a+1.6,12,pink,2.)
		sparkle(portal+Vector2.from_angle(a)*(30.-9.*u),4.,pink)
	# Drive the fragments from the charge so a cancelled jump leaves no residue.
	if u<.27:
		return
	var origin := screen(e.p)
	for i in 32:
		var age := clampf((u-.27-.42*float(i%11)/10.)/.31,0.,1.)
		var size := sin(PI*age)*(2.+i%3)
		if size<.1:
			continue
		var dir := Vector2.from_angle(i*2.4+age*.48)
		var p := origin+dir*(18.+age*(18.+i%5*4.))
		var c := Color("ff73c9") if i%3 else Color("fff3fa")
		var v := dir.rotated(age*4.)*size
		var w := v.orthogonal()*.7
		fill_shape([p-v,p+w,p+v,p-w],c)

func _acid_bead(p: Vector2, velocity: Vector2, alpha: float) -> void:
	var tail := velocity*FLIP
	var c := Color(Rush.Blobs.COLORS.green,alpha)
	halo(p,24,Color(c,.6*alpha))
	_bead(p-tail*3.,3.,c)
	_bead(p-tail*1.8,5.,c)
	_bead(p,9.,c)

func _bomber_health_bar(b: Rush.Hazard.Bomber) -> void:
	if b.hp<=0 or b.bar_left<=0.:
		return
	var at := screen(b.center+Vector2(0.,.84-.5*b.depth())).round()
	_health_ticks(at,b.MAX_HP,b.hp+b.heal/b.HEAL_TIME,smoothstep(0.,.24,b.bar_left),b.hp)

func _frog_health_bar(f: Rush.Hazard.Frog) -> void:
	if f.bar_left<=0. or f.cover>=1.:
		return
	var alpha := smoothstep(0.,.24,f.bar_left)*(1.-smoothstep(.72,1.,f.buried()))
	var at := screen(f.center+Vector2(0,.84-.28*f.buried())).round()
	_health_ticks(at,int(f.MAX_HEALTH),f.health,alpha)

const HEALTH_PINK := Color("ff519e")
const HEALTH_GREEN := Color("42ef81")

func _tick_fill(start: Vector2,end: Vector2,tint: Color) -> void:
	segment(start,end,tint,6.)
	segment(start-Vector2(0,2),end-Vector2(0,2),tint.lightened(.45),1.)

# Only the growing part of the current point pulses. A fractional point
# retained after an interrupted heal stays pink when healing resumes.
func _health_ticks(at: Vector2,capacity: int,health: float,alpha:=1.,before_heal:=INF) -> void:
	if health<=0. or alpha<=0.:
		return
	var left := at.round()-Vector2(6*capacity-1,0)
	segment(left-Vector2(2,0),left+Vector2(12*capacity,0),Color(Color("180d24"),alpha),10.)
	var solid := minf(health,maxf(floorf(health),before_heal))
	for i in capacity:
		var start := left+Vector2(12*i,0)
		segment(start,start+Vector2(10,0),Color(Color("54324a"),alpha),6.)
		var filled := clampf(health-i,0.,1.)
		var pink := clampf(solid-i,0.,1.)
		var split := start+Vector2(10.*pink,0.)
		if pink>0.:
			_tick_fill(start,split,Color(HEALTH_PINK,alpha))
		if filled>pink:
			var pulse := .24+.24*sin(s.time*TAU*2.)
			_tick_fill(split,start+Vector2(10.*filled,0.),Color(HEALTH_GREEN.lerp(Color.WHITE,pulse),alpha))

func _enemy_health_bar(at: Vector2,stats: Dictionary,capacity: int) -> void:
	if stats.wounds>0.:
		_health_ticks(at,capacity,capacity-Regen.remaining_damage(stats),1.,capacity-stats.wounds)

# Shell, mandibles, cut wing membranes and legs fly off on separate arcs.
const BEETLE_PARTS := [
	Rect2(87,12,658,305), Rect2(162,378,436,278), Rect2(957,337,420,337),
	Rect2(90,680,657,334), Rect2(957,337,420,337), Rect2(162,378,436,278),
	Rect2(90,680,657,334), Rect2(957,337,420,337)]
func _beetle_parts(b: Rush.Hazard.Beetle) -> void:
	var t := b.acid_age
	if t>.77:
		return
	for i in BEETLE_PARTS.size():
		var side := 1. if i%2==0 else -1.
		var speed := Vector2(side*(1.3+fposmod(i*1.41,3.)),3.1+fposmod(i*2.7,3.7))
		var pt := b.center+speed*t-Vector2(0.,10.*t*t)
		if not s.world.clear_path(b.center,pt):
			continue
		var size := Vector2(BEETLE_PARTS[i].size)*.059
		var fade := 1.-smoothstep(.38,.77,t)
		draw_set_transform(screen(pt),side*t*(7.+i))
		draw_texture_rect_region(preload("res://arcade/cast/gemmivoro.png"),Rect2(-size*.5,size),BEETLE_PARTS[i],Color(1.,1.,1.,fade))
	draw_set_transform(Vector2.ZERO)

func _beetle_acid(b: Rush.Hazard.Beetle) -> void:
	if b.acid_age>=b.ACID_LIFE or not Rect2(-140,-140,1560,1000).has_point(screen(b.center)):
		return
	var t := b.acid_age
	var fade := 1.-smoothstep(b.ACID_LIFE-.6,b.ACID_LIFE,t)
	var radius := b.acid_radius()
	for i in 92:
		var angle := i*2.39996+.16*sin(2.*t+i*3.1)
		var u := sqrt(fposmod(.41421356*i+.15,1.))*(.92+.08*sin(4.*t+i))
		var pt := b.center+Vector2.from_angle(angle)*radius*u
		if not s.world.clear_path(b.center,pt):
			continue
		var dot := screen(pt)
		if i%2==0:
			halo(dot,(37.+9.*sin(i+t*3.))*minf(radius,1.),Color(.47,.98,.06,.39*fade))
		if i%3==1:
			continue
		var size := 1.45+.84*sin(i+t*6.)
		disc(dot,size,Color(.86,1.,.26,.85*fade))
		if i%5==0:
			draw_arc(dot,size+2.,0.,TAU,12,Color(.76,1.,.19,.7*fade),1.,true)

func _moth(m: Rush.Hazard.Moth) -> void:
	var at := screen(m.center)
	if not Rect2(-270,-100,1820,920).has_point(at):
		return
	if m.cloud<m.LIFE:
		var alpha := 1.-smoothstep(m.LIFE-.6,m.LIFE,m.cloud)
		for i in 84:
			var u := fposmod(.618*i+m.cloud*.18,1.)
			var offset := Vector2(m.wind*m.width*u,sin(i*2.7+m.cloud*3.)*m.HEIGHT*(.45+.53*sin(u*PI)))
			var pt := m.source+offset
			if not s.world.clear_path(m.source,pt):
				continue
			var dot := screen(pt)
			if i%3==0:
				halo(dot,25.+8.*sin(i+m.cloud*4.),Color(.67,1.,.04,.24*alpha))
			disc(dot,1.35+.8*sin(i+6.*m.cloud),Color(.89,1.,.25,.84*alpha))
	if m.dead:
		return
	var charging := m.phase==m.Phase.CHARGE_UP
	var charge := smoothstep(0.,m.CHARGE,m.age) if charging else 0.
	var flap := .5+.5*sin(m.wing_phase)
	var opening := 1.
	if m.phase==m.Phase.REST:
		opening = 0.
	elif charging:
		opening = smoothstep(0.,.15,m.age)
	elif m.phase==m.Phase.RETURN:
		opening = smoothstep(0.,.2,m.duration-m.age)
	var spread := lerpf(.25,.42+.58*flap,opening)
	var lean := m.angle
	var tex := Icons.texture("moth_wings")
	var half := tex.get_size()*Vector2(.5,1.)
	halo(at,33.+charge*22.,Color(.72,1.,.18,.24+.35*charge))
	if opening>0.:
		for side: float in [-1.,1.]:
			draw_set_transform(at,lean+side*(.4-spread*.48),Vector2(spread,1.))
			draw_texture_rect_region(tex,Rect2(minf(0.,side*42.),-47,42,78),Rect2(maxf(0.,side)*half.x,0,half.x,half.y),Color(1,1,1,opening))
	draw_set_transform(at,lean)
	draw_texture_rect(preload("res://arcade/cast/soffialia_body.svg"),Rect2(-18,-28,36,48),false)
	if opening<1.:
		for side: float in [-1.,1.]:
			var hinge := at+Vector2(side*2.,-10.).rotated(lean)
			var tilt := deg_to_rad(17. if side<0. else -14.)-side*opening*1.15
			var size := Vector2(.91,.96) if side<0. else Vector2(.87,1.02)
			draw_set_transform(hinge,lean+tilt,size)
			draw_texture_rect(preload("res://arcade/cast/soffialia_leaf.svg"),Rect2(-16,-1,32,48),false,Color(1,1,1,1.-opening))
	draw_set_transform(Vector2.ZERO)
	if charging:
		for i in 13:
			var u := fposmod(i*.61+m.age*1.7,1.)
			disc(at+Vector2(m.side*(9.+u*24.),sin(i*4.)*14.-u*14.),1.8,Color(.9,1.,.18,charge))
	_enemy_health_bar(at-Vector2(0,48),m.body,m.HEARTS)

func _blob_details() -> void:
	for h in s.blobs.fading_beads:
		_acid_bead(screen(h.p),h.v,smoothstep(0.,Rush.Blobs.BEAD_FADE,h.remaining))
	for h: Dictionary in s.blobs.hazards:
		var p := screen(h.p)
		var c: Color = Rush.Blobs.COLORS[h.kind]
		if h.kind=="green":
			_acid_bead(p,h.v,1.)
		else:
			var u := clampf(h.life,0.,1.)
			var r := Rush.Blobs.MIST_RADIUS*SCALE
			for i in 3:
				var a: float = i*TAU/3.+s.time*1.7+h.p.x
				var offset := Vector2.from_angle(a)*r*.35
				halo(p+offset,r,Color(c,.52*u))
				disc(p+offset*1.5,2.*u,Color("ffbaff",u))
	if not s.thief.cargo.is_empty():
		var prize := screen(s.thief.at)
		var cargo := s.thief.cargo
		if cargo.has("cards"):
			_rescue_bubble(prize,0.,Rush.pack_icon(cargo.cards.size()))
		elif cargo.has("gadget"):
			_rescue_bubble(prize,0.,cargo.gadget)
		elif cargo.has("ingredient"):
			_rescue_bubble(prize,0.,cargo.ingredient,cargo.amount)
		elif cargo.has("color"):
			_sample(prize,cargo.color,14.,cargo.amount)
		else:
			stroke_arc(prize,16.,0.,TAU,24,MINT,1.6)
		if s.thief.dropped:
			stroke_arc(prize,21.+2.*sin(s.time*6.),0.,TAU,32,HONEY,2.)
	for e: Dictionary in s.enemies:
		if e.kind=="thief":
			if e.charge>0.:
				_blink_warning(e)
			_enemy_health_bar(screen(e.p)-Vector2(0,37),e,3)
			if not s.thief.cargo.is_empty():
				continue
		if e.kind=="electric" and (e.charge>0. or e.flash>0.):
			_electric_arc(e)
		if e.kind=="egg":
			var at := screen(e.p)
			if not Rect2(-50,-50,1380,820).has_point(at):
				continue
			if e.has("stage") and e.stage!="egg":
				_spider(at,e)
			else:
				_shell(at,e.birth.size if e.has("birth") else 1.)
				if not e.gem.is_empty():
					jewel(at+Vector2(7,6),5.,s.time,e.gem)
			continue
		if e.gem.is_empty():
			continue
		var p := screen(e.p)
		if p.x< -80 or p.x>1360 or p.y< -80 or p.y>800:
			continue
		var t: float = s.time+e.phase
		var half := Rush.Blobs.half_size(e)
		var size: float = e.birth.size if e.has("birth") else Rush.Blobs.SIZES[e.generation]
		p.y += e.charge*half.y*SCALE*(-.24 if e.get("role")=="jump" else .32)
		var gem := p+Vector2(sin(t*3.)*1.5,cos(t*4.)*2.)*size
		jewel(gem,(11.8+1.6*e.charge)*size,t*2.,e.gem)
		var blink := pow(maxf(0.,cos(t*3.)),14.)
		if blink>.02:
			sparkle(gem+Vector2(-6,-5)*size,6.*blink*size,Color.WHITE)

func _sample(p: Vector2, color: int, r: float, amount := Rush.FULL_VIAL) -> void:
	if r<1.:
		return
	var c: Color = Rush.GAS_TINT[color]
	var level := clampf(float(amount)/Rush.FULL_VIAL,0.,1.)
	halo(p,r*1.72,Color(c,.13+.24*level))
	disc(p,r+1.,Color("082439"))
	disc(p,r,Color("214362"))
	disc(p+Vector2(0.,-.12*r),r*.82,Color("112540"))
	# Clip a rippling surface to the curved inner wall of the glass.
	var inner := r*.87
	if level>0.:
		var y := (1.-2.*level)*inner
		var wave := minf(1.3,inner*minf(level,1.-level))
		var last_top := Vector2.ZERO
		var last_bottom := Vector2.ZERO
		for i in 25:
			var x := inner*(i/12.-1.)
			var depth := sqrt(maxf(0.,inner*inner-x*x))
			var surface := y+wave*sin(s.time*3.8+x*.24+p.x*.012)
			var top := p+Vector2(x,clampf(surface,-depth,depth))
			var bottom := p+Vector2(x,depth)
			if i>0 and (last_top!=last_bottom or top!=bottom):
				fill_shape([last_top,top,bottom,last_bottom],c)
				var mid := top.lerp(bottom,.42)
				var prev_mid := last_top.lerp(last_bottom,.42)
				fill_shape([prev_mid,mid,bottom,last_bottom],Color(c.darkened(.48),.59))
				segment(last_top,top,c.lightened(.7),1.25)
			last_top = top
			last_bottom = bottom
		for i in 4:
			var pos_x := sin(i*4.+s.time)*inner*.55
			var pos_y := inner*(.85-fmod(i*.43+s.time*.62,1.7))
			if pos_y>y+wave+1. and Vector2(pos_x,pos_y).length()<inner-1.6:
				disc(p+Vector2(pos_x,pos_y),r*.075,Color("f3ffffbb"))
	stroke_arc(p,r,0.,TAU,40,Color("cdfaff"),1.45)
	stroke_arc(p,r*.77,3.8,4.52,10,Color.WHITE,2.4)
	stroke_arc(p,r*.83,.32,1.25,10,Color("89e9ffbf"),1.4)
	disc(p+Vector2(-.76,-.17)*r,r*.087,Color.WHITE)
	if amount==Rush.FULL_VIAL and r>12.:
		sparkle(p+Vector2(.74,-.74)*r,5.+sin(4.*s.time),Color.WHITE)

func _fill_label(p: Vector2, amount: int, color: int) -> void:
	var face := ThemeDB.fallback_font
	var text := "%d%%"%amount
	var origin := (p-Vector2(face.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x*.5,-4)).round()
	draw_string_outline(face,origin,text,HORIZONTAL_ALIGNMENT_LEFT,-1,14,5,Color("071124"))
	draw_string(face,origin,text,HORIZONTAL_ALIGNMENT_LEFT,-1,14,Rush.GAS_TINT[color].lightened(.6))

func _draw_intake() -> void:
	var flow := s.intake
	var tint: Color = Rush.GAS_TINT[flow.color] if flow.collecting else MINT
	if flow.blocked:
		tint = Color("ffa28b")
	var axis := s.aim*FLIP
	var side := axis.orthogonal()
	var origin := screen(s.pos)
	var reach := s.vacuum_reach()
	var width := s.vacuum_angle()
	var prev := origin
	# Clip the aiming fan to the exposed faces of the cave.
	for i in 17:
		var dir := s.aim.rotated(width*(i/16.-.5))
		var limit := s.world.reach(s.pos,dir,reach)
		var point := origin+dir*FLIP*limit*SCALE
		if i>0:
			if flow.held:
				fill_shape([origin,prev,point],Color(tint,.08))
			if i%2 and point.distance_to(prev)<22.:
				segment(prev,point,Color(tint,.74),2.)
		if i==0 or i==16:
			for j in range(5,10,2):
				if limit*j/10.>.82:
					segment(origin.lerp(point,j/10.),origin.lerp(point,(j+1)/10.),Color(tint,.6),1.6)
		prev = point
	if not flow.held or flow.blocked or flow.sealed:
		return
	var mouth := origin+axis*minf(1.,s.world.reach(s.pos,s.aim,reach))*SCALE
	var end := screen(flow.target) if flow.collecting else origin+axis*s.world.reach(s.pos,s.aim,reach)*SCALE
	var speed := 2.25 if flow.collecting else 1.75
	var t := s.time*speed
	# Helical filaments narrow as they enter the turbine.
	for lane in 3:
		var phase := lane*TAU/3.-t*TAU
		var point := mouth
		for i in 16:
			var u := (i+1)/16.
			var turn := phase+u*7.4
			var width_px := 5.+u*17.
			var next := mouth.lerp(end,u)+side*width_px*sin(turn)+axis*4.*cos(turn)
			var alpha := (.55+.25*cos(turn))*(1.-u*.84)*(.92 if flow.collecting else .45)
			segment(point,next,Color(tint.lightened(.5),alpha),1.6+u*2.)
			point = next
	for i in 24:
		var u := 1.-fposmod(t+i*.618,1.)
		var p := mouth.lerp(end,u)+side*sin(8.*u+i*1.83-t*4.)*(5.+u*22.)
		var size := (1.3+i%3)*sin(PI*u)
		if flow.collecting:
			halo(p,11.+12.*u,Color(tint,.26))
		disc(p,size,Color(tint.lightened(.5),.85))
	if not flow.collecting:
		return
	halo(mouth,22.,Color(tint,.6))

func _capsules() -> void:
	for i in s.gas_cargo.size():
		var vial := s.gas_cargo[i]
		var at := screen(s.thief.gas_position(s,i))
		var level := roundi(lerpf(vial.get("previous",0),vial.amount,smoothstep(0.,Rush.Intake.PULSE,s.time-vial.get("filled_at",-1.))))
		_sample(at,vial.color,15.*bubble_scale,level)
		if bubble_scale>.9:
			_fill_label(at-Vector2(0,26),vial.amount,vial.color)
	for ball in s.flights:
		if ball.mode==Rush.OVERLOAD:
			var at := screen(ball.p)
			halo(at,29.,Color(MINT,.6))
			draw_texture_rect(Icons.texture(Rush.MODE_ICONS[ball.mode]),Rect2(at-Vector2(15,15),Vector2(30,30)),false)
		elif ball.mode==Rush.NORMAL:
			orb(screen(ball.p),12,.5)
		else:
			_sample(screen(ball.p),ball.mode-Rush.GAS+1,11.)
	if s.winding<=0.:
		return
	var ghost := Rush.Throw.launch(s.world,s.pos,s.aim,s.winding,s.mode)
	var tint: Color = HONEY if s.mode==Rush.NORMAL else MINT
	if Rush.is_gas_bomb(s.mode):
		tint = Rush.GAS_TINT[s.mode-Rush.GAS+1]
	for i in 210:
		var settled := Rush.Throw.step(s.world,ghost,1./60.)
		if settled:
			stroke_arc(screen(ghost.p),10,0.,TAU,24,tint,2.)
			break
		if i%4==0:
			disc(screen(ghost.p),3.7,Color("0c1a39da"))
			disc(screen(ghost.p),2.45,tint.lightened(.32))
	var bar := screen(s.pos)-Vector2(0,60)
	segment(bar-Vector2(36,0),bar+Vector2(36,0),Color("0b1934"),11.)
	segment(bar-Vector2(34,0),bar+Vector2(-34+68*s.winding,0),tint,6.)

func _rescue_bubble(center: Vector2, phase: float, item := "", amount := 0) -> void:
	var radius := 17.+.7*sin(s.time*4.+phase)
	draw_set_transform(center,0.,Vector2.ONE*bubble_scale)
	halo(Vector2.ZERO,27,Color("65e9ff3a"))
	disc(Vector2.ZERO,radius,Color("48cdf532"))
	stroke_arc(Vector2.ZERO,radius,0.,TAU,32,Color("9ef8fff2"),1.4)
	stroke_arc(Vector2.ZERO,radius-2.,.43,1.93,16,Color("cba2ffaa"),2.)
	stroke_arc(Vector2.ZERO,radius-3.,3.7,4.35,12,Color.WHITE,2.4)
	disc(Vector2(2,-13),1.6,Color.WHITE)
	if item:
		var icon := item if item.begins_with(Rush.PACK_ICON) or Rush.INGREDIENTS.has(item) else Rush.Belt.pickup_icon(item)
		draw_texture_rect(Icons.texture(icon),Rect2(-11,-11,22,22),false)
	if amount>0:
		var font := ThemeDB.fallback_font
		var text := str(amount)
		var width := ceilf(font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x)
		var badge := Vector2(14.,-14.)
		var span := maxf(0.,width-9.)
		for border in [1.,0.]:
			var color := MINT if border else Color("07172b")
			disc(badge,8.+border,color)
			if span>0.:
				draw_rect(Rect2(badge.x,badge.y-8.-border,span,16.+2.*border),color)
				disc(badge+Vector2(span,0.),8.+border,color)
		draw_string(font,badge+Vector2(roundf((span-width)*.5),4.),text,HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color.WHITE)
	draw_set_transform(Vector2.ZERO,0.)

func _draw_heart_bonus() -> void:
	var bonus := s.heart_bonus
	if bonus.is_empty():
		return
	var p := screen(bonus.p)
	if not Rect2(-48,-48,1376,816).has_point(p):
		return
	var beat := pow(maxf(0.,sin(s.time*5.)),4.)
	var size := 34.+3.*beat
	if bonus.has("floor_y"):
		draw_set_transform(screen(Vector2(bonus.p.x,bonus.floor_y)),0.,Vector2(1.,.18))
		disc(Vector2.ZERO,13.,Color("160e3388"))
		draw_set_transform(Vector2.ZERO)
	halo(p,42.+8.*beat,Color("ff345699"))
	draw_texture_rect(HeartBonus,Rect2(p-Vector2.ONE*size*.5,Vector2.ONE*size),false)
	sparkle(p+Vector2(13,-11),3.+4.*beat,Color("fff4b7"))

var bolt_rng := RandomNumberGenerator.new()

func _seed_ring(center_world: Vector2,radius: float,alpha: float,sonic := false) -> void:
	var prev := Vector2.INF
	for n in 49:
		var edge := center_world+Vector2.from_angle(TAU*n/48.)*radius
		if not s.world.clear_path(center_world,edge):
			prev = Vector2.INF
			continue
		var point := screen(edge)
		if prev.is_finite():
			if sonic:
				segment(prev,point,Color(1.,.31,.025,.27*alpha),6.)
			segment(prev,point,Color(1.,.88,.18,alpha),1.8 if sonic else 1.25)
		prev = point

func _bat_effects(b: Rush.Hazard.Colony.Bat) -> void:
	# Follow the curve actually flown, including tight turns near the roof.
	if b.trail.size()>2:
		var tip := screen(b.p)
		for i in range(b.trail.size()-1,-1,-1):
			var weight := float(i+1)/8.
			var tail := screen(b.trail[i])
			draw_line(tip,tail,Color(.26,.65,1.,.28*weight),3.*weight,true)
			tip = tail
	if b.phase==Rush.Hazard.Colony.Phase.AIM:
		var charge := smoothstep(0.,Rush.Hazard.Colony.WINDUP,b.age)
		halo(screen(b.p),.48*SCALE,Color(.25,.68,1.,charge*.42))
	if b.flash<=0.:
		return
	var power := smoothstep(0.,.21,b.flash)
	var center_px := screen(b.p)
	halo(center_px,1.06*SCALE,Color(1.,.76,.04,.48*power))
	bolt_rng.seed = hash(Vector2i(floori(s.time*41.),floori(b.seed*71.)))
	for i in 7:
		var angle := TAU*(i+bolt_rng.randf_range(-.42,.42))/7.
		var dir := Vector2.from_angle(angle)
		var length := bolt_rng.randf_range(.43,.92)
		if i==0:
			dir = b.p.direction_to(s.pos)
			length = minf(1.,b.p.distance_to(s.pos))
		length = s.world.reach(b.p,dir,length)
		if length<.23:
			continue
		var path := PackedVector2Array()
		for j in 6:
			var u := float(j)/5.
			var bend := sin(u*PI)*bolt_rng.randf_range(-.14,.14)
			path.append(screen(b.p+dir*lerpf(.16,length,u)+dir.orthogonal()*bend))
		_seed_bolt(path,bolt_rng.randf_range(.6,1.3),power)
		if i%2==0:
			_seed_bolt(PackedVector2Array([path[2],path[3]+dir*4.,path[4]+dir.orthogonal()*8.]),.43,power)

func _seed_burst(h: Rush.Hazard) -> void:
	var p := h.seedling
	var strength := smoothstep(0.,.065,p.flash)
	var center_world := h.origin+p.CENTER
	for i in 2:
		var u := (p.RIPPLE_TIME-p.ripple-.1*i)/.32
		if u>=0. and u<1.:
			var radius := p.REACH*(1.-(.56+.18*i)*pow(1.-u,2.))
			_seed_ring(center_world,radius,.52*(1.-smoothstep(.06,1.,u)))
	if p.flash<=0.:
		return
	# Use a private clocked sequence so redraws never affect gameplay or other effects.
	bolt_rng.seed = hash(Vector2i(floori(s.time*46.),h.support.x))
	halo(screen(center_world),p.REACH*SCALE,Color(1.,.74,.06,.36*strength))
	var count := bolt_rng.randi_range(13,20)
	var offset := bolt_rng.randi_range(0,2)
	for i in count:
		var dir := Vector2.from_angle(TAU*(i+bolt_rng.randf_range(-.45,.45))/count)
		var rank := (i+offset)%3
		var length := p.REACH*bolt_rng.randf_range(.35,.52)
		if rank==1:
			length = p.REACH*bolt_rng.randf_range(.55,.88)
		elif rank==2:
			length = p.REACH*bolt_rng.randf_range(.91,1.)
		var limit := s.world.reach(center_world,dir,length)
		if limit<.32:
			continue
		var path := PackedVector2Array()
		var steps := bolt_rng.randi_range(3,5)+rank
		for j in steps+1:
			var u := float(j)/steps
			var d := lerpf(.28,limit,u)
			var bend := bolt_rng.randf_range(-.14,.14)*limit*sin(PI*u)
			var point := center_world+dir*d+dir.orthogonal()*bend
			if s.world.solid(point):
				break
			path.append(screen(point))
		if path.size()<2:
			continue
		var width := bolt_rng.randf_range(.32,.68) if rank==0 else bolt_rng.randf_range(.65,1.95)
		_seed_bolt(path,width,strength)
		if path.size()>4 and bolt_rng.randf()<.44:
			var branch := PackedVector2Array([path[2],path[3]+dir.orthogonal()*5.,path[4]+dir.orthogonal()*9.])
			_seed_bolt(branch,width*.43,strength)

# Share both edges at each bend. All three layers converge on the same tip.
func _seed_bolt(path: PackedVector2Array,width: float,strength: float) -> void:
	var last := path.size()-1
	var edges := PackedVector2Array()
	var normal := path[0].direction_to(path[1]).orthogonal()
	edges.append(normal*width)
	for i in range(1,last):
		var next := path[i].direction_to(path[i+1]).orthogonal()
		var join := (normal+next).normalized()
		var taper := pow(1.-float(i)/last,1.18)
		edges.append(join*width*taper/maxf(.64,join.dot(next)))
		normal = next
	_seed_ribbon(path,edges,3.8,Color(1.,.59,.01,.46*strength))
	_seed_ribbon(path,edges,2.1,Color(1.,.94,.09,strength))
	_seed_ribbon(path,edges,.84,Color(1.,1.,.89,strength))

func _seed_ribbon(path: PackedVector2Array,edges: PackedVector2Array,radius: float,tint: Color) -> void:
	var left := path[0]+edges[0]*radius
	var right := path[0]-edges[0]*radius
	for i in range(1,edges.size()):
		var offset := edges[i]*radius
		draw_primitive([left,path[i]+offset,path[i]-offset,right],[tint],[])
		left = path[i]+offset
		right = path[i]-offset
	draw_primitive([left,path[-1],right],[tint],[])

func _agave_lure(h: Rush.Hazard) -> void:
	var spin := s.time*3.+h.origin.x
	var lift := h.stem_lift()
	var root := screen(h.origin+Vector2(0.,.23))
	var tip := _static_gem_position(screen(h.origin+Rush.Hazard.BAIT),spin)
	if lift>0.:
		var side := -h.spit_side
		var wave := s.time*19.
		tip += Vector2(side*(.21+.31*sin(wave)),-1.23+.085*cos(wave))*SCALE*lift
		var last := root
		for i in range(1,27):
			var u := i/26.
			var bow := sin(PI*u)*(.61+.23*sin(8.*u-wave))
			var point := root.lerp(tip,u)+Vector2(side*bow*SCALE*lift,0.)
			var width := lerpf(.8,4.7-2.*u,lift)
			segment(last,point,Color("98ba43"),width)
			disc(point,width*.5,Color("98ba43"))
			segment(last,point,Color("efff92"),width*.38)
			last = point
		if h.phase==Rush.Hazard.Phase.ACTIVE and h.draining:
			var source := screen(s.pos+h.struggle()+Vector2(0.,.24))
			for i in 7:
				var u := fmod(h.age*3.1+i/7.,1.)
				var trail := source.lerp(tip,u)
				trail.x += sin(PI*u)*sin(6.*u+wave+i)*13.
				var pulse := sin(PI*u)*lift
				halo(trail,10.,Color(.16,1.,.88,.75*pulse))
				disc(trail,2.*pulse,Color(.8,1.,1.,pulse))
	else:
		segment(root,tip,Color("adc95188"),.8)
	jewel(tip,12.,spin,"gold")

func _static_gem_position(p: Vector2, spin: float) -> Vector2:
	return p+Vector2(0.,3.*sin(spin))

func _hover_glint(p: Vector2, phase: float) -> void:
	var glint := pow(maxf(0.,cos(s.time*3.1+phase)),12.)
	if glint>.05:
		sparkle(p+Vector2(-6,-6),6.*glint,Color(.82,1.,1.,glint))

func _draw_pack(cell: Vector2i) -> void:
	var origin := Vector2(cell)+Vector2(.5,.5)
	var accent: Color = Rush.CardOpening.COLORS[s.world.sticker_packs[cell]-1]
	if s.pack_drops.has(cell):
		var pack_at := screen(s.pack_position(cell))
		var age: float = s.pack_drops[cell].get("age",0.)
		if age<.48:
			var u := age/.48
			for i in 7:
				var ray := Vector2.from_angle(i*TAU/7.+.22)
				var at := screen(origin)+ray*(18.+(48.+9.*(i%3))*ease(u,.4))
				sparkle(at,8.-5.*u,Color(.9,.95,1.,1.-u))
		for i in 8:
			var t := fposmod(age*(.67+.09*(i%3))+i*.38197,1.)
			var at := pack_at+Vector2((24.+8.*sin(t*PI+i))*(-1 if i%2 else 1),32.-76.*t)
			if t<.01 or t>.99:
				continue
			var pulse := sin(PI*t)
			var tint := Color.WHITE if i%3==0 else accent.lightened(.14)
			halo(at,13.*pulse,Color(tint,.75*pulse))
			sparkle(at,(4.+i%3)*pulse,Color(tint,pulse))
		halo(pack_at,48.+4.*sin(3.*s.time),Color(accent,.13))

func _draw() -> void:
	if not s:
		return
	var web_view := Rect2(-170,-280,1620,1280)
	for web in s.webs:
		if web.held or web_view.has_point(screen(web.mother.pos)) or web_view.has_point(screen(web.hub)):
			preload("res://arcade/concordia/widow_art.gd").draw(self,web)
	for egg in s.silk_eggs:
		preload("res://arcade/concordia/egg_art.gd").draw(self,egg,web_view)
	_capsules()
	for cell: Vector2i in s.world.wear:
		if s.world.cells.get(cell)==Rush.Burrow.STONE:
			continue
		var center := Vector2(cell)+Vector2(.5,.5)
		var cut := screen(center)
		if not Rect2(-32,-32,1344,784).has_point(cut):
			continue
		for i in 2+int(s.world.wear[cell]):
			var axis := Vector2.from_angle(cell.x+cell.y+i*2.35)
			var kink := cut+axis*10.+axis.orthogonal()*4.
			stroke([cut,kink,cut+axis*21.],Color("120f29"),3.8)
			stroke([cut,kink,cut+axis*21.],Color("ffcc8d"),1.1)
	for i in range(1,trail.size()):
		segment(screen(trail[i-1]),screen(trail[i]),Color(MINT,.06*i),1.85*i)
	for f: Dictionary in s.friends:
		if bubble_scale>.05 and s.transporting(f.kind) and not s.world.solid(f.p):
			_rescue_bubble(screen(f.p),f.phase)
		if s.joined.has(f.kind) or not f.seen:
			continue
		var p := screen(f.p)
		if f.kind=="luccivola":
			if f.flee>0.:
				for i in 10:
					var trail_pos := p+Vector2(-f.dir*(17.+i*7.),7.*sin(s.time*19.-i*.6))
					sparkle(trail_pos,6.-i*.42,Color(HONEY,1.-i*.085))
			halo(p,86+sin(s.time*3)*6,Color("caff633f"))
			for j in 8:
				var phase: float = j*1.44+s.time
				sparkle(p+Vector2(sin(phase*1.4)*54,cos(phase)*40),2+sin(phase),Color("fff569"))
		var y := 52.0+sin(s.time*4)*4
		var tip := p-Vector2(0,y)
		stroke([tip-Vector2(8,5),tip,tip+Vector2(8,-5)],Color("142937"),8)
		stroke([tip-Vector2(8,5),tip,tip+Vector2(8,-5)],Color("ffe678"),4)
	_blob_details()
	for h in s.hazards:
		if h.swarm:
			if not h.gone and h.swarm.mode!=h.swarm.Mode.SLEEP:
				for b in h.swarm.bats:
					if not b.dead:
						_bat_effects(b)
			continue
		if h.flea:
			var flea := h.flea
			if flea.gas_age<flea.GAS_TIME:
				var t := flea.gas_age
				var fade := 1.-smoothstep(.85,flea.GAS_TIME,t)
				var r := flea.gas_radius()
				for i in 26:
					var pt := flea.cloud+Vector2.from_angle(i*2.4+t*.38)*r*sqrt(i/26.)
					if s.world.clear_path(flea.cloud,pt):
						halo(screen(pt),r*(26.+8.*sin(t*3.+i)),Color(.63,1.,.04,.52*fade))
			continue
		if h.beetle:
			if h.gone:
				_beetle_acid(h.beetle)
				_beetle_parts(h.beetle)
			else:
				var b := h.beetle
				for i in b.cargo.size():
					var at := screen(b.gem_position(i))
					var radius := 8.7 if b.cargo.size()<=3 else 6.7
					disc(at,radius+.6,Color("261637"))
					jewel(at,radius,s.time*2.+i,b.cargo[i])
					if b.state==b.State.COLLECT and i==b.cargo.size()-1:
						sparkle(at,12.*sin(PI*b.age/b.MOUNT),Color.WHITE)
			continue
		if h.jelly:
			if not h.gone and h.jelly.bar_left>0.:
				_health_ticks(screen(h.jelly.center+Vector2(0.,.77)),h.jelly.MAX_HP,h.jelly.hp,smoothstep(0.,.24,h.jelly.bar_left))
			continue
		if h.bomber:
			_bomber_health_bar(h.bomber)
			continue
		if h.frog:
			_frog_health_bar(h.frog)
			continue
		if h.worm:
			if not h.gone and h.worm.bar_left>0.:
				_health_ticks(screen(h.worm.bar_position()),Rush.Hazard.Worm.HP,h.worm.health,smoothstep(0.,.24,h.worm.bar_left))
			continue
		if h.armadillo and not h.gone:
			_corazzap_wake(h.armadillo)
			continue
		if h.moth:
			_moth(h.moth)
		if h.rumble and not h.gone and not h.rumble.pings.is_empty():
			var mouth := screen(h.origin-Vector2(0,.12))
			var unit := mouth.distance_to(screen(h.origin+Vector2(1,-.12)))
			for elapsed in h.rumble.pings:
				var u: float = elapsed/h.rumble.PING
				var radius := unit*(.13+.73*u*(2.-u))
				var fade := 1.-smoothstep(.08,1.,u)
				draw_arc(mouth,radius,0.,TAU,40,Color(1.,.33,.03,.35*fade),4.,true)
				draw_arc(mouth,radius,0.,TAU,40,Color(1.,.86,.37,fade),1.5,true)
		if h.rumble and not h.gone and h.rumble.state in [h.rumble.State.SCREAM,h.rumble.State.STUN]:
			var elapsed: float = h.rumble.age
			if h.rumble.state==h.rumble.State.STUN:
				elapsed += h.rumble.WAVE_TIME
			for i in 3:
				var age: float = elapsed-.105*i
				if age>=0. and age<h.rumble.WAVE_TIME:
					_seed_ring(h.rumble.cry_origin,h.rumble.radius(age),1.-smoothstep(.5,1.,age/h.rumble.WAVE_TIME),true)
		if h.seedling and h.seedling.ripple>0. and not h.gone:
			_seed_burst(h)
		if h.kind==Rush.Hazard.AGAVE and not h.hidden and not h.gone:
			_agave_lure(h)
	for g: Dictionary in s.loot:
		var p := screen(g.p)
		if p.x< -20 or p.x>1300 or p.y< -20 or p.y>740:
			continue
		var a := s.time*3+float(g.p.x)
		var kind: String = g.kind
		var ingredient := Rush.INGREDIENTS.has(kind)
		var tint := Color("ffb32b") if kind in [Rush.Hazard.Worm.TOOTH,"pod_shell","scream_drop"] else (MINT if ingredient else gem_tint(kind))
		if kind in [Rush.Hazard.Jelly.ITEM,Rush.Hazard.Bomber.ITEM]:
			tint = Color("ffa322")
		if kind in [Rush.Hazard.Frog.ITEM,Rush.SilkEgg.ITEM]:
			tint = Color("ff329b")
		if kind==Rush.Hazard.Beetle.MOTHER:
			tint = Color("ecefff")
			sparkle(p+Vector2(12,-12),5.+3.*sin(a*2.),Color.WHITE)
		var launch := maxf(0.,1.-g.age/g.launch) if g.has("launch") else 0.
		if g.has("pull"):
			var tail: Vector2 = g.v*FLIP*2.35
			segment(p,p-tail,Color(tint,.52),3.6)
			segment(p,p-tail*.75,Color(.8,1.,1.,.9),1.6)
			sparkle(p-tail,3.8,Color(.84,1.,1.,.9))
		elif launch>0. and not g.v.is_zero_approx():
			segment(p,p-Vector2(g.v.x,-g.v.y)*3.2,Color(tint,.72*launch),3)
			sparkle(p,18*launch,Color(.81,.98,1.,launch))
		if g.has("floor_y"):
			var shade := screen(Vector2(g.p.x,g.floor_y))
			var width := 9.-.55*sin(s.time*3.7+g.phase)
			fill_shape([shade+Vector2(-width,0),shade+Vector2(-4,-1.7),shade+Vector2(4,-1.7),
					shade+Vector2(width,0),shade+Vector2(4,1.7),shade+Vector2(-4,1.7)],Color("0f09296a"))
			_hover_glint(p,g.phase)
		elif not g.has("launch") and not g.has("pull"):
			p = _static_gem_position(p,a)
		if ingredient:
			var r := (19. if kind in ["pod_shell",Rush.Hazard.Bomber.ITEM,Rush.SilkEgg.ITEM] else 15.)+launch*4.
			if kind==Rush.Web.Widow.HEART:
				r = 7.
			if kind==Rush.Lapilli.ITEM:
				var reveal: float = s.lapilli[g.nest].reveal()
				sparkle(p+Vector2(12,-14)*reveal,4.+2.*sin(a*2.)+2.*reveal,Color.WHITE)
				if reveal<=0.:
					continue
				r = 23.*reveal
			if kind==Rush.Hazard.Beetle.MOTHER:
				continue
			halo(p,r*1.9,Color(tint,.32+.1*sin(a*2.)))
			draw_set_transform(p,launch*TAU+.14*sin(a+g.phase))
			if kind==Rush.Hazard.Bomber.ITEM:
				draw_texture_rect_region(BomberArt.SHEET,Rect2(-r,-r*.85,r*2.,r*1.7),BomberArt.SAC)
			else:
				draw_texture_rect(Icons.texture(kind),Rect2(-r,-r,r*2,r*2),false)
			draw_set_transform(Vector2.ZERO)
		else:
			jewel(p,(10 if kind=="blue" else 12)+launch*4,a+launch*8,kind)
	_draw_heart_bonus()
	if bubble_scale>.05:
		var slot := 0
		for ingredient in s.pending_ingredients:
			var at := s.thief.ingredient_position(s,ingredient)
			if not s.world.solid(at):
				_rescue_bubble(screen(at),float(slot),ingredient,s.pending_ingredients[ingredient])
			slot += 1
		for bubble in s.parcels():
			if not s.world.solid(bubble.p):
				_rescue_bubble(screen(bubble.p),0.,bubble.gadget if bubble.has("gadget") else Rush.pack_icon(bubble.cards.size()))
	for cell: Vector2i in s.world.sticker_packs:
		if not s.collected_packs.has(cell) and Rect2(-90,-90,1460,900).has_point(screen(s.pack_position(cell))):
			_draw_pack(cell)
	for gadget in s.world.gadget_positions:
		if not s.gadget_visible(gadget) or (gadget=="jetpack" and s.world.planet=="Fulmen"):
			continue
		var point := screen(s.world.gadget_positions[gadget])+Vector2(0,4.*sin(s.time*3.))
		if Rect2(-48,-48,1376,816).has_point(point):
			halo(point,37.,Color("55e4ff88"))
			draw_texture_rect(Icons.texture(Rush.Belt.pickup_icon(gadget)),Rect2(point-Vector2(22,22),Vector2(44,44)),false)
	for b: Vector2 in s.placed:
		var p := screen(b)
		var pulse := .5+.5*sin(s.time*8.0+b.x)
		orb(p,16+2*pulse,pulse)
		stroke_arc(p,21+4*pulse,0,TAU,32,Color("ffdb88a8"),1.8)
	if s.charge>0.0:
		electric_arc()
	for a: Dictionary in flashes:
		var p := screen(a.p)
		var u: float = a.u
		if a.get("wave",false):
			var radius: float = a.r*SCALE*sqrt(u)
			for i in 12:
				var start := TAU*i/12.+u*.15
				stroke_arc(p,radius,start,start+.35,6,Color(a.color,.72*(1.-u)),4.*(1.-u))
			continue
		if a.get("bounce",false):
			stroke_arc(p,a.r*SCALE*sqrt(u),0,TAU,32,Color(a.color,1.-u),3.*(1.-u))
			continue
		var r := float(a.r)*SCALE*(1.0-pow(1.0-u,3))
		halo(p, maxf(2,r*1.32),Color(a.color,(1-u)*0.63))
		stroke_arc(p,r,0,TAU,56,Color(a.color,1-u),8*(1-u))
		if u < .62:
			for i in 10:
				var n := Vector2.from_angle(TAU*i/10.0+0.3)
				var w := n.orthogonal()*maxf(0.35,r*.085)
				var base := p+n*r*.34
				fill_shape([base-w,base+n*r*(.74 if i%2 else .5),base+w],Color(1,.93,.58,1-u))
	suit_smoke.draw(self,screen(s.pos))
	for a: Dictionary in specks:
		var r := maxf(.4,float(a.size)*minf(1,a.life*5))
		var p := screen(a.p)
		if a.has("dust"):
			var age: float = 1.-a.life/a.total
			var radius: float = a.size*(.4+smoothstep(0.,1.,age))
			var opacity := .68*smoothstep(0.,.09,age)*(1.-smoothstep(.15,1.,age))
			halo(p,radius,Color(a.c,opacity))
			halo(p+Vector2(.23,-.24)*radius,radius*.71,Color(a.c.lightened(.24),opacity*.7))
		elif a.has("smoke"):
			_puff(p,a.size,1.-a.life/a.total)
		elif a.has("pollen"):
			var fade: float = a.life/a.total
			halo(p,a.size*(1.9-fade),Color(1.,.72,.38,.84*fade))
			disc(p,a.size*(1.-.68*fade),Color(1.,.84,.56,.52*fade))
		elif a.has("acid_drop"):
			var tint: Color = a.c
			tint.a = minf(1.,a.life/a.total*2.)
			fill_shape([p+Vector2(0,-r*1.35),p+Vector2(r*.74,0),
				p+Vector2(0,r*.8),p+Vector2(-r*.74,0)],tint)
		elif a.has("rinse"):
			disc(p,r,a.c.lerp(MINT,1.-a.life/a.total))
			disc(p+Vector2(-.3,-.3)*r,r*.34,Color.WHITE)
		elif a.has("spin"):
			var axis := Vector2.from_angle(a.life*a.spin)*r
			if a.has("stone"):
				var cross_axis := axis.orthogonal()
				var top := p-axis*.48-cross_axis*.78
				var base := p+axis*.38+cross_axis*.86
				var point := p+axis*.13-cross_axis*.16
				fill_shape([p-axis,top,p+axis,point],a.get("top",Color("ffca6c")))
				fill_shape([p-axis,point,base],a.c)
				fill_shape([base,point,p+axis],a.c.darkened(.42))
				continue
			var edge := axis.orthogonal()*.64
			var ridge := p+edge*.15
			fill_shape([p-axis,p-edge,ridge,p+edge],a.c.darkened(.38))
			fill_shape([p-edge,p+axis,ridge],Color("ffad59"))
			fill_shape([ridge,p+axis,p+edge],a.c)
		elif a.shard:
			if a.has("approach"):
				# Screen-space fragments swell as they leave the rear wall.
				var travel := smoothstep(0.,.56,1.-a.life/a.total)
				r *= lerpf(1.,lerpf(.7,2.15,travel),a.approach)
			var v := Vector2.from_angle(a.life*12)*r
			var w := v.orthogonal()*.73
			fill_shape([p-v,p+w,p+v,p-w],a.c)
			fill_shape([p-v,p+w,p+v],a.c.darkened(.38))
		else:
			sparkle(p,r,a.c)
