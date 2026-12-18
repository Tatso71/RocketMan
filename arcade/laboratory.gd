extends RefCounted

const Rush = preload("res://arcade/rush.gd")
const Icons = preload("res://scripts/data/item_icon_catalog.gd")

# Physical order on the suit. The indices are shared with the expedition menu.
const ROWS := [[4,7], [9,5], [13,6], [12,11], [8,10]]
const BENCH := [1,2,3,14,15]
const SOCKETS := [
	[Vector2(539,178), Vector2(741,178)],
	[Vector2(519,233), Vector2(715,247)],
	[Vector2(517,299), Vector2(792,288)],
	[Vector2(566,355), Vector2(714,355)],
	[Vector2(529,430), Vector2(694,404)],
]
const STEEL := Color("365977")
const ICE := Color("b4d7ee")
const SHADE := Color("07172b")
const CYAN := Color("58fff4")
const SUN := Color("ffd461")
const BELT := 17
const LAUNCH := 18

static func button(index: int) -> Rect2:
	if index==LAUNCH:
		return Rect2(546,627,163,51)
	if index==BELT:
		return Rect2(459,29,307,44)
	if index == 0:
		return Rect2(944,627,272,51)
	if index == 16:
		return Rect2(726,627,201,51)
	if index in BENCH:
		var slot := BENCH.find(index)
		return Rect2(64+slot*232+(8 if slot>=3 else 0),498,216,103)
	for row in ROWS.size():
		if index in ROWS[row]:
			return Rect2(64 if ROWS[row][0]==index else 856,94+74*row,360,65)
	return Rect2()

static func navigate(index: int, dx: int, dy: int) -> int:
	if index==BELT:
		return 0 if dy<0 else (7 if dx>0 else 4)
	if index in [0,16,LAUNCH]:
		if dx:
			var footer := [LAUNCH,16,0]
			return footer[posmod(footer.find(index)+dx,footer.size())]
		return (15 if index==0 else 14) if dy<0 else (4 if index==0 else 7)
	if index in BENCH:
		var slot := BENCH.find(index)
		if dx:
			return BENCH[posmod(slot+dx,BENCH.size())]
		return ROWS[-1][0 if slot<3 else 1] if dy<0 else (0 if index==15 else 16)
	for row in ROWS.size():
		var side: int = ROWS[row].find(index)
		if side<0:
			continue
		if dx:
			return ROWS[row][1-side]
		if row+dy<0:
			return BELT
		if row+dy>=ROWS.size():
			return 1 if side==0 else 15
		return ROWS[row+dy][side]
	return 0

