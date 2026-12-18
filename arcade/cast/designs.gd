extends "res://arcade/cast/sculpt.gd"

const Puppet = preload("res://arcade/cast/puppet.gd")
const Looks = preload("res://arcade/cast/wardrobe.gd")
const DARK = "181632"
const WHITE = "fff6da"
var main: String
var trim: String
var form: float
var root: Node3D

func build(a: Puppet, index: int) -> void:
	main = Looks.SETS[index][2]
	trim = Looks.SETS[index][3]
	form = [OVAL,CUT,.06,OVAL,PUFF,CUT,BLOCK,BAND,OVAL,PUFF,OVAL,PUFF,BAND,PUFF,CUT,BLOCK,CUT,OVAL,OVAL,CUT,PUFF][index]
	if a.kind=="hero":
		_body(a,index)
		root = a.head
		_portrait(index)
	else:
		_friend(a,index)
	group_parts(a,a.kind+str(index))
	var paints := {}
	for mesh in a.find_children("*","MeshInstance3D",true,false):
		var source: ShaderMaterial = mesh.material_override
		if source.shader != FINISH:
			continue
		if not paints.has(source):
			var paint := source.duplicate()
			paint.set_shader_parameter("illustration",index)
			paints[source] = paint
		mesh.material_override = paints[source]
	root = null

func _body(a: Puppet, index: int) -> void:
	var b := a.body
	var width: float = [.5,.42,.68,.44,.74,.34,.52,.62,.56,.67,.33,.48,.62,.57,.37,.49,.35,.72,.56,.41,.61][index]
	var size := maxf(.18,width*.39)
	var limb_shape := BLOCK if form == CUT else form
	a.head = joint(b,.05,.38,.07)
	a.head.rotation.y = .32
	part(b,main,0,-.15,0,width,.59,.46,form)
	if form == CUT:
		part(b,main,0,-.16,0,width*.75,.47,.33,BLOCK)
		part(b,DARK,-.29,-.16,-.1,.38,.14,.12,BLOCK)
	part(b,DARK,0,-.36,0,maxf(width,.5),.11,.5,BLOCK)
	part(b,trim,0,.013,0,width+.14,.145,.55,form)
	if index in [1,4,10,11,16,19,20]:
		part(b,trim,-.34,-.08,-.32,.82,.22,.16,CUT).rotation.z = .38
		part(b,main,0,-.29,0,width+.32,.37,.54,FLAME).rotation.z = PI
	a.pack = joint(b,-.439,-.055,-.126)
	part(a.pack,main,0,0,0,width*.5,.54,.35,form)
	for i in 2:
		var s := i*2-1
		var leg := joint(b,.173*s,-.321,-.125*s)
		a.legs.append(leg)
		var knee := joint(leg,0,-.214,0)
		a.knees.append(knee)
		var sole := joint(knee,.042,-.335,0)
		a.soles.append(sole)
		part(leg,DARK,0,-.115,0,size,.32,size,limb_shape)
		part(knee,main,0,-.089,0,size+.03,.27,size+.04,limb_shape)
		part(sole,trim,0,.099,0,width*.59+.08,.198,.28,limb_shape)
		var fin := joint(sole)
		a.fins.append(fin)
		part(fin,trim,0,-.14,0,.16,.41,.38,CUT)
		var arm := joint(b)
		if i: a.free_hand = arm
		else: a.hand = arm
		part(arm,main,0,-.09,0,size,.38,size,limb_shape)
		var elbow := joint(arm,0,-.21,.087)
		a.elbows.append(elbow)
		part(elbow,trim,0,-.12,0,size+.06,.26,.28,limb_shape)
		part(a.pack,trim,0,0,s*.14,size,.55,size,form)
		var jet := joint(a.pack,0,-.27,s*.14)
		a.jets.append(jet)
		part(jet,"44efff",0,-.46,0,.19,1.,.23,FLAME,LED)
		part(jet,WHITE,0,-.21,.07,.12,.58,.13,FLAME,LED)
	a.grips = joint(b)
	for i in 2:
		var limb := joint(a.grips)
		a.climb_limbs.append(limb)
		for bones in [a.sleeves,a.forearms,a.thighs]:
			var bone := joint(a.grips if is_same(bones,a.thighs) else limb)
			bones.append(bone)
			part(bone,main,0,0,0,size,1.23,size,limb_shape)
		var glove := joint(limb)
		a.gloves.append(glove)
		part(glove,trim,0,0,0,.24,.25,.24,limb_shape)
		var boot := joint(a.grips)
		a.boots.append(boot)
		part(boot,trim,0,.12,0,.28,.24,.39,limb_shape)
	for i in 4:
		var bubble := joint(a.mirror)
		a.bubbles.append(bubble)
		part(bubble,"88f5fa",0,0,0,.39,1.,1.,RING,LED).rotation.y = PI*.5
	part(a.shoulder,main,0,0,0,size+.06,size+.06,.25,limb_shape)
	part(a.sleeve,main,.5,0,0,1.19,size,size,limb_shape)
	part(a.arm,trim,.35,0,0,.28,.28,.3,form)
	var barrel := joint(a.arm)
	var tip := a.tip
	tip.visibility_changed.connect(func(): barrel.visible = tip.visible)
	part(barrel,DARK,.72,0,0,.77,.13,.14,form)
	match index:
		2,7,9,12,15:
			part(barrel,main,.74,0,0,.58,.33,.36,form)
			part(barrel,trim,.97,0,0,.14,.4,.4,form)
		3,8,13,16,18:
			for s in [-1,1]:
				part(barrel,main,.83,.11*s,0,.51,.18,.18,CUT).rotation.z = .46*s
		4,5,10,17,20:
			part(barrel,trim,.89,0,0,.54,.54,.54,RING).rotation.y = PI*.5
		_:
			part(barrel,trim,.8,0,0,.77,.29,.26,CUT)
	part(a.tip,"72ffff",0,0,0,.21,.23,.22,form,LED)
	part(a.tip,WHITE,0,0,.09,.11,.13,.11,form,LED)

