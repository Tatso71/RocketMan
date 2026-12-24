extends RefCounted
## Le coordinate delle illustrazioni e delle aree cliccabili condividono la stessa scala.
const Rush = preload("res://arcade/rush.gd")
const ART = preload("res://assets/ui/ship-board.png")
const SUIT = preload("res://assets/ui/elio-blueprint.png")
const LAMP := 19
const SCALE := Vector2(1280./1672.,720./941.)
const HOME := ["training_ship","expedition_ship","lab"]
const CYAN := Color("29f5ff")
const DARK := Color("041324")
const TOOLS := ["ray","bomb","vacuum"]
const BUBBLES := 18
const SLOT_IDS := [2,15,16]
const TEAM := 5
const Visuals = preload("res://arcade/editor/visual_catalog.gd")
const ACTIONS := ["outside","launch","belt","order","chart","team","ray","bomb","vacuum",
	"charge","capacity","health","pets","ingredients","factory","belt","belt","robbie","cargo","lamp"]
const AREAS := [
	Rect2(1205,820,414,76),Rect2(57,820,324,76),Rect2(592,618,110,104),Rect2(1229,712,220,54),
	Rect2(600,826,466,62),Rect2(44,426,376,126),Rect2(805,171,227,77),Rect2(805,270,227,77),Rect2(805,369,227,77),
	Rect2(1316,220,309,57),Rect2(1316,281,309,60),Rect2(1067,376,577,101),Rect2(134,573,192,51),
	Rect2(57,683,387,106),Rect2(1103,571,477,109),Rect2(715,618,110,104),Rect2(838,618,110,104),Rect2(78,175,216,77),Rect2(363,116,280,156),Rect2(587,299,147,82)]
var modal := ""
var focus := 0
var inspecting := false
var message := ""

func reset() -> void:
	modal = ""
	inspecting = false
	message = ""

func _entries(h) -> Array:
	match modal:
		"pets": return h.s.friends.map(func(f): return f.kind)
		"factory": return [1,2]
		"ingredients","charge","capacity","health": return []
	return [modal] if modal in h.s.levels and not _locked(h,modal) and h.s.price(modal)>0 else []

func labels(h) -> Array:
	if modal:
		return ["Indietro"]+_entries(h)
	var result := ACTIONS.duplicate()
	result[1] = h.chart.Text.line(("TRAINING_TAKEOFF" if h.tutorial.battery_charged else "ORBIT_TRIAL") if h.tutorial else "ORBIT_LAUNCH")
	return result

func button(i: int) -> Rect2:
	if modal:
		if i==0:
			return Rect2(530,530,220,46)
		if modal in ["cargo","team"]:
			return Rect2(400,370,480,60)
		if modal=="pets":
			return Rect2(300+(i-1)%2*345,211+floori((i-1)/2.)*130,335,120)
		return Rect2(400,324+(i-1)*74,480,60)
	var r: Rect2 = AREAS[i]
	return Rect2(r.position*SCALE,r.size*SCALE)

func hit(i: int, point: Vector2, capacity: int) -> bool:
	if not modal and ACTIONS[i] in ["pets","team"]:
		for slot in 3:
			if Rect2(301-130*slot,426,124,126).has_point(point/SCALE):
				return (i==TEAM) == (slot>=capacity)
	return button(i).has_point(point)

func navigate(h, direction: Vector2) -> int:
	var footer := [1,4,0]
	if not modal and h.selected in footer and direction.x:
		return footer[posmod(footer.find(h.selected)+int(direction.x),footer.size())]
	var origin := button(h.selected).get_center()
	var best: int = h.selected
	var score := INF
	for i in labels(h).size():
		var delta := button(i).get_center()-origin
		var forward := delta.dot(direction)
		if forward<10. or forward<absf(delta.cross(direction))*.55: continue
		var distance := forward+absf(delta.cross(direction))*2.
		if distance<score:
			score = distance
			best = i
	return best

