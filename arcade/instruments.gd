extends "res://arcade/sparks.gd"

const Icons = preload("res://scripts/data/item_icon_catalog.gd")
const NAVY := Color("102541")
const INK := Color("07172b")
const CREAM := Color("fff3d4")
const YELLOW := Color("ffd461")
const COLLECTION := Rect2(945,17,316,93)
const ROBBIE_SECONDS := 4.5
var font := SystemFont.new()
var heavy := SystemFont.new()
var ray_icon: Texture2D
var ladder_icon: Texture2D
var tool_icons := {}
var gas_icon: Texture2D
var drop_icon: Texture2D
var air_icon: Texture2D
var page := ""
var notice := ""
var sonar_icon: Texture2D
var paused := false
var in_transit := false
var pad := false
var muted := false
var toast := ""
var toast_time := 0.0
var robbie_time := 0.
var hi_score := 0
var started := false
var hint_time := 0.0
var pointer := Vector2.ZERO
var pointing := false
var selected := 0

func _ready() -> void:
	super()
	font.font_names = PackedStringArray(["Segoe UI","DejaVu Sans"])
	font.font_weight = 700
	heavy.font_names = PackedStringArray(["Segoe UI Black","Arial Black","DejaVu Sans"])
	heavy.font_weight = 900
	heavy.font_italic = true
	sonar_icon = Icons.texture("biosonar")
	ray_icon = Icons.texture("arc_ray")
	ladder_icon = Icons.texture("ladder")
	gas_icon = Icons.texture("gas")
	drop_icon = Icons.texture("water")
	air_icon = Icons.texture("air_supply")
	for tool in Rush.TOOLS:
		tool_icons[tool] = Icons.texture(Rush.TOOL_ICONS[tool])

