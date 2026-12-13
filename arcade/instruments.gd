extends "res://arcade/sparks.gd"

const Icons = preload("res://scripts/data/item_icon_catalog.gd")
const NAVY := Color("102541")
const INK := Color("07172b")
const CREAM := Color("fff3d4")
const YELLOW := Color("ffd461")
var font := SystemFont.new()
var heavy := SystemFont.new()
var ray_icon: Texture2D
var ladder_icon: Texture2D
var gas_icon: Texture2D
var drop_icon: Texture2D
var paused := false
var pad := false
var muted := false
var toast := ""
var toast_time := 0.0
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
	ray_icon = Icons.texture("arc_ray")
	ladder_icon = Icons.texture("ladder")
	gas_icon = Icons.texture("gas")
	drop_icon = Icons.texture("water")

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
	disc(p,41,CREAM)
	disc(p,38,INK)
	disc(p,33,Color("b94c14"))
	disc(p-Vector2(0,3),31,Color("ffad0b"))
	stroke_arc(p-Vector2(0,1),30,3.28,5.35,22,Color("ffe579"),3.6)
	box(Rect2(p+Vector2(-22,-17),Vector2(52,42)),18,Color("8e4214"))
	box(Rect2(p+Vector2(-20,-16),Vector2(49,38)),17,Color("052040"))
	box(Rect2(p+Vector2(-16,-13),Vector2(41,25)),12,Color("065178"))
	box(Rect2(p+Vector2(-15,-11),Vector2(36,6)),3,Color("25cdf3"))
	box(Rect2(p+Vector2(-11,-10),Vector2(15,4)),2,Color.WHITE)
	disc(p+Vector2(17,9),3,MINT)
	disc(p+Vector2(2,-23),10,Color("974a15"))
	disc(p+Vector2(2,-23),8,YELLOW)
	disc(p+Vector2(2,-23),5,Color.WHITE)

func _draw() -> void:
	if not s:
		return
	super()
	if pointing and not paused and not s.ended:
		stroke_arc(pointer,9,0,TAU,24,INK,4)
		stroke_arc(pointer,9,0,TAU,24,CREAM,2)
		disc(pointer,2,YELLOW)
	if s.combo>1 and not s.ended:
		var p := screen(s.pos)+Vector2(77*s.facing,-92)
		p = p.clamp(Vector2(50,124),Vector2(1220,602))
		title("x%d"%s.combo,p,32+int(10*s.combo_time/2.25),YELLOW,7)
		var bar := 54*s.combo_time/2.25
		segment(p+Vector2(-27,29),p+Vector2(27,29),INK,6)
		segment(p+Vector2(-27,29),p+Vector2(bar-27,29),MINT,3)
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
	panel(Rect2(1111,17,150,56),26)
	jewel(Vector2(1140,45),18,false,1.1)
	title(str(s.gems).pad_zeros(2),Vector2(1185,43),31 if s.gems<100 else 21)
	title("/50",Vector2(1230,46),17,MINT,0,false)
	panel(Rect2(1150,80,110,33),16)
	for i in 3:
		var p := Vector2(1170+i*16,96)
		var color := YELLOW if i<s.joined.size() else Color("8494ac")
		disc(p,5.6,color)
		if i<s.joined.size():
			sparkle(p,4.2,Color.WHITE)
	title("%d/3"%s.joined.size(),Vector2(1231,95),16,CREAM)
	if not s.ended and not paused:
		guidance()
		if s.stain>0:
			var tint: Color = MINT if s.washing else Rush.GAS_TINT[s.chemical]
			panel(Rect2(20,99,201,37),17)
			draw_texture_rect(drop_icon if s.washing else gas_icon,Rect2(25,102,31,31),false)
			title("Tuta",Vector2(77,116),15,CREAM,0,false)
			box(Rect2(101,113,61,9),4,Color("2e4862"))
			box(Rect2(101,113,maxf(2,61*s.stain),9),1,tint)
			title("%d%%"%ceili(s.stain*100),Vector2(189,116),14,tint,0,false)
		var p := Vector2(57,659)
		panel(Rect2(18,620,78,78),39)
		draw_texture_rect(drop_icon if s.swimming else ray_icon,Rect2(p-Vector2(30,31),Vector2(60,60)),false)
		panel(Rect2(94,637,107,54),26)
		orb(Vector2(121,663),16,0.2)
		title("x%d"%s.bombs,Vector2(165,662),24)
		if s.bombs+s.placed.size()<s.MAGAZINE:
			stroke_arc(Vector2(121,663),21,-PI/2,-PI/2+TAU*s.recharge/3.7,30,MINT,3)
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
		if s.acid>0 and s.placed.is_empty():
			if s.swimming:
				hint("Acido!   Risali con A   •   Solo bombe  B" if pad else "Acido!   Spazio  Risali    •    Solo bombe  B",Rush.GAS_TINT[s.acid])
			else:
				hint("Acido sugli stivali! Cerca una cascata",Rush.GAS_TINT[s.acid])
		elif s.swimming and not s.placed.is_empty():
			hint("LB    Fai esplodere le bombe" if pad else "Q  /  Invio    Fai esplodere le bombe",YELLOW)
		elif s.swimming:
			hint("Nuota con la leva sinistra   •   Solo bombe  B" if pad else "WASD  Nuota    •    Spazio  Risali    •    Solo bombe  B",MINT)
		elif s.washing and s.stain>0.0:
			hint("Lavaggio in corso…",MINT)
		elif toast_time>0:
			hint(toast,YELLOW)
		elif not s.placed.is_empty():
			hint("LB    Fai esplodere le bombe" if pad else "Q  /  Invio    Fai esplodere le bombe",YELLOW)
		elif not started or hint_time<5:
			hint("X  Fulmini     B  Piazza bomba     A  Jetpack     RB  Scatto" if pad else "WASD  Muovi     F  Fulmini     B  Piazza bomba     Spazio  Jetpack     Maiusc  Scatto")
		elif hint_time < 10:
			hint("Trova 3 amici e raccogli 50 cristalli su Ocra",YELLOW)
		elif s.has_ladder():
			hint("Sali o scendi dalla scala con ↑ e ↓")
		elif s.stain>0:
			hint("Il jetpack consuma di più. Cerca la cascata",MINT)
		title("MENU" if pad else "ESC   Pausa",Vector2(1201,679),16,CREAM,4,false)
	else:
		menu()