func _locked(h, tool: String) -> bool:
	if tool in ["robbie","cargo","team"]: return h.tutorial!=null
	return h.page!="lab"

func activate(g, i: int) -> void:
	var h = g.hud
	var s = g.s
	message = ""
	if not modal:
		focus = i
		match ACTIONS[i]:
			"outside": g._start_passage(false)
			"launch":
				if h.tutorial and not g.ocra_departed and h.tutorial.battery_charged and g.depart_ocra.is_valid():
					g.depart_ocra.call_deferred()
				else:
					g._launch_to_chart()
			"chart":
				inspecting = true
				h.chart.begin(g._chart_planet())
				h.chart.landed = true
				h.chart.local_action_enabled = true
				h.chart.completion[g._chart_planet()] = g._chart_completion()
				h.page = "chart"
				h.selected = 1+h.chart.start
			"lamp":
				var row: int = h.belt_items().find("lamp")
				if h.tutorial:
					h.notice = "Completa l’addestramento per modificare l’equipaggiamento."
				elif row<0:
					h.notice = "Trova il gadget e portalo a bordo per aumentare la portata della luce."
				else:
					var slot: int = s.belt.slots.find("lamp")
					if slot<0:
						for j in SLOT_IDS.size():
							if s.belt.unlocked[j] and not s.belt.slots[j]:
								slot = j
								break
					h.Lab.open(h,maxi(slot,0))
					h.selected = row+1
					h.Lab._scroll(h,row)
			"belt","order":
				if h.tutorial:
					h.notice = "Completa l’addestramento per modificare l’equipaggiamento."
				elif i in SLOT_IDS:
					h.Lab.open(h,SLOT_IDS.find(i))
				else:
					h.page = "order"
					h.selected = 1
			_:
				modal = ACTIONS[i]
				h.selected = 0
	elif i==0:
		modal = ""
		h.selected = focus
	else:
		var key = _entries(h)[i-1]
		match modal:
			"pets":
				if not s.aboard.has(key):
					message = "Porta questa creatura a bordo per studiarla."
				elif s.studied.has(key):
					if s.squad.size()>=s.levels.team and not s.squad.has(key):
						message = "Libera un posto o sblocca il successivo." if s.price("team")>0 else "Libera un posto in squadra."
					else:
						s.toggle_companion(key)
				elif not s.study(key):
					message = Rush.Gems.missing(Rush.STUDY_COST-s.diamond_balance)
			"factory":
				if h.page!="lab":
					message = "I gas speciali non sono disponibili in questa missione."
				elif s.convert_gas(key):
					h.advice.prepared = key
					message = "Bomba pronta!"
					g.audio.play("upgrade")
				elif s.gas_bank[key]<Rush.FULL_VIAL:
					message = "Serve una boccetta piena."
				else:
					message = Rush.Gems.missing(Rush.GAS_COST-s.diamond_balance)
			_:
				if s.upgrade(key):
					message = "Potenziamento installato"
					h.selected = 0
				else:
					message = Rush.Gems.missing(s.price(key)-s.diamond_balance)
		g.consume()
	h.queue_redraw()

func _art(h, r: Rect2, tint := Color.WHITE) -> void:
	h.draw_texture_rect_region(ART,r,r,tint)

func _text(h, text: String, p: Vector2, width: float, px := 21, tint := Color.WHITE) -> void:
	while px>12 and h.font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>width:
		px -= 1
	h.title(text,p,px,tint,0,false)

func _frame(h, r: Rect2, color := CYAN) -> void:
	h.box(r,16,color)
	h.box(r.grow(-2.5),14,DARK)

func _level(h, p: Vector2, count: int, maximum: int, size: float, tint := CYAN) -> void:
	for i in maximum:
		var r := Rect2(p+Vector2(i*(size+4),0),Vector2.ONE*size)
		h.box(r,4,tint if i<count else Color("598199"))
		h.box(r.grow(-1.5),3,tint if i<count else Color("102b41"))
		h.draw_rect(Rect2(r.position+Vector2(3,2),Vector2(size-6,2)),Color(1,1,1,.4 if i<count else .12))