func title(text: String, p: Vector2, px: int, color := Color.WHITE, outline := 0, bold := true) -> void:
	var face := heavy if bold else font
	var origin := p + Vector2(-face.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*.5,(face.get_ascent(px)-face.get_descent(px))*.5)
	if outline:
		draw_string_outline(face,origin,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,outline,INK)
	draw_string(face,origin,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func box(rect: Rect2, radius: float, color: Color) -> void:
	var a := radius
	var b := rect.size.x-a
	var c := rect.size.y-a
	var vertices := PackedVector2Array()
	var corners := [Vector2(b,a),Vector2(b,c),Vector2(a,c),Vector2(a,a)]
	for i in 4:
		for j in 9:
			vertices.append(rect.position+corners[i]+Vector2.from_angle(PI*.5*(i-1+j/8.0))*radius)
	fill_shape(vertices,color)
	stroke(vertices+PackedVector2Array([vertices[0]]),color,1.05)

func panel(rect: Rect2, r: float) -> void:
	box(Rect2(rect.position+Vector2(0,4),rect.size),r,Color("060d2993"))
	box(rect,r,Color("ffcc83"))
	box(rect.grow(-1),r-1,CREAM)
	box(rect.grow(-3),r-3,INK)
	box(rect.grow(-5),r-5,NAVY)

func heart(p: Vector2, filled: bool) -> void:
	var shape := PackedVector2Array()
	for i in 41:
		var a := TAU*i/40
		shape.append(p+Vector2(pow(sin(a),3)*16,-(13*cos(a)-5*cos(2*a)-2*cos(3*a)-cos(4*a))))
	fill_shape(shape, Color("ff5251") if filled else Color("273d52"))
	stroke(shape, Color("ffad84") if filled else Color("496177"),1.7)
	if filled:
		stroke_arc(p+Vector2(-7.3,-4.5),5.2,3.55,5.25,10,Color("ffedce"),2.8)

func helmet(p: Vector2) -> void:
	var tint := s.suit_tint()
	var shell := Color("ffad0b").lerp(Color(tint,1.),tint.a)
	disc(p,41,CREAM)
	disc(p,38,INK)
	disc(p,33,Color("b94c14").lerp(shell.darkened(.42),tint.a))
	disc(p-Vector2(0,3),31,shell)
	stroke_arc(p-Vector2(0,1),30,3.28,5.35,22,Color("ffe579").lerp(shell.lightened(.55),tint.a),3.6)
	box(Rect2(p+Vector2(-22,-17),Vector2(52,42)),18,Color("8e4214").lerp(shell.darkened(.53),tint.a))
	box(Rect2(p+Vector2(-20,-16),Vector2(49,38)),17,Color("052040"))
	box(Rect2(p+Vector2(-16,-13),Vector2(41,25)),12,Color("065178"))
	box(Rect2(p+Vector2(-15,-11),Vector2(36,6)),3,Color("25cdf3"))
	box(Rect2(p+Vector2(-11,-10),Vector2(15,4)),2,Color.WHITE)
	disc(p+Vector2(17,9),3,MINT)
	disc(p+Vector2(2,-23),10,Color("974a15"))
	disc(p+Vector2(2,-23),8,YELLOW)
	disc(p+Vector2(2,-23),5,Color.WHITE)

func _collection() -> void:
	panel(COLLECTION,24)
	title("LUMEN",Vector2(1002,42),16,MINT,0,false)
	title(str(s.gems).pad_zeros(2),Vector2(1072,41),27 if s.gems<100 else 20)
	title("/%d"%Rush.GOAL,Vector2(1120,43),17,MINT,0,false)
	segment(Vector2(1148,31),Vector2(1148,54),Color("375774"),1.5)
	for i in 3:
		var p := Vector2(1167+i*16,43)
		var color := YELLOW if i<s.joined.size() else Color("8494ac")
		disc(p,5.6,color)
		if i<s.joined.size():
			sparkle(p,4.2,Color.WHITE)
	title("%d/3"%s.joined.size(),Vector2(1229,42),16,CREAM)
	segment(Vector2(961,63),Vector2(1245,63),Color("375774"),1.5)
	var x := 968.
	for kind in s.gem_counts:
		var count: int = s.gem_counts[kind]
		jewel(Vector2(x,84),11.5,1.1,kind)
		var size := 18 if count<100 else (14 if count<1000 else 11)
		title(str(count),Vector2(x+28,83),size,Color.WHITE if count>0 else Color("a4bfd6"))
		x += 60.

func _draw() -> void:
	if not s:
		return
	super()
	if in_transit:
		return
	if pointing and not paused and not s.ended:
		stroke_arc(pointer,9,0,TAU,24,INK,4)
		stroke_arc(pointer,9,0,TAU,24,CREAM,2)
		disc(pointer,2,YELLOW)
	panel(Rect2(24,18,214,65),30)
	helmet(Vector2(54,50))
	for i in 3:
		heart(Vector2(117+i*42,41), i<s.hearts)
	for i in 5:
		var r := Rect2(102+i*24,64,21,9)
		box(r,3,Color("2e4862"))
		var pct := clampf(5*s.fuel-i,0,1)
		if pct > 0.08:
			r.size.x *= pct
			box(r,minf(3,r.size.x*.4),MINT)
	_collection()
	if not s.ended and not paused:
		guidance()
		if s.rock_hint_time>0.:
			var tag := (screen(s.rock_hint_at)-Vector2(0,51)).clamp(Vector2(154,125),Vector2(1096,559))
			var w := font.get_string_size(s.rock_hint,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+26.
			box(Rect2(tag-Vector2(w*.5,15),Vector2(w,30)),13,INK)
			title(s.rock_hint,tag-Vector2(0,1),15,YELLOW,0,false)
		if (s.washing and s.stain>0.) or clean_time>0.:
			_wash_feedback()
		elif s.stain>0:
			_stain_meter()
		if s.oxygen<1. or s.submerged:
			_air_meter()
		if s.submerged and s.oxygen<=Rush.AIR_WARNING:
			_robbie_warning("Manca l’ossigeno!","Nuota verso la superficie","o cerca una sacca d’aria.")
		elif robbie_time>0. and not s.washing:
			_robbie_warning("Jetpack intasato!","Spinge meno e consuma di più.","Lava la tuta sotto una cascata.")
		var p := Vector2(57,659)
		panel(Rect2(18,620,78,78),39)
		draw_texture_rect(drop_icon if s.swimming else ray_icon,Rect2(p-Vector2(30,31),Vector2(60,60)),false)
		panel(Rect2(94,637,107,54),26)
		orb(Vector2(121,663),16,0.2)
		title("x%d"%s.bombs,Vector2(165,662),24)
		if s.bombs+s.placed.size()<s.MAGAZINE:
			stroke_arc(Vector2(121,663),21,-PI/2,-PI/2+TAU*s.recharge/s.refill_seconds(),30,MINT,3)
		var keys := [[185,"B"]]
		if not s.swimming:
			panel(Rect2(207,637,54,54),26)
			draw_texture_rect(ladder_icon,Rect2(213,641,42,42),false)
			keys.append([245,"Y" if pad else "L"])
			keys.append([77,"X" if pad else "F"])
		for a in keys:
			box(Rect2(a[0]-11,678,23,22),6,CREAM)
			title(a[1],Vector2(a[0],688),15,NAVY,0,false)
		if s.boost_wait>0:
			stroke_arc(Vector2(57,659),34,-PI/2,-PI/2+TAU*(1-s.boost_wait/0.95),36,MINT,3)
		if s.near_gate>=0:
			hint(s.gate_hint(),YELLOW)
		elif s.at_ship() and not started:
			hint("↓  Scendi dalla scala     ← →  Esplora     View  Laboratorio" if pad else "↓  Scendi dalla scala     ← →  Esplora     E  Laboratorio",YELLOW)
		elif s.at_ship():
			hint("View    Laboratorio di bordo" if pad else "E    Laboratorio di bordo   ·   Studio e potenziamenti",YELLOW)
		elif s.acid>0 and s.placed.is_empty():
			if s.swimming:
				hint("Acido!   Risali con A   •   Solo bombe  B" if pad else "Acido!   Spazio  Risali    •    Solo bombe  B",Rush.GAS_TINT[s.acid])
			else:
				hint("Acido sugli stivali! Cerca una cascata",Rush.GAS_TINT[s.acid])
		elif s.swimming and not s.placed.is_empty():
			hint("LB    Fai esplodere le bombe" if pad else "Q  /  Invio    Fai esplodere le bombe",YELLOW)
		elif s.swimming:
			hint("Nuota con la leva sinistra   •   Solo bombe  B" if pad else "WASD  Nuota    •    Spazio  Risali    •    Solo bombe  B",MINT)
		elif s.washing and s.stain>0.0:
			hint("Resta sotto la cascata per pulire la tuta",MINT)
		elif toast_time>0:
			hint(toast,YELLOW)
		elif not s.placed.is_empty():
			hint("LB    Fai esplodere le bombe" if pad else "Q  /  Invio    Fai esplodere le bombe",YELLOW)
		elif not started or hint_time<5:
			hint("X  Fulmini     B  Piazza bomba     A  Jetpack     RB  Scatto" if pad else "WASD  Muovi     F  Fulmini     B  Piazza bomba     Spazio  Jetpack     Maiusc  Scatto")
		elif hint_time < 10:
			hint("Trova 3 amici e raccogli %d Lumen su %s"%[Rush.GOAL,s.world.planet],YELLOW)
		elif s.has_ladder():
			hint("Sali o scendi dalla scala con ↑ e ↓")
		title("MENU" if pad else "ESC   Pausa",Vector2(1201,679),16,CREAM,4,false)
	else:
		menu()

func _stain_meter() -> void:
	var tint: Color = Rush.GAS_TINT[s.chemical]
	# Pulse the frame and fill without changing the level or hiding the number.
	var pulse := .5+.5*cos(s.time*TAU*1.2)
	var frame := Rect2(20,99,216,39)
	box(frame.grow(2.+3.*pulse),22,Color(tint,.08+.35*pulse))
	box(frame,19,tint.lerp(Color.WHITE,pulse*.55))
	box(frame.grow(-3),16,INK)
	draw_texture_rect(gas_icon,Rect2(25,103,31,31),false)
	title("Tuta",Vector2(76,118),15,CREAM,0,false)
	var bar := Rect2(101,113,76,11)
	box(bar.grow(2),7,INK.lerp(tint,.12+.68*pulse))
	box(bar,5,Color("2e4862"))
	bar.size.x = maxf(2.,bar.size.x*s.stain)
	box(bar,minf(5.,bar.size.x*.5),tint.lerp(Color.WHITE,.58*pulse))
	title("%d%%"%ceili(s.stain*100),Vector2(204,118),15,tint,0,false)

func _air_meter() -> void:
	var y := 167. if s.stain>0. else 118.
	var tint := MINT if s.oxygen>Rush.AIR_WARNING else Color("ff775d").lerp(CREAM,.5+.5*sin(s.time*8.))
	box(Rect2(20,y-19,216,38),18,tint)
	box(Rect2(23,y-16,210,32),15,INK)
	draw_texture_rect(air_icon,Rect2(26,y-15,30,30),false)
	title("Aria",Vector2(76,y),15,CREAM,0,false)
	box(Rect2(101,y-5,76,10),5,Color("2e4862"))
	if s.oxygen>0.:
		box(Rect2(101,y-5,76*s.oxygen,10),minf(5.,38.*s.oxygen),tint)
	title("%d%%"%maxi(1 if s.oxygen>0. else 0,roundi(s.oxygen*100)),Vector2(204,y),15,tint,0,false)

func _robbie_warning(heading: String, first: String, second: String) -> void:
	var bot := screen(s.buddy)
	var hero := screen(s.pos)
	var side := clampf((bot.x-hero.x)/80.,-1.,1.)
	var p := bot+Vector2(68.*side,-95.)
	var covers_hero := absf(p.x-hero.x)<148. and absf(p.y-hero.y)<96.
	var radio := s.world.solid(s.buddy) or not Rect2(152,172,976,415).has_point(p) or covers_hero
	if radio:
		p = Vector2(158,269 if s.oxygen<1. and s.stain>0. else 215)
	var bounds := Rect2(p-Vector2(138,44),Vector2(276,88))
	var paper := Color("fff7de")
	box(bounds.grow(3),21,INK)
	if not radio:
		var tail := Vector2(bot.x,bounds.end.y)
		fill_shape([tail+Vector2(-16,0),tail+Vector2(16,0),tail+Vector2(0,27)],INK)
		fill_shape([tail+Vector2(-13,-3),tail+Vector2(13,-3),tail+Vector2(0,21)],paper)
	box(bounds,18,paper)
	var label := p-Vector2(76,44)
	box(Rect2(label-Vector2(44,12),Vector2(88,24)),12,INK)
	title("ROBBIE",label,14,MINT,0,false)
	title(heading,p-Vector2(0,20),18,INK,0,false)
	title(first,p+Vector2(0,2),16,INK,0,false)
	title(second,p+Vector2(0,24),16,Color("075466"),0,false)

func _wash_feedback() -> void:
	var p := screen(s.pos)
	var progress := 1.-s.stain
	var tag := p+Vector2(0,-69)
	var complete := clean_time>0.
	if complete:
		tag.y -= (1.-clean_time)*15.
	else:
		# A band of glints rinses down the suit with the actual wash progress.
		var line := p+Vector2(0,lerpf(-34.,34.,progress))
		for i in 5:
			var glint := line+Vector2((i-2)*13.,4.*sin(s.time*17.+i))
			halo(glint,14,Color(MINT,.52))
			sparkle(glint,4.+2.*sin(i+s.time*14.),Color.WHITE)
	box(Rect2(tag-Vector2(62,16),Vector2(124,32)),15,INK)
	draw_texture_rect(drop_icon,Rect2(tag+Vector2(-58,-12),Vector2(24,24)),false)
	if complete:
		title("Tuta pulita!",tag+Vector2(10,0),15,MINT,0,false)
	else:
		title("Pulizia %d%%"%floori(progress*100),tag+Vector2(10,-3),14,CREAM,0,false)
		segment(tag+Vector2(-30,8),tag+Vector2(50,8),Color("365673"),4)
		segment(tag+Vector2(-30,8),tag+Vector2(-30+80*progress,8),MINT,4)

func hint(text: String, color := CREAM) -> void:
	var w := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+46
	box(Rect2(640-w*.5,650,w,40),18,Color("0a1a31ec"))
	title(text,Vector2(640,669),17,color,0,false)

func guidance() -> void:
	var placed: Array[Vector2] = []
	if s.submerged and s.oxygen<=Rush.AIR_WARNING:
		return
	if s.stain>0. and not s.washing:
		var close := INF
		var point := Vector2.ZERO
		for fall in s.world.falls:
			var d := s.pos.distance_to(fall.get_center())
			if d<close:
				close = d
				point = screen(fall.get_center())
		if Rect2(75,100,1130,505).has_point(point):
			title("Cascata",point-Vector2(0,40),16,MINT,4,false)
		else:
			_marker(point,close,"Cascata",MINT,placed)
		if s.submerged:
			return
	var hatch := Vector2(Rush.Burrow.SHAFT,Rush.HALF.y)
	if s.joined.size()>s.aboard.size() and not Rect2(40,74,1200,566).has_point(screen(hatch)):
		_marker(screen(hatch),s.pos.distance_to(hatch),"Nave",Color("a7a5ff"),placed)
	if not s.joined.has("echofin") and not s.known_gates.is_empty() and not s.lake_open():
		var target := s.gate_target()
		if not Rect2(48,100,1184,490).has_point(screen(target)):
			_marker(screen(target),s.pos.distance_to(target),"Varco",MINT,placed)
		elif s.near_gate<0:
			title("Varco",screen(target)-Vector2(0,66),16,MINT,4,false)
	for f in s.signals():
		var at := screen(f.p)
		var label: String = Rush.NAMES[f.kind] if s.levels.sonar>=3 else ""
		if not f.seen:
			# Report a search area, never a pinpoint through rock.
			at = screen(f.p.snapped(Vector2.ONE*4.))
			if Rect2(70,124,1140,463).has_point(at):
				var phase := fposmod(s.time*.72,1.)
				stroke_arc(at,22.+phase*58.,0.,TAU,42,Color(YELLOW,.76*(1.-phase)),2.)
				title(label if label!="" else "Segnale",at-Vector2(0,52),14,YELLOW,3,false)
				continue
		if Rect2(40,74,1200,566).has_point(at):
			if not label.is_empty():
				title(label,at-Vector2(0,74),15,CREAM,4,false)
		else:
			var d := s.pos.distance_to(f.p) if s.levels.sonar>=2 else -1.
			_marker(at,d,label,YELLOW,placed)

func _marker(at: Vector2, distance: float, label: String, tint: Color, placed: Array[Vector2]) -> void:
	var dir := (at-CENTER).normalized()
	var p := CENTER+dir*minf(535/maxf(.001,absf(dir.x)),227/maxf(.001,absf(dir.y)))
	var reserved := COLLECTION.grow(48.)
	if reserved.has_point(p):
		p.y = reserved.end.y
	var anchor := p
	var along := Vector2.RIGHT if absf(p.y-360.)>210. else Vector2.DOWN
	for shift in [0,-1,1,-2,2,-3,3]:
		var trial: Vector2 = anchor+along*shift*100.
		if not Rect2(70,128,1140,479).has_point(trial) or reserved.has_point(trial):
			continue
		if not placed.any(func(q): return q.distance_to(trial)<92.):
			p = trial
			break
	placed.append(p)
	var tri := p+dir*28
	var v := dir.orthogonal()*7
	fill_shape([tri+dir*13,tri-v,tri+v],tint)
	disc(p,24,INK)
	stroke_arc(p,23,0,TAU,32,tint,2)
	if distance<0.:
		draw_texture_rect(sonar_icon,Rect2(p-Vector2.ONE*17,Vector2.ONE*34),false)
	else:
		title("%dm"%ceili(distance),p,14,CREAM,0,false)
	if not label.is_empty():
		title(label,p+Vector2(0,39 if dir.y<.85 else -36),15,CREAM,4,false)

func labels() -> Array:
	if page=="lab":
		return ["Torna alla spedizione"]+s.friends+Rush.TOOLS.keys()
	if page=="planets":
		var options := ["Indietro"]
		for planet in Rush.Burrow.SITES:
			options.append(planet+"    ·    "+Rush.Burrow.SITES[planet])
		return options
	if s.ended:
		var options := ["Rigioca","Cambia pianeta","Campagna classica"]
		if s.won:
			options.push_front("Continua a esplorare")
		return options
	return ["Riprendi","Ricomincia","Audio  ·  " + ("no" if muted else "sì"),"Cambia pianeta","Campagna classica"]

func button(index: int) -> Rect2:
	if page=="lab":
		if index==0:
			return Rect2(448,589,384,43)
		return Rect2(251,171+(index-1)*42+(42 if index>3 else 0),778,38)
	return Rect2(431,355+index*44,418,38)

func _lab() -> void:
	draw_rect(Rect2(0,0,1280,720),Color("040922"))
	panel(Rect2(218,52,844,620),38)
	title("Laboratorio di bordo",Vector2(480,104),32,YELLOW)
	jewel(Vector2(843,104),17,1.)
	title("%d Lumen"%s.lumen,Vector2(932,102),22,MINT)
	title("COMPAGNI    ·    %d in missione"%s.squad.size(),Vector2(442,145),16,MINT,0,false)
	title("STRUMENTI    ·    TUTA    ·    NAVE",Vector2(407,315),16,MINT,0,false)
	title("Prossimo livello",Vector2(614,315),15,MINT,0,false)
	for i in labels().size():
		var rect := button(i)
		var y := rect.get_center().y
		var ink := INK if selected==i else CREAM
		box(rect,16,YELLOW if selected==i else Color("203e5c"))
		if i==0:
			title("Torna alla spedizione",Vector2(640,y-1),18,ink)
			continue
		var item: String
		var info: String
		var action: String
		if i<=s.friends.size():
			var kind: String = s.friends[i-1].kind
			disc(Vector2(281,y),11,INK)
			if s.squad.has(kind):
				sparkle(Vector2(281,y),9,MINT)
			elif s.aboard.has(kind):
				stroke_arc(Vector2(281,y),7,0,TAU,18,MINT,1.8)
				disc(Vector2(279,y-3),1.9,Color.WHITE)
			item = Rush.NAMES[kind] if s.aboard.has(kind) else "???"
			info = "Da trovare"
			action = "—"
			if s.studied.has(kind):
				info = s.ability(kind)
				if kind=="sporello":
					draw_texture_rect(Icons.texture(kind),Rect2(299,y-15,30,30),false)
				action = "Lascia a bordo" if s.squad.has(kind) else "Porta in missione"
			elif s.aboard.has(kind):
				info = "Abilità sconosciuta"
				action = "Studia   ·   %d Lumen"%Rush.STUDY_COST
		else:
			var tool: String = Rush.TOOLS.keys()[i-1-s.friends.size()]
			draw_texture_rect(tool_icons[tool],Rect2(264,y-17,34,34),false)
			var level: int = s.levels[tool]
			item = "%s   %d"%[Rush.TOOLS[tool],level]
			var next := mini(level,3)
			info = {"sonar":Rush.SCANS[next],"magnet":"Raggio %.2f m"%(Rush.MAGNET_RADIUS+next*Rush.MAGNET_STEP),
				"ray":["","Roccia compatta in 3 colpi","Roccia compatta in 2 colpi","Roccia compatta in 1 colpo"][next],
				"filter":"Spore dense  ·  −15% gas e acido" if level==1 and s.world.planet=="Viridia" else "Contaminazione −%d%%"%(15*next),
				"workshop":"Ricarica bombe %.2f s"%(3.7-.45*next)}[tool]
			action = "Potenzia   ·   %d Lumen"%s.price(tool) if s.price(tool)>0 else "Livello massimo"
		title(item,Vector2(393,y-1),17,ink)
		title(info,Vector2(614,y-1),16,ink,0,false)
		title(action,Vector2(893,y-1),16,ink)
	title(notice if not notice.is_empty() else "Lo studio rivela l’abilità. Scegli chi portare in missione.",Vector2(640,568),16,MINT,0,false)
	title("A   Conferma      Menu   Esci" if pad else "↑ ↓   Seleziona      Invio   Conferma      Esc   Esci",Vector2(640,649),14,CREAM,0,false)

func menu() -> void:
	if page=="lab":
		_lab()
		return
	draw_rect(Rect2(0,0,1280,720),Color("060e27a9"))
	panel(Rect2(328,96,624,528),42)
	title(s.world.planet.to_upper()+"    /    "+Rush.Burrow.SITES[s.world.planet].to_upper(),Vector2(640,141),19,MINT,0,false)
	var caption := ("Squadra al completo!" if s.won else "Riproviamo?") if s.ended else "Pausa"
	if page=="planets":
		caption = "Scegli il pianeta"
	title(caption,Vector2(640,194),39,YELLOW,4)
	title("%d punti    •    %d blocchi" % [s.score,s.dug],Vector2(640,242),18,CREAM,0,false)
	if page=="planets":
		title("Scegli dove iniziare una nuova spedizione.",Vector2(640,279),19,MINT,0,false)
		title("Ripartirai senza cristalli, studi o potenziamenti.",Vector2(640,313),16,CREAM,0,false)
	elif s.ended:
		title("%d Lumen     /     %d amici     /     %d blob" % [s.gems,s.joined.size(),s.popped],Vector2(640,287),22)
		title("Record della sessione    %d"%hi_score,Vector2(640,332),19,MINT,0,false)
	else:
		title("Laboratorio sulla nave     ·     %d Lumen disponibili"%s.lumen,Vector2(640,272),17,MINT,0,false)
		title("Leva sinistra  ·  Muovi      A  ·  Salta e vola      RB  ·  Scatto" if pad else "WASD  ·  Muovi      Spazio  ·  Salta e vola      Maiusc  ·  Scatto",Vector2(640,300),16,CREAM,0,false)
		title("Leva destra  ·  Mira     X  ·  Fulmini     B  ·  Piazza     LB  ·  Esplodi" if pad else "Click o F  ·  Fulmini     Destro o B  ·  Piazza     Q o Invio  ·  Esplodi",Vector2(640,322),16,CREAM,0,false)
		title("Y   Costruisci o togli la scala     •     In acqua solo bombe" if pad else "L   Costruisci o togli la scala     •     In acqua solo bombe",Vector2(640,343),16,MINT,0,false)
	var options := labels()
	for i in options.size():
		var rect := button(i)
		box(rect,18,YELLOW if selected==i else Color("1e3d5a"))
		title(options[i],rect.get_center()-Vector2(0,1),19,INK if selected==i else CREAM,0,false)
	title("A   Conferma       Y   Audio" if pad else "↑ ↓   Seleziona       Invio   Conferma       M   Audio",Vector2(640,589),15,Color("b2cadd"),0,false)