static func draw(h) -> void:
	h.draw_rect(Rect2(0,0,1280,720),Color("040922"))
	h.panel(Rect2(36,16,1208,688),36)
	_label(h,"Laboratorio di bordo",Vector2(66,51),30,SUN,true,361)
	_card(h,button(BELT),h.selected==BELT)
	var tint := SHADE if h.selected==BELT else CYAN
	_label(h,"Cintura  %d/3"%h.s.belt.count(),Vector2(481,50),19,tint,true,148)
	for slot in Rush.Belt.SIZE:
		var item: String = h.s.belt.slots[slot]
		var tile := Rect2(637+slot*38,36,31,30)
		h.box(tile,8,SHADE)
		if item.is_empty():
			h.title("+",tile.get_center(),18,ICE,0,false)
		else:
			h.draw_texture_rect(h.belt_icons[item],tile,false)
	h.draw_texture_rect(h.tool_icons.cargo,Rect2(790,33,38,38),false)
	_label(h,"Carico   %d / %d"%[h.s.cargo_used(),h.s.levels.cargo],Vector2(839,51),19,ICE)
	h.segment(Vector2(995,35),Vector2(995,69),STEEL,2.)
	h.jewel(Vector2(1035,52),17.,1.)
	_label(h,"Saldo · %d blu"%h.s.diamond_balance,Vector2(1064,42),18,CYAN,true)
	_label(h,"Paghi con tutti i colori",Vector2(1064,64),13,ICE)
	for y in [81,465,614]:
		h.segment(Vector2(64,y),Vector2(1216,y),STEEL,1.5)
	_astronaut(h)
	for row in ROWS.size():
		for side in 2:
			var index: int = ROWS[row][side]
			var rect := button(index)
			var start := Vector2(rect.end.x if side==0 else rect.position.x,rect.get_center().y)
			_link(h,start,SOCKETS[row][side],index==h.selected)
			_tool(h,index,rect)
	_label(h,"COMPAGNI    ·    %d in missione"%h.s.squad.size(),Vector2(66,480),16,CYAN)
	_label(h,"LABORATORIO GAS    ·    100%% + %d diamanti blu → 1 bomba"%Rush.GAS_COST,Vector2(770,480),15,CYAN)
	for index in BENCH:
		if index<=3:
			_companion(h,index)
		else:
			_gas(h,index)
	var message: String = "Crea gli oggetti da usare in missione o riponili a bordo." if h.selected==BELT else h.notice
	if message.is_empty():
		if h.selected==LAUNCH:
			message = h.chart.Text.line("ORBIT_HINT")
		elif h.selected==16:
			message = "Scegli in quale ordine scorrere gli strumenti in missione."
		elif h.selected in [14,15]:
			message = "Seleziona con B. Tieni premuto X e rilascia." if h.pad else "4  Bomba verde     5  Bomba viola     Tieni premuto il clic e rilascia."
		elif h.selected==13:
			message = "Ogni animale da portare a bordo e ogni bolla di gas occupano un posto."
		elif h.selected==12:
			message = "L’aspiratore arriva più lontano e copre un cono più ampio."
		elif h.selected in [1,2,3]:
			message = "Studia un compagno per scoprire la sua abilità e portarlo in missione."
		else:
			message = "Scegli un potenziamento e conferma per acquistarlo."
	_label(h,message,Vector2(66,638),16,CYAN,false,465)
	var controls := "Croce direzionale   Seleziona       A   Conferma       Menu   Esci" if h.pad else "↑ ↓ ← →   Seleziona       Invio o clic   Conferma       Esc   Esci"
	_label(h,controls,Vector2(66,667),15,ICE,false,465)
	for id in [LAUNCH,16,0]:
		_card(h,button(id),h.selected==id)
		var caption := "Ordine armi" if id==16 else "Torna alla spedizione"
		if id==LAUNCH:
			caption = h.chart.Text.line("ORBIT_LAUNCH")
		h.title(caption,button(id).get_center()-Vector2.DOWN,19,SHADE if h.selected==id else h.CREAM)

static func _label(h, text: String, p: Vector2, px: int, tint: Color, bold := false, width := 0) -> void:
	var face: Font = h.heavy if bold else h.font
	while width>0 and px>12 and face.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>width:
		px -= 1
	p.y += (face.get_ascent(px)-face.get_descent(px))*.5
	h.draw_string(face,p,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,tint)

static func _card(h, rect: Rect2, focus: bool) -> void:
	h.box(rect,15,h.CREAM if focus else STEEL)
	h.box(rect.grow(-2 if focus else -1),14,SUN if focus else Color("1d3b59"))

# Recipes and equipped slots have separate actions. Depositing an item never
# destroys it, and withdrawing a stored copy never triggers a purchase.
static func belt_button(index: int) -> Rect2:
	if index==0:
		return Rect2(722,596,330,52)
	if index<=Rush.Belt.SIZE:
		return Rect2(228,132+index*102,824,90)
	return Rect2(228+(index-Rush.Belt.SIZE-1)*280,114,264,83)

static func belt_navigate(index: int, dx: int, dy: int) -> int:
	if index>Rush.Belt.SIZE:
		if dx:
			return 4+posmod(index-4+dx,3)
		return 0 if dy<0 else 1
	if dx:
		return index
	if index==0:
		return 3 if dy<0 else 4
	if index==1 and dy<0:
		return 4
	return posmod(index+dy,4)