func draw(h) -> void:
	var s = h.s
	h.draw_set_transform(Vector2.ZERO,0.,SCALE)
	# Illustrazioni del pannello di bordo.
	_art(h,Rect2(0,97,1672,844))
	h.draw_rect(Rect2(0,0,1672,98),Color("020e1c"))
	h.draw_rect(Rect2(0,97,319,11),Color("020e1c"))
	h.draw_polyline(PackedVector2Array([Vector2(0,108),Vector2(306,108),Vector2(320,97)]),CYAN,2.,true)
	h.draw_line(Vector2(320,97),Vector2(1672,97),CYAN,2.)
	# Ricopri le vecchie diramazioni della plancia con la sua stessa griglia.
	for x in [388,628,868]:
		var width := minf(240,1100-x)
		h.draw_texture_rect_region(ART,Rect2(x,147,width,136),Rect2(610,302,width,136))
	h.draw_texture_rect_region(ART,Rect2(688,283,222,225),Rect2(605,300,222,144))
	# Copri la didascalia del pilota incorporata nell’illustrazione.
	h.draw_texture_rect_region(ART,Rect2(390,284,224,38),Rect2(610,284,224,38))
	# Ripulisci il vecchio pilota conservando il reticolo della plancia.
	for y in [322,432,542]:
		h.draw_texture_rect_region(ART,Rect2(426,y,262,110),Rect2(1122,696,262,110))
	var trunk := 751.
	var gold := Color("ffce4d")
	h.draw_polyline(PackedVector2Array([Vector2(662,488),Vector2(trunk-12,488),Vector2(trunk,476),Vector2(trunk,AREAS[6].get_center().y)]),gold,5.,true)
	h.draw_polyline(PackedVector2Array([Vector2(534,528),Vector2(569,528),Vector2(596,555),Vector2(690,555)]),CYAN,4.,true)
	var card: Rect2 = AREAS[LAMP]
	h.draw_polyline(PackedVector2Array([Vector2(630,430),Vector2(630,411),Vector2(660,381)]),gold,3.,true)
	_frame(h,card,gold)
	var status := "Da scoprire"
	if h.tutorial:
		status = "Bloccata"
	elif s.belt.slots.has("lamp"):
		status = "Montata · Lv %d"%s.belt.levels.lamp
	elif s.belt.found.has("lamp"):
		status = "A bordo"
	_text(h,Rush.Belt.RECIPES.lamp.name.to_upper(),card.get_center()-Vector2(0,16),132,19,gold)
	_text(h,status,card.get_center()+Vector2(0,14),132,18,CYAN)
	h.box(Rect2(1224,826,98,63),8,DARK)
	h.draw_texture_rect(SUIT,Rect2(1250,825,50,65),false)
	for i in range(6,9):
		var junction := Vector2(trunk,AREAS[i].get_center().y)
		var color: Color = h.YELLOW if h.selected==i and not modal else CYAN
		h.draw_line(junction,Vector2(AREAS[i].position.x,junction.y),color,4.,true)
		h.draw_circle(junction,8,color)
		h.draw_circle(junction,3,Color.WHITE)
	var center: Vector2 = AREAS[BUBBLES].get_center()
	_text(h,"TRASPORTO",center-Vector2(0,59),235,22)
	var zoom := 1.8
	h.draw_set_transform((center-Vector2(311,35)*zoom)*SCALE,0.,SCALE*zoom)
	h.draw_bubbles(true)
	h.draw_set_transform(Vector2.ZERO,0.,SCALE)
	# Le bande con valori variabili sono ricostruite dal modello.
	for j in TOOLS.size():
		var tool: String = TOOLS[j]
		var r: Rect2 = AREAS[6+j]
		var locked := _locked(h,tool)
		var tint: Color = h.YELLOW if h.selected==6+j else (Color("84a6bd") if locked else CYAN)
		_frame(h,r,tint)
		var icon := Rect2(r.position+Vector2(11,10),Vector2(60,56))
		var source := Rect2([411,644,883][j],167,60,56)
		h.draw_texture_rect_region(ART,icon,source,Color(.65,.72,.8) if locked else Color.WHITE)
		_text(h,["RAGGIO","LANCIABOMBE","ASPIRAGAS"][j],r.position+Vector2(125,24),102,18)
		if locked:
			var unavailable: bool = tool=="vacuum"
			_text(h,"Da scoprire" if unavailable else "Liv. %d"%s.levels[tool],r.position+Vector2(124,50),99,17,tint)
			h.draw_texture_rect_region(ART,Rect2(r.end-Vector2(41,58),Vector2(31,35)),Rect2(255,169,31,35))
		else:
			_level(h,r.position+Vector2(79,44),s.levels[tool],4,15,tint)
			h.box(Rect2(r.end-Vector2(43,55),Vector2(33,33)),9,tint)
			h.title("+",r.end-Vector2(26,39),26,DARK)
	h.draw_texture_rect_region(ART,Rect2(66,145,240,100),Rect2(616,321,240,100))
	var robbie: Rect2 = AREAS[17]
	_frame(h,robbie)
	var portrait = h.comms.portraits.get(&"ROBBIE")
	if portrait:
		h.draw_texture_rect(portrait,Rect2(robbie.position+Vector2(7,7),Vector2(63,63)),false)
	_text(h,"ROBBIE",robbie.position+Vector2(120,23),96,19)
	_level(h,robbie.position+Vector2(79,44),s.levels.robbie,4,15)
	h.box(Rect2(robbie.end-Vector2(43,55),Vector2(33,33)),9,CYAN)
	h.title("+",robbie.end-Vector2(26,39),26,DARK)
	var battery = h.chart.battery
	h.draw_rect(Rect2(1395,164,232,50),DARK)
	_level(h,Vector2(1401,174),battery.charge,battery.capacity,21,Color("c4fa30"))
	h.title(battery.gauge(),Vector2(1593,185),29)
	h.draw_rect(Rect2(1290,426,161,39),DARK)
	_level(h,Vector2(1306,434),1,4,25)
	# Ripristina la griglia sotto i compagni, senza le bolle della vecchia plancia.
	h.draw_texture_rect_region(ART,Rect2(41,422,383,137),Rect2(1068,690,383,112))
	for i in 3:
		var c := Vector2(362-130*i,480)
		var locked: bool = i>=s.levels.team
		var tint := Color("7093ad") if locked else CYAN
		h.draw_line(c+Vector2(-48,54),c+Vector2(48,54),tint,3.)
		h.box(Rect2(c-Vector2(15,-40),Vector2(30,28)),6,tint)
		h.title(str(i+1),c+Vector2(0,54),19,DARK)
		if locked:
			h.draw_texture_rect_region(ART,Rect2(c-Vector2(16,35),Vector2(32,36)),Rect2(255,169,31,35))
			h.title("%d blu"%Rush.TEAM_COSTS[i-1],c+Vector2(0,20),18,h.YELLOW,0,false)
		elif i<s.squad.size():
			var kind = s.squad[i]
			if Rush.NAMES.has(kind):
				h.draw_texture_rect(Visuals.texture("pet:"+kind),Rect2(c-Vector2(50,53),Vector2(100,100)),false)
			else:
				_text(h,Rush.NAMES[kind],c,86,17)
		else:
			h.title("+",c,36,CYAN)
	# Copri il titolo e il vecchio pulsante illustrato con la griglia del disegno.
	h.draw_texture_rect_region(ART,Rect2(700,581,134,30),Rect2(700,360,134,30))
	for y in [610,705]:
		h.draw_texture_rect_region(ART,Rect2(583,y,405,95),Rect2(1122,702,405,95))
	h.draw_texture_rect(SUIT,Rect2(425,314,260,340),false)
	_text(h,"GADGETS",Vector2(767,594),131,24)
	for i in 3:
		var slot: Rect2 = AREAS[SLOT_IDS[i]]
		_frame(h,slot)
		var item: String = s.belt.slots[i]
		if not s.belt.unlocked[i]:
			h.draw_texture_rect_region(ART,Rect2(slot.get_center()-Vector2(16,25),Vector2(32,36)),Rect2(255,169,31,35))
			h.title("%d blu"%Rush.Belt.SLOT_COST[i],slot.get_center()+Vector2(0,31),17,h.YELLOW,0,false)
		elif item:
			h.draw_texture_rect(h.belt_icons[item],Rect2(slot.get_center()-Vector2(31,34),Vector2(62,62)),false)
			if item=="recall":
				h.title("%d/3"%s.belt.charges,slot.get_center()+Vector2(0,34),18)
		else:
			h.title("+",slot.get_center(),32,Color("4386a5"))
		h.title(Rush.Belt.PAD[i] if h.pad else Rush.Belt.KEYS[i],slot.position+Vector2(20,19),19,h.CREAM)
	_frame(h,AREAS[3])
	_text(h,"ORDINE ARMI",AREAS[3].get_center(),194)
	if h.tutorial and not h.tutorial.battery_charged:
		h.draw_rect(Rect2(181,833,181,49),DARK)
		_text(h,"DECOLLA",Vector2(271,849),168,24)
		_text(h,"Prova in orbita",Vector2(271,872),168,17,CYAN)
	if not modal and h.page!="belt":
		var r: Rect2 = AREAS[h.selected]
		var edge := r.grow(4)
		var a := edge.position
		var b := edge.end
		var x := Vector2(16,0)
		var y := Vector2(0,16)
		var corner := Vector2(b.x,a.y)
		var left := Vector2(a.x,b.y)
		h.draw_polyline(PackedVector2Array([a+x,corner-x,corner+y,b-y,b-x,left+x,left-y,a+y,a+x]),h.YELLOW,3.,true)
	h.draw_set_transform(Vector2.ZERO)
	h._health_bar()
	h._collection()
	_text(h,h.notice,Vector2(640,614),1030,15,CYAN)
	if h.tutorial or s.expedition_enabled:
		var goal: int = h.Tutorial.BLUE_GOAL if h.tutorial else Rush.Expedition.GOAL
		var done: bool = h.tutorial.battery_charged if h.tutorial else s.expedition_returned
		h.jewel(Vector2(480,42),13.,1.1,"blue")
		_text(h,"Obiettivo raggiunto" if done else "%d / %d"%[s.blue_available,goal],Vector2(590 if done else 546,42),176,18,CYAN)
	if modal:
		_popup(h)