func hint(text: String, color := CREAM) -> void:
	var w := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+46
	box(Rect2(640-w*.5,650,w,40),18,Color("0a1a31ec"))
	title(text,Vector2(640,669),17,color,0,false)

func guidance() -> void:
	var close := 1000.0
	var who := ""
	var at := Vector2.ZERO
	for f: Dictionary in s.friends:
		var d := s.pos.distance_to(f.p)
		if s.joined.has(f.kind) or d>=close:
			continue
		close = d
		who = f.kind
		at = screen(f.p)
	var guide_color := YELLOW
	var label: String = Rush.NAMES.get(who,"")
	if s.stain>0 and not s.washing:
		guide_color = MINT
		label = "Cascata"
		close = INF
		for fall in s.world.falls:
			var d := s.pos.distance_to(fall.get_center())
			if d<close:
				close = d
				at = screen(fall.get_center())
		if Rect2(75,100,1130,505).has_point(at):
			title(label,at-Vector2(0,40),16,MINT,4,false)
			return
	elif who.is_empty() or Rect2(40,74,1200,566).has_point(at):
		return
	var dir := (at-CENTER).normalized()
	var p := CENTER+dir*minf(535/maxf(.001,absf(dir.x)),237/maxf(.001,absf(dir.y)))
	var tri := p+dir*28
	var v := dir.orthogonal()*7
	fill_shape([tri+dir*13,tri-v,tri+v],guide_color)
	disc(p,24,INK)
	stroke_arc(p,23,0,TAU,32,guide_color,2)
	title("%dm"%ceili(close),p,14,CREAM,0,false)
	title(label,p+Vector2(0,36),15,CREAM,4,false)

func labels() -> Array:
	if s.ended:
		return ["Rigioca", "Campagna classica"]
	return ["Riprendi","Ricomincia","Audio  ·  " + ("no" if muted else "sì"),"Campagna classica"]

func button(index: int) -> Rect2:
	return Rect2(445,376+index*49,390,41)

func menu() -> void:
	draw_rect(Rect2(0,0,1280,720),Color("060e27a9"))
	panel(Rect2(328,96,624,528),42)
	title("OCRA    /    TEMPESTA ELETTRICA",Vector2(640,141),19,MINT,0,false)
	var caption := ("Squadra al completo!" if s.won else "Riproviamo?") if s.ended else "Pausa"
	title(caption,Vector2(640,194),43,YELLOW,4)
	title("%s punti    •    %d blocchi    •    Combo x%d" % [s.score,s.dug,s.best],Vector2(640,242),18,CREAM,0,false)
	if s.ended:
		title("%d cristalli     /     %d amici     /     %d robot" % [s.gems,s.joined.size(),s.robots],Vector2(640,287),22)
		title("Record della sessione    %d"%hi_score,Vector2(640,332),19,MINT,0,false)
	else:
		title("Trova 3 amici e raccogli 50 cristalli.",Vector2(640,272),17,MINT,0,false)
		title("Leva sinistra  ·  Muovi      A  ·  Salta e vola      RB  ·  Scatto" if pad else "WASD  ·  Muovi      Spazio  ·  Salta e vola      Maiusc  ·  Scatto",Vector2(640,300),16,CREAM,0,false)
		title("Leva destra  ·  Mira     X  ·  Fulmini     B  ·  Piazza     LB  ·  Esplodi" if pad else "Click o F  ·  Fulmini     Destro o B  ·  Piazza     Q o Invio  ·  Esplodi",Vector2(640,325),16,CREAM,0,false)
		title("Y   Costruisci o togli la scala     •     In acqua solo bombe" if pad else "L   Costruisci o togli la scala     •     In acqua solo bombe",Vector2(640,350),16,MINT,0,false)
	var options := labels()
	for i in options.size():
		var rect := button(i)
		box(rect,18,YELLOW if selected==i else Color("1e3d5a"))
		title(options[i],rect.get_center()-Vector2(0,1),19,INK if selected==i else CREAM,0,false)
	title("A   Conferma       Y   Audio" if pad else "↑ ↓   Seleziona       Invio   Conferma       M   Audio",Vector2(640,589),15,Color("b2cadd"),0,false)