static func draw_belt(h) -> void:
	var belt: Rush.Belt = h.s.belt
	h.draw_rect(Rect2(0,0,1280,720),Color("040922"))
	h.panel(Rect2(190,36,900,648),34)
	_label(h,"Cintura",Vector2(229,78),32,SUN,true)
	_label(h,"%d / 3 posti occupati"%belt.count(),Vector2(408,80),18,ICE)
	h.jewel(Vector2(883,79),17.,1.)
	_label(h,"Saldo · %d blu"%h.s.diamond_balance,Vector2(912,78),19,CYAN,true)
	for i in Rush.Belt.SIZE:
		var rect := belt_button(4+i)
		var focus: bool = h.selected==4+i
		var p := rect.position
		var kind := belt.slots[i]
		_card(h,rect,focus)
		h.box(Rect2(p+Vector2(12,13),Vector2(57,57)),14,SHADE)
		if not kind.is_empty():
			h.draw_texture_rect(h.belt_icons[kind],Rect2(p+Vector2(17,18),Vector2(47,47)),false)
		else:
			h.title("+",p+Vector2(40,39),25,STEEL,0,false)
		var key: String = "RT + "+Rush.Belt.PAD[i] if h.pad else Rush.Belt.KEYS[i]
		_label(h,key+"   ·   "+("Libero" if kind.is_empty() else Rush.Belt.RECIPES[kind].short),p+Vector2(82,27),18,SHADE if focus else h.CREAM,true,171)
		_label(h,"Scegli qui sotto" if kind.is_empty() else "Riponi a bordo",p+Vector2(82,54),15,SHADE if focus else CYAN)
	_label(h,"CONSUMABILI    ·    Ogni oggetto occupa un posto e si usa una volta.",Vector2(230,216),16,CYAN)
	for i in Rush.Belt.RECIPES.size():
		var kind: String = Rush.Belt.RECIPES.keys()[i]
		var recipe: Dictionary = Rush.Belt.RECIPES[kind]
		var qty: int = belt.stock[kind]
		var rect := belt_button(1+i)
		var focus: bool = h.selected==1+i
		var p := rect.position
		_card(h,rect,focus)
		h.box(Rect2(p+Vector2(12,12),Vector2(66,66)),14,SHADE)
		h.draw_texture_rect(h.belt_icons[kind],Rect2(p+Vector2(16,16),Vector2(58,58)),false)
		_label(h,recipe.name,p+Vector2(96,26),21,SHADE if focus else h.CREAM,true)
		_label(h,recipe.effect,p+Vector2(96,60),16,SHADE if focus else ICE,false,523)
		h.segment(p+Vector2(635,12),p+Vector2(635,78),Color("cd902e") if focus else STEEL,1.5)
		var cost := "%d a bordo"%qty if qty else "%d blu"%recipe.cost
		var action := "Aggancia" if qty else "Crea e aggancia"
		if kind=="recall" and belt.slots.has(kind):
			action = "Già in cintura"
		elif belt.count()==Rush.Belt.SIZE:
			action = "Cintura piena"
		elif not qty and h.s.diamond_balance<recipe.cost:
			action = "Saldo insufficiente"
		h.title(cost,p+Vector2(729,27),18,SHADE if focus else h.CREAM)
		h.title(action,p+Vector2(729,59),15,SHADE if focus else CYAN,0,false)
	h.segment(Vector2(228,551),Vector2(1052,551),STEEL,1.5)
	var info: String = h.notice
	if info.is_empty():
		info = "Scegli un oggetto per agganciarlo al primo posto libero. Quelli riposti si riprendono gratis."
	_label(h,info,Vector2(230,572),17,CYAN,false,815)
	_label(h,"RT + X / Y / B   Usa un oggetto in missione" if h.pad else "Z   X   C    oppure clic per usare un oggetto in missione",Vector2(230,606),16,h.CREAM)
	_label(h,"Conservi gli oggetti inutilizzati anche se muori.",Vector2(230,635),15,ICE)
	_card(h,belt_button(0),h.selected==0)
	h.title("Torna al laboratorio",belt_button(0).get_center(),20,SHADE if h.selected==0 else h.CREAM)