func _popup(h) -> void:
	var s = h.s
	h.draw_rect(Rect2(0,0,1280,720),Color("000815cf"))
	_frame(h,Rect2(270,123,740,475))
	var caption: String = "Robbie" if modal=="robbie" else Rush.TOOLS.get(modal,"")
	var info := ""
	var detail := ""
	var entries := _entries(h)
	match modal:
		"team","cargo":
			var team := modal=="team"
			caption = "Squadra" if team else "Bolle di trasporto"
			info = "I compagni volano liberi dietro di te e ti aiutano in missione." if team else "Porta a bordo creature appena trovate, gadget, ingredienti e gas."
			if h.tutorial:
				detail = "Potrai sbloccare altri posti dopo l’addestramento."
			elif entries.is_empty():
				detail = "Tutti i posti sono sbloccati." if team else "Tutte le bolle sono disponibili."
			else:
				detail = "Potrai portare %d compagni in missione."%(s.levels.team+1) if team else "Potrai trasportare %d carichi insieme."%(s.levels.cargo+1)
		"charge":
			caption = "Ricarica"
			info = "Raccogli 8 diamanti blu e rientra a bordo." if h.tutorial and not h.tutorial.battery_charged else "La batteria si ricarica automaticamente."
			detail = "Decollo e atterraggio sullo stesso pianeta sono gratuiti."
		"capacity":
			caption = "Potenzia batteria"
			info = "Autonomia massima" if h.chart.level==h.chart.Battery.CAPACITIES.size() else "Prossimo livello   ·   Rotte fino a %d cariche"%h.chart.Battery.CAPACITIES[h.chart.level]
			detail = "Costo del potenziamento da definire." if h.chart.level<h.chart.Battery.CAPACITIES.size() else ""
		"health":
			caption = "Rigenera cuori"
			info = "Al rientro la nave completa il cuore parzialmente pieno."
			detail = "I cuori vuoti restano vuoti. Potenziamento da definire."
		"pets":
			caption = "Creature"
			if entries.is_empty(): info = "Nessuna creatura da studiare in questa missione."
		"factory":
			caption = "Fabbrica bombe"
			info = "Una boccetta piena e %d diamanti blu per bomba."%Rush.GAS_COST
		"ingredients":
			caption = "Laboratorio ingredienti"
			for kind in Rush.INGREDIENTS:
				info += ("     " if not info.is_empty() else "")+"%s × %d"%[Rush.INGREDIENTS[kind],s.stored_ingredients.get(kind,0)]
			detail = "Succo di liana affamata · Viridia · Raccolta in preparazione"
		_:
			info = "Livello %d   ·   "%s.levels[modal]+s.tool_info(modal)
			if modal=="robbie" and not _locked(h,modal):
				detail = "Entro 1 m da Robbie, senza attraversare le rocce."
				info = "Prossimo livello   ·   "+s.tool_info(modal)
			if _locked(h,modal):
				info = "Potenziamento non disponibile in questa missione."
			elif entries.is_empty():
				info = "Livello massimo"
	_text(h,caption.to_upper(),Vector2(640,166),650,30,CYAN)
	_text(h,info,Vector2(640,260),665,21)
	_text(h,detail,Vector2(640,314),665,18,h.CREAM)
	for i in entries.size():
		var key = entries[i]
		var r := button(i+1)
		var c := r.get_center()
		_frame(h,r,h.YELLOW if h.selected==i+1 else Color("367794"))
		match modal:
			"pets":
				var studied: bool = s.studied.has(key)
				var action := "Da recuperare"
				if studied:
					action = "Lascia a bordo" if s.squad.has(key) else "Aggiungi alla squadra"
				elif s.aboard.has(key):
					action = "Studia   ·   %d blu"%Rush.STUDY_COST
				if s.aboard.has(key) and Rush.NAMES.has(key):
					h.draw_texture_rect(Visuals.texture("pet:"+key),Rect2(r.position+Vector2(14,7),Vector2(41,41)),false)
				_text(h,Rush.NAMES[key] if s.aboard.has(key) else "Da trovare",c-Vector2(0,33),221,21)
				_text(h,s.ability(key) if studied else "Abilità sconosciuta",c,310,16,h.CREAM)
				_text(h,action,c+Vector2(0,34),310,17,CYAN)
			"factory":
				_text(h,"%s   ·   %d%%   ·   Fabbrica   ·   Scorta ×%d"%["Verde" if key==1 else "Fucsia",s.gas_bank[key],s.gas_ammo[key]],c,445,20,CYAN)
			"team","cargo":
				_text(h,"Sblocca %s %d   ·   %d blu"%["posto" if modal=="team" else "bolla",s.levels[modal]+1,s.price(modal)],c,445,20,CYAN)
			_:
				_text(h,"Potenzia a livello %d   ·   %d blu"%[s.levels[key]+1,s.price(key)],c,445,20,CYAN)
	if modal not in ["charge","capacity","health","ingredients"]:
		_text(h,"Saldo disponibile   ·   %d blu"%s.diamond_balance,Vector2(640,482),650,16,h.CREAM)
	_text(h,message,Vector2(640,508),666,17,h.YELLOW)
	_frame(h,button(0),h.YELLOW if h.selected==0 else CYAN)
	_text(h,"Indietro",button(0).get_center(),190)