# Local art coordinates are hundredths of a metre.
func p(color: String,x: float,y: float,z: float,w: float,h: float,d: float,shape:=OVAL,angle:=0.) -> MeshInstance3D:
	var mesh := part(root,color,x*.01,y*.01,z*.01,w*.01,h*.01,d*.01,shape)
	mesh.rotation.z = angle
	return mesh

func eyes(x: float,y: float,z: float,w:=10.,h:=16.,color:=DARK) -> void:
	for s in [-1,1]:
		p(color,x*s,y,z,w,h,7,form)
		if w>=9: p(WHITE,x*s+2,y+h*.19,z+3,3,4,3)

func _portrait(index: int) -> void:
	match index:
		1: # Folded fox
			p(main,0,0,0,135,94,83,CUT)
			for s in [-1,1]:
				p(main,34*s,30,0,37,77,34,CUT,-.41*s)
				p(DARK,34*s,35,10,19,49,21,CUT,-.41*s)
				p(WHITE,23*s,-14,23,63,29,43,CUT,.39*s)
				p(DARK,19*s,4,32,19,8,9,CUT,.32*s)
			p(DARK,0,-12,47,19,13,16,CUT)
		2: # Arcade terminal
			p(main,0,0,0,115,78,79,.06)
			p(DARK,0,0,39,94,60,8,.08)
			eyes(21,3,44,12,26,"65ffcc")
			for i in 4: p(trim,-26+i*13,44,0,13,10+9*i,13,.06)
			p("65ffcc",0,-17,44,23,5,4,.06)
		3: # Seedling
			p("754332",0,-4,0,73,71,68)
			p(WHITE,0,-9,16,64,56,52)
			eyes(12,-6,40,8,14)
			for s in [-1,1]:
				p(main,23*s,40,0,37,71,26,OVAL,-s*.94)
				p(trim,23*s,40,11,6,56,6,OVAL,-s*.94)
			p("6fbc40",0,24,0,10,36,13)
		4: # Wisp
			p("daf6ff",0,-8,0,86,99,81,PUFF)
			p("daf6ff",-23,32,0,45,73,45,FLAME,2.4)
			eyes(17,-4,41,9,28)
			for i in 4: p("daf6ff",i*20-30,-50,0,26,36,62)
		5: # Eclipse
			p(DARK,0,0,0,82,82,82)
			p(trim,0,0,0,120,120,45,RING).rotation.y = PI*.5
			p(WHITE,0,0,41,52,22,10,CUT)
			p(main,0,0,48,13,23,5,CUT)
			for i in 4: p(WHITE,cos(i*PI*.5)*59,sin(i*PI*.5)*59,0,16,16,16,CUT)
		6: # Carved owl
			p("572338",0,0,0,92,95,67,CUT)
			for s in [-1,1]:
				p(trim,22*s,3,21,49,57,38)
				p(main,30*s,27,29,74,16,27,CUT,.48*s)
			eyes(22,4,40,23,25)
			p("ffb634",0,-14,43,20,36,21,CUT)
		7: # Brass bathyscaphe
			p("ae5825",0,0,0,91,92,91)
			p("ffcb69",0,0,34,81,25,81,BAND).rotation.x = PI*.5
			p("0c3c4d",0,0,45,66,66,14)
			for j in 3: p("f6ae45",j*17-17,0,53,5,57,4,BLOCK)
			p("ffcf68",0,49,0,35,14,34,BAND)
			p("fbf6ba",-19,15,51,9,12,5)
		8: # Stitched rabbit
			for s in [-1,1]:
				p(main,20*s,41,0,26,70,25,OVAL,-s*.24)
				p(WHITE,20*s,41,8,15,57,15,OVAL,-s*.24)
			p(main,0,-10,0,94,76,73)
			eyes(20,-5,34,13,14)
			p(WHITE,0,-20,33,38,23,14)
			p(DARK,0,-16,41,11,8,6)
			for i in 4: p(trim,0,6+i*6,33-i*2,9,2,3,BLOCK,.3)
		9: # Tiny tyrant
			for j in 3: p(trim,-37+j*18,16+j*10,0,23,37,24,CUT)
			p(main,-9,0,0,78,79,73,PUFF)
			p(main,23,-12,23,80,40,67,PUFF)
			p(WHITE,23,-35,19,72,16,54,PUFF)
			p(WHITE,-5,11,33,28,30,17)
			p(DARK,0,11,42,13,20,7)
			p(DARK,46,-7,54,7,8,7)
			for j in 3: p(WHITE,12+16*j,-31,51,13,21,9,CUT)
		10: # Ink skeleton
			p(WHITE,0,5,0,97,81,71)
			p(WHITE,0,-25,0,57,42,57,BLOCK)
			eyes(19,3,33,31,34)
			p(DARK,0,-13,36,11,14,6,CUT)
			for j in 3: p(DARK,12*j-12,-39,28,4,15,6,BLOCK)
		11: # Midnight courier
			p(DARK,0,0,0,83,82,74,PUFF)
			for s in [-1,1]:
				p(DARK,s*32,28,0,32,55,33,CUT,-s*.29)
				p(main,17*s,1,37,22,9,7,CUT,s*.34)
			p(trim,0,21,0,92,12,79,BLOCK,-.13)
			p(trim,-56,31,0,57,15,12,CUT,-.47)
			p(trim,-58,17,0,53,13,9,CUT,.06)
		12: # Clockwork bear
			for s in [-1,1]:
				p(main,37*s,30,0,35,35,23)
				p(DARK,37*s,30,10,19,19,9)
			p(main,0,-3,0,89,80,74,PUFF)
			p(trim,0,-17,34,41,33,25)
			p(DARK,0,-12,47,19,12,8)
			eyes(21,4,36)
			p(DARK,0,40,0,45,9,44,BAND)
			p(DARK,0,53,0,29,25,29,BAND)
		13: # Prickly pear
			p(main,0,0,0,58,108,58,PUFF)
			for s in [-1,1]:
				p(main,31*s,-9,0,51,19,19,PUFF)
				p(main,48*s,3,0,19,45+s*14,19,PUFF)
				for i in 3: p(trim,s*24,i*20-14,18,14,4,5,CUT,s*.4)
			eyes(12,4,28,7,13)
			for j in 5: p("ff477a",10*cos(j*1.257),52+10*sin(j*1.257),9,15,15,14)
			p("ffce40",0,52,18,15,15,12)
		14: # Broken crystal
			for s in [-1,1]:
				p("d579fe",30*s,6,0,29,94,44,CUT,-s*.31)
				p("4424b8",s*19,-15,14,29,69,32,CUT,-s*.29)
			p(main,0,9,0,63,138,63,CUT)
			p(trim,0,0,33,26,47,21,CUT)
			p(WHITE,0,0,43,9,26,5,CUT)
		15: # Sun idol
			for j in 12:
				var t := TAU*j/12.
				p(main,49*cos(t),49*sin(t),0,17,37,15,CUT,t-PI*.5)
			p(trim,0,0,0,86,86,47)
			p("883326",0,0,22,68,68,18)
			eyes(15,4,31,17,7,trim)
			p(trim,0,-14,31,16,13,7,BLOCK)
		16: # Moon moth
			for s in [-1,1]:
				p(main,s*43,13,-12,46,99,15,CUT,-s*.8)
				p(trim,s*41,-19,-12,29,71,16,CUT,s*.8)
				p(DARK,s*14,32,0,5,50,5,OVAL,-s*.45)
				p(trim,s*24,55,0,11,11,11)
			p(WHITE,0,0,0,55,67,53)
			eyes(15,2,23,21,32)
		17: # Gel blob
			p(main,0,-11,0,111,85,87,PUFF)
			p(main,-16,26,0,40,43,40)
			p(trim,-22,14,32,24,11,8,OVAL,.43)
			eyes(23,-11,43,11,16)
			p(DARK,0,-18,44,12,6,5)
		18: # Reef
			p(main,0,8,0,94,81,75)
			for i in 5: p(main,i*19-38,-29,12,21,49+12*(i%2),31,PUFF,.21*(i-2))
			eyes(19,3,33,26,30,WHITE)
			eyes(18,3,38,12,17)
			p("ac2844",0,-14,36,16,13,9)
		19: # Raven doctor
			p(DARK,0,0,0,72,78,67)
			p("ece2c1",10,-5,20,68,68,46,CUT)
			p("ece2c1",40,-15,31,85,27,26,CUT,-.36)
			p(trim,7,2,42,32,32,13)
			p(DARK,7,2,48,22,22,7)
			p("625080",0,26,0,122,10,99,BAND)
			p("453869",0,39,0,64,32,58,BAND)
		20: # Travelling wizard
			p("271445",0,-12,0,67,64,62)
			eyes(13,-9,31,8,15,"ffda60")
			p(trim,0,14,0,134,13,97,BAND,-.08)
			p(trim,0,38,0,88,58,76,FLAME,PI)
			p(trim,-18,63,0,37,55,29,FLAME,2.1)
			p("ffcd69",-43,65,0,20,27,18,CUT)
			p(main,0,25,0,82,10,74,BAND)