static func _tool(h, index: int, rect: Rect2) -> void:
	var tool: String = Rush.TOOLS.keys()[index-4]
	var cost: int = h.s.price(tool)
	var focus: bool = index == h.selected
	var p := rect.position
	_card(h,rect,focus)
	h.box(Rect2(p+Vector2(9,8),Vector2(49,49)),12,SHADE)
	h.draw_texture_rect(h.tool_icons[tool],Rect2(p+Vector2(11,10),Vector2(45,45)),false)
	_label(h,Rush.TOOLS[tool],p+Vector2(70,19),18,SHADE if focus else h.CREAM,true,145)
	_label(h,"Liv. %d"%h.s.levels[tool],p+Vector2(224,20),15,SHADE if focus else CYAN)
	var info: String = h.s.tool_info(tool)
	if cost and "→" not in info:
		info = "→  "+info
	_label(h,info,p+Vector2(70,44),15,SHADE if focus else ICE,false,206)
	h.segment(p+Vector2(283,12),p+Vector2(283,53),Color("d79b3b") if focus else STEEL,1.5)
	if cost:
		h.jewel(p+Vector2(302,32),11.,1.)
		var price_color: Color = Color("ffac9e") if h.s.diamond_balance<cost else h.CREAM
		h.title(str(cost),p+Vector2(332,31),18,SHADE if focus else price_color)
	else:
		h.title("MAX",p+Vector2(320,31),16,SHADE if focus else CYAN)

static func _companion(h, index: int) -> void:
	var kind: String = h.s.friends[index-1].kind
	var rect := button(index)
	var p := rect.get_center()
	var focus: bool = index==h.selected
	_card(h,rect,focus)
	if not h.s.aboard.has(kind):
		h.disc(p-Vector2(0,15),20,SHADE)
		h.stroke_arc(p-Vector2(0,15),17,3.55,4.81,10,STEEL,3)
		h.title("?",p-Vector2(0,16),21,ICE)
		h.title("Da trovare",p+Vector2(0,24),16,SHADE if focus else ICE,0,false)
		return
	var icon := p-Vector2(74,27)
	h.disc(icon,17,SHADE)
	if kind=="sporello" and h.s.studied.has(kind):
		h.draw_texture_rect(Icons.texture(kind),Rect2(icon-Vector2.ONE*15,Vector2.ONE*30),false)
	elif kind in h.s.squad:
		h.sparkle(icon,12,CYAN)
	else:
		h.stroke_arc(icon,10,0,TAU,24,CYAN,1.8)
		h.disc(icon-Vector2(3,4),2.5,Color.WHITE)
	h.title(Rush.NAMES[kind],p+Vector2(9,-28),18,SHADE if focus else h.CREAM)
	var studied: bool = h.s.studied.has(kind)
	var action := "Lascia a bordo" if kind in h.s.squad else "Porta in missione"
	var info: String = h.s.ability(kind) if studied else "Abilità sconosciuta"
	h.title(info,p,14,SHADE if focus else ICE,0,false)
	h.title(action if studied else "Studia  ·  %d blu"%Rush.STUDY_COST,p+Vector2(0,28),16,SHADE if focus else CYAN,0,false)

static func _gas(h, index: int) -> void:
	var color := index-13
	var stock: int = h.s.gas_bank[color]
	var ammo: int = h.s.gas_ammo[color]
	var rect := button(index)
	var p := rect.get_center()
	var focus: bool = index==h.selected
	_card(h,rect,focus)
	var full := floori(float(stock)/Rush.FULL_VIAL)
	var extra := stock%Rush.FULL_VIAL
	h._sample(p-Vector2(76,26),color,17.,extra if extra>0 else mini(stock,Rush.FULL_VIAL))
	var tint: Color = Rush.GAS_TINT[color].lightened(.28)
	h.title("Gas verde" if color==1 else "Gas viola",p+Vector2(12,-28),18,SHADE if focus else tint)
	var bubbles := "%d%%"%extra
	if full>0:
		bubbles = "%d %s"%[full,"piena" if full==1 else "piene"]
		if extra>0:
			bubbles += " + %d%%"%extra
	var detail := "Scorta  "+bubbles
	var size := 15
	while size>12 and h.font.get_string_size(detail,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>130.:
		size -= 1
	h.title(detail,p-Vector2(32,0),size,SHADE if focus else h.CREAM,0,false)
	h.draw_texture_rect(h.mode_icons[Rush.GAS+color-1],Rect2(p+Vector2(32,-13),Vector2(26,26)),false)
	h.title("×%d"%ammo,p+Vector2(75,0),16,SHADE if focus else tint,0,false)
	var action := "Crea bomba" if full>0 else "Manca il %d%%"%(Rush.FULL_VIAL-extra)
	if stock==0:
		action = "%s  ·  Usa in missione"%("B" if h.pad else str(Rush.GAS+color)) if ammo else "Raccogli gas"
	h.title(action,p+Vector2(0,28),16,SHADE if focus else (CYAN if full>0 and h.s.diamond_balance>=Rush.GAS_COST else ICE),0,false)

static func _link(h, start: Vector2, end: Vector2, focus: bool) -> void:
	var elbow := Vector2(start.x+(end.x-start.x)*.42,start.y)
	var tip := Vector2(end.x-signf(end.x-start.x)*15.,end.y)
	var wire := PackedVector2Array([start,elbow,tip,end])
	var color := SUN if focus else Color("65c7dd")
	h.stroke(wire,SHADE,6.)
	h.stroke(wire,color,3.5 if focus else 2.)
	h.disc(end,7.,SHADE)
	h.disc(end,4.,color)
	if focus:
		h.halo(end,32.,Color(SUN,.55))
		h.stroke_arc(end,11.,0,TAU,24,SUN,2.5)
		h.disc(end,2.,Color.WHITE)

# Rounded enamel plates shaded from top to bottom. Draw the strips in the
# same canvas batch as the HUD. The visor uses a dark horizon at mid-height.
static func _plate(h, r: Rect2, radius: float, top: Color, bottom: Color, mid := Color.TRANSPARENT) -> void:
	h.box(r.grow(2),radius+2,SHADE)
	var steps := 32 if radius>30 else 14
	var last_left := Vector2.ZERO
	var last_right := Vector2.ZERO
	var previous := top
	for i in steps+1:
		var t := .5-.5*cos(PI*i/steps)
		var y := r.size.y*t
		var d := maxf(0.,radius-minf(y,r.size.y-y))
		var inset := radius-sqrt(maxf(0.,radius*radius-d*d))
		var left := r.position+Vector2(inset,y)
		var right := r.position+Vector2(r.size.x-inset,y)
		var color := top.lerp(bottom,t)
		if mid.a>0:
			color = top.lerp(mid,2.*t) if t<.5 else mid.lerp(bottom,2.*t-1.)
		if i:
			h.draw_primitive([last_left,last_right,right,left],[previous,previous,color,color],[])
		last_left = left
		last_right = right
		previous = color

static func _astronaut(h) -> void:
	var center := Vector2(640,271)
	h.halo(center,204.,Color("16c8ff52"))
	h.stroke_arc(center,167.,0.,TAU,100,Color("214969"),1.5)
	for i in 48:
		var dir := Vector2.from_angle(TAU*i/48.)
		h.segment(center+dir*166.,center+dir*(174. if i%4==0 else 169.),STEEL,2.)
	_plate(h,Rect2(516,420,248,27),13,Color("668ea3"),Color("27364e"))
	h.box(Rect2(528,426,224,6),3,CYAN)
	for x in [624,640,656]:
		h.box(Rect2(x-5,437,10,4),2,SUN)
	# Back-mounted jetpack, cartridge and cargo pocket.
	_plate(h,Rect2(503,210,90,116),26,h.CREAM,Color("9298ab"))
	h.box(Rect2(503,242,65,21),5,Color("344357"))
	for x in [511,521,531]:
		h.box(Rect2(x,247,5,11),2,CYAN)
	_plate(h,Rect2(501,275,65,46),9,Color("859eb8"),Color("30354d"))
	h.box(Rect2(508,283,48,30),5,SHADE)
	h.draw_texture_rect(h.tool_icons.cargo,Rect2(521,281,34,34),false)
	for side in [-1,1]:
		var leg: int = 640+side*35
		_plate(h,Rect2(leg-26,337,52,63),17,SUN,Color("da5917"))
		h.box(Rect2(leg-26,377,52,18),6,Color("302a38"))
		_plate(h,Rect2(leg-31+side*6,389,62,34),14,Color("8891a2"),Color("36304b"))
		h.box(Rect2(leg-32+side*6,411,64,14),6,Color("19172b"))
		h.box(Rect2(leg-31+side*6,411,62,4),2,Color("baa89a"))
		# Gloves and ivory shoulder pads.
		var arm: int = 640+side*78
		_plate(h,Rect2(arm-25,254,50,82),24,SUN,Color("e96110"))
		_plate(h,Rect2(arm-29,237,58,51),23,h.CREAM,Color("aeaabb"))
		_plate(h,Rect2(arm-26,309,52,41),17,Color("656578"),Color("242031"))
		h.box(Rect2(arm-27,304,54,10),4,SUN)
	_plate(h,Rect2(581,251,118,104),28,Color("ffcc2b"),Color("ec6910"),Color("ffd337"))
	_plate(h,Rect2(577,246,126,37),17,h.CREAM,Color("b8bcc5"))
	h.box(Rect2(598,285,84,20),9,Color("914515"))
	h.box(Rect2(600,286,80,16),7,SHADE)
	for i in 5:
		h.box(Rect2(606+i*14,290,11,8),3,CYAN)
	h.box(Rect2(581,318,118,27),7,Color("262439"))
	for i in Rush.Belt.SIZE:
		var item: String = h.s.belt.slots[i]
		var slot := Rect2(593+33*i,316,28,29)
		_plate(h,slot,7,h.CREAM,Color("939eb3"))
		h.box(slot.grow(-2),6,SHADE)
		if item.is_empty():
			h.box(Rect2(slot.position+Vector2(8,12),Vector2(12,5)),2,STEEL)
		else:
			h.draw_texture_rect(h.belt_icons[item],slot.grow(-2),false)
	for tool in ["vacuum","bomb"]:
		var mount := Vector2(586 if tool=="vacuum" else 694,355)
		h.disc(mount,19.,SUN)
		h.disc(mount,17.,SHADE)
		h.draw_texture_rect(h.tool_icons[tool],Rect2(mount-Vector2.ONE*15,Vector2.ONE*30),false)
	_helmet(h)
	# Three golden gyroscopes around the bright core of the lightning ray.
	_plate(h,Rect2(700,270,77,37),17,h.CREAM,Color("8b889f"))
	h.box(Rect2(722,278,69,20),9,Color("076e9b"))
	h.box(Rect2(724,282,66,10),4,CYAN)
	for i in 3:
		var x := 728+i*16
		_plate(h,Rect2(x,260+i*4,11,56-i*8),5,SUN,Color("e86d17"))
		h.disc(Vector2(x+5,267+i*4),3,Color.WHITE)
	var tip := Vector2(785,288)
	h.halo(tip,36.,Color("10f8ff95"))
	h.disc(tip,12,CYAN)
	h.sparkle(tip,17,Color.WHITE)

static func _helmet(h) -> void:
	for side in [-1,1]:
		var x: int = 640+side*91
		_plate(h,Rect2(x-19,148,38,64),17,SUN,Color("de6313"))
		_plate(h,Rect2(x-14,159,28,42),12,Color("8e9ba8"),Color("484050"))
	_plate(h,Rect2(544,99,192,168),81,Color("ffed86"),Color("ce5010"),Color("ffb713"))
	h.stroke_arc(Vector2(625,180),74.,3.55,4.52,18,Color("fff3b7"),4.)
	_plate(h,Rect2(558,132,164,111),51,Color("179fd1"),Color("089ea8"),Color("030d24"))
	h.stroke_arc(Vector2(609,183),44.,3.25,4.28,12,Color("5af4ff"),5.)
	h.stroke_arc(Vector2(671,192),44.,.18,1.08,12,Color("52f6de"),3.)
	h.box(Rect2(603,141,72,5),2,Color("28d4ff"))
	h.box(Rect2(604,141,22,5),2,Color.WHITE)
	h.halo(Vector2(679,158),36.,Color("16dafaac"))
	h.sparkle(Vector2(679,158),13.,Color.WHITE)
	h.disc(Vector2(691,168),3,CYAN)
	for side in [-1,1]:
		for i in 3:
			h.box(Rect2(638+side*(14+i*10),249,4,9),2,Color("813315"))
	var lamp := Vector2(640,119)
	h.disc(lamp,26.,Color("8b4011"))
	h.disc(lamp-Vector2.DOWN*2,23.,SUN)
	h.disc(lamp-Vector2.DOWN*2,17.,Color("fff6b8"))
	h.halo(lamp,50.,Color("ffcf4ca0"))
	h.disc(lamp-Vector2.DOWN*2,12.,Color.WHITE)