func _friend(a: Puppet, index: int) -> void:
	root = a.body
	root.rotation.y = .2
	a.head = joint(root,0,0,.32)
	for s in [-1,1]:
		var wing := joint(root,.15*s)
		a.wings.append(wing)
		root = wing
		match index:
			1: p(WHITE,18*s,13,0,24,72,16,CUT,-s*.88)
			2: p(trim,24*s,0,0,15,26,22,.06)
			3,16: p(trim,18*s,12,0,31,59,12,OVAL,-s*.8)
			4,17,18: p(main,4*s,-23,0,8,35,9,PUFF,s*.26)
			5,14: p(trim,27*s,0,0,15,29,16,CUT)
			6,10,11: p(main,21*s,-5,0,16,21,17)
			7,9,13: p(trim,17*s,0,0,22,34,14,CUT,-s*.6)
			8,12: p(WHITE,16*s,0,0,12,43,26,BLOCK)
			15,19: p(main,18*s,7,0,57,25,25,CUT,s*.55)
			20: p(WHITE,9*s,4,0,47,9,47,BLOCK,s*.24)
	root = a.body
	match index:
		1:
			p(main,0,0,0,63,32,38,CUT)
			p(main,10,13,0,14,46,14,CUT,-.45)
			p(DARK,26,29,0,28,9,9,CUT)
		2:
			p(main,0,0,0,70,42,44,.06)
			p(DARK,0,0,23,58,29,6,.06)
			for s in [-1,1]: p(main,16*s,26,0,10,17,11,.06)
		3:
			p(trim,0,0,0,55,42,41)
			for i in [-1,1]: p(DARK,11*i,0,0,8,41,41,BAND).rotation.z = PI*.5
		4:
			p("ffbc64",0,0,0,38,50,38,PUFF)
			for s in [-1,1]: p(DARK,0,s*24,0,46,9,45,BAND)
			p(trim,0,35,0,22,22,10,RING).rotation.y = PI*.5
		5:
			p(main,0,0,0,49,49,49)
			p(trim,0,0,0,94,94,94,RING).rotation.z = 1.24
		6:
			for i in 3: p([main,DARK,trim][i],0,22*i-22,0,48-i*6,21,41,BLOCK)
		7:
			p("db8544",0,0,0,56,56,50)
			for j in 9: p(trim,20*cos(j*.69),20*sin(j*.69),16,10,10,9)
		8:
			p(trim,0,0,0,56,31,31,BAND).rotation.z = PI*.5
			for i in 5: p(main,0,0,0,48,4,36,BAND,.25*i)
		9:
			p(WHITE,0,0,0,48,67,47)
			for s in [-1,1]: p(main,12*s,14,18,11,14,9)
		10:
			p(WHITE,0,4,0,54,49,45)
			p(WHITE,0,-16,0,34,24,31,BLOCK)
		11:
			p(WHITE,0,0,0,66,61,44,CUT)
			p(DARK,0,-13,15,22,22,18,BLOCK)
		12:
			p("ffbc47",0,-9,0,12,55,12,BLOCK)
			p(trim,9,-29,0,19,11,11,BLOCK)
			for s in [-1,1]: p(trim,s*13,17,0,32,32,24,RING).rotation.y = PI*.5
		13:
			for j in 7: p("ff6996",22*cos(j*.9),22*sin(j*.9),0,24,24,15)
			p(trim,0,0,11,34,34,22)
		14:
			p(main,0,0,0,59,84,53,CUT)
			p(trim,0,0,18,38,44,23,CUT)
		15:
			p(DARK,0,0,0,44,61,39)
			for s in [-1,1]: p(trim,10*s,-4,14,16,38,8)
		16:
			for s in [-1,1]: p(main,22*s,-11,0,26,39,11,OVAL,-s*.97)
			p(DARK,0,0,0,21,54,26)
		17:
			p(main,0,0,0,58,58,58)
			p(WHITE,-11,14,20,13,9,9)
			p(trim,23,23,0,17,17,17)
		18:
			p(trim,0,4,0,68,42,48,PUFF)
			p(main,0,-18,0,9,49,13)
		19:
			p("60689d",0,0,0,39,56,36)
			p(trim,16,8,14,34,13,15,CUT)
		20:
			for s in [-1,1]: p(trim,s*24,-6,0,52,9,52,BLOCK,s*.24)
			p(main,0,0,0,15,23,51,BAND)
	root = a.head
	if index in [1,5,7,12,14,15,16,19,20]:
		p(DARK,0,0,0,21,21,7)
		p("79ffff",0,0,4,13,13,5)
	else:
		eyes(9,0,0,7,11,"78ffff" if index in [2,6] else DARK)
