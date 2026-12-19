extends "res://arcade/sparks.gd"

const Lab = preload("res://arcade/laboratory.gd")
const NAVY := Color("102541")
const INK := Color("07172b")
const CREAM := Color("fff3d4")
const YELLOW := Color("ffd461")
const COLLECTION := Rect2(850,20,410,42)
const Advice = preload("res://arcade/robbie_advice.gd")
const Tutorial = preload("res://arcade/ocra_tutorial.gd")
var tutorial: Tutorial
var tutorial_projection := preload("res://arcade/tutorial_projection.gd").new()
var comms := preload("res://arcade/robbie_comms.gd").new()
var speech := preload("res://arcade/robbie_speech.gd").new()
var planet_tasks := preload("res://arcade/planet_tasks.gd").new()
const CELEBRATION_SECONDS := 1.4
const TASK_ENTER_SECONDS := .34
const TASK_TRANSITION_SECONDS := CELEBRATION_SECONDS+TASK_ENTER_SECONDS
var last_lesson := -1
var task_message: Array = []
var completed_task: Array = []
var celebration_age := TASK_TRANSITION_SECONDS
var ocra_departed := false
var chart_from_pause := false
var orbital_origin := ""
var font := SystemFont.new()
var heavy := SystemFont.new()
var ray_icon: Texture2D
var cube_icon: Texture2D
var ladder_icon: Texture2D
var tool_icons := {}
var mode_icons: Array[Texture2D] = []
var belt_icons := {}
var belt_message := ""
var belt_until := 0.
var gas_icon: Texture2D
var drop_icon: Texture2D
var air_icon: Texture2D
var page := ""
var notice := ""
var chart := preload("res://arcade/story/chart.gd").new()
var sonar_icon: Texture2D
var paused := false
var in_transit := false
var healing_origin := Vector2.ZERO
var healing_progress := -1. # Only active while boarding with a partial heart.
var heart_fill: float:
	get:
		return smoothstep(.16,.76,healing_progress) if healing_progress>=0. else -1.
var pad := false
var muted := false
var toast := ""
var toast_time := 0.0
var advice := Advice.new()
var _heart_shapes: Array[PackedVector2Array] = [PackedVector2Array()]
var _panels := preload("res://arcade/rounded_panels.gd").new()
var _before_hit := 0.
var _hit_time := -1.
var hi_score := 0
var started := false
var hint_time := 0.0
var pointer := Vector2.ZERO
var pointing := false
var building := false
var selected := 0

func _ready() -> void:
	super()
	_prepare_hearts()
	font.font_names = PackedStringArray(["Segoe UI","DejaVu Sans"])
	font.font_weight = 700
	heavy.font_names = PackedStringArray(["Segoe UI Black","Arial Black","DejaVu Sans"])
	heavy.font_weight = 900
	heavy.font_italic = true
	sonar_icon = Icons.texture("biosonar")
	ray_icon = Icons.texture("arc_ray")
	cube_icon = Icons.texture("blue_cube")
	ladder_icon = Icons.texture("ladder")
	gas_icon = Icons.texture("gas")
	drop_icon = Icons.texture("water")
	air_icon = Icons.texture("air_supply")
	for icon in Rush.MODE_ICONS:
		mode_icons.append(Icons.texture(icon))
	for key in Rush.Belt.RECIPES:
		belt_icons[key] = Icons.texture(Rush.Belt.RECIPES[key].icon)
	for tool in Rush.TOOLS:
		tool_icons[tool] = Icons.texture(Rush.TOOL_ICONS[tool])

func title(text: String, p: Vector2, px: int, color := Color.WHITE, outline := 0, bold := true) -> void:
	var face := heavy if bold else font
	var origin := p + Vector2(-face.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*.5,(face.get_ascent(px)-face.get_descent(px))*.5)
	if outline:
		draw_string_outline(face,origin,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,outline,INK)
	draw_string(face,origin,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func box(rect: Rect2, radius: float, color: Color) -> void:
	draw_mesh(_panels.mesh_for(rect.size,radius),null,Transform2D(0.,rect.position),color)

func panel(rect: Rect2, r: float) -> void:
	box(Rect2(rect.position+Vector2(0,4),rect.size),r,Color("060d2993"))
	box(rect,r,Color("ffcc83"))
	box(rect.grow(-1),r-1,CREAM)
	box(rect.grow(-3),r-3,INK)
	box(rect.grow(-5),r-5,NAVY)

func _prepare_hearts() -> void:
	var shape := PackedVector2Array()
	for i in 41:
		var a := TAU*i/40
		shape.append(Vector2(pow(sin(a),3)*16,-(13*cos(a)-5*cos(2*a)-2*cos(3*a)-cos(4*a))))
	# Precompute the three partial silhouettes once, from left to right.
	for edge in [-8.,0.,8.]:
		_heart_shapes.append(_clip_heart(shape,edge))
	_heart_shapes.append(shape)

func _clip_heart(shape: PackedVector2Array, edge: float) -> PackedVector2Array:
	var mask := PackedVector2Array([Vector2(-20,-20),Vector2(edge,-20),Vector2(edge,20),Vector2(-20,20)])
	return Geometry2D.intersect_polygons(shape,mask)[0]

func flash_damage(previous: float) -> void:
	_before_hit = previous
	_hit_time = s.time

func heart(p: Vector2, index: int, size := 1.) -> void:
	var quarters := clampi(roundi(4.*(s.hearts-index)),0,4)
	var before := clampi(roundi(4.*(_before_hit-index)),0,4)
	var flash := 1.-smoothstep(.06,.42,s.time-_hit_time) if before>quarters else 0.
	var beat := pow(maxf(0.,sin(s.time*6.)),4.) if index==0 and s.hearts<=1. and quarters>0 else 0.
	var filling := in_transit and quarters>0 and quarters<4
	var pulse := sin(PI*heart_fill) if filling else 0.
	if filling:
		flash = 0.
		beat = 0.
		halo(p,42.*size,Color("ff8978",.54*pulse))
	draw_set_transform(p,0.,Vector2.ONE*size*(1.+.09*flash+.06*beat+.16*pulse))
	var outline := _heart_shapes[4]
	if quarters<4:
		fill_shape(outline,Color("273d52"))
	if flash>0.:
		fill_shape(_heart_shapes[before],Color("273d52").lerp(Color("ffdab0"),flash))
	if quarters>0:
		var filled := _heart_shapes[quarters]
		if filling:
			var edge := lerpf(quarters*8.-16.,16.,heart_fill)
			filled = _clip_heart(outline,edge)
		fill_shape(filled,Color("ff5251").lerp(Color("ff987a"),.65*pulse))
		stroke_arc(Vector2(-7.3,-4.5),5.2,3.55,4.32 if quarters==1 else 5.25,10,Color("ffedce"),2.8)
	stroke(outline,Color("ffad84") if quarters else Color("496177"),1.7)
	draw_set_transform(Vector2.ZERO)

func helmet(p: Vector2, scale := 1.) -> void:
	var tint := s.suit_tint()
	var shell := Color("ffba21").lerp(Color(tint,1.),tint.a)
	draw_set_transform(p,0.,Vector2.ONE*scale)
	box(Rect2(-25,-25,50,50),23,Color("0b192c"))
	box(Rect2(-24,-24,48,48),22,Color("56758b"))
	box(Rect2(-22,-22,44,44),20,Color("112b43"))
	box(Rect2(-17,-18,34,37),15,shell.darkened(.42))
	box(Rect2(-18,-19,35,34),15,shell)
	stroke_arc(Vector2(-2,0),17,3.55,5.25,18,shell.lightened(.55),2.1)
	box(Rect2(-15,-8,6,16),3,Color("b17632").lerp(shell,.4))
	box(Rect2(-10,-13,28,25),11,Color("765018"))
	box(Rect2(-8,-12,27,24),10,Color("03192e"))
	box(Rect2(-6,-10,23,17),8,Color("095275"))
	box(Rect2(-4,-9,16,5),2.5,Color("79eefd"))
	box(Rect2(-4,-9,7,3),1.5,Color("e5ffff"))
	disc(Vector2(13,5),2.5,Color("23def5"))
	box(Rect2(-1,-23,14,9),4,Color("895518"))
	disc(Vector2(6,-19),5.2,Color("ffdf70"))
	disc(Vector2(6,-19),3.2,Color("ffffe6"))
	draw_set_transform(Vector2.ZERO)

func _health_bar(zoom := 1.) -> void:
	var rect := Rect2(18,20,206,49 if not s.jetpack_available else 59)
	var origin := rect.get_center()
	var frame := Rect2(origin+(rect.position-origin)*zoom,rect.size*zoom)
	box(frame,23.,Color("08192de8"))
	box(frame.grow(-1),22.,Color("355674e8"))
	box(frame.grow(-2),21.,Color("102541e8"))
	helmet(origin+(Vector2(45,44)-origin)*zoom,zoom)
	for i in Rush.MAX_HEARTS:
		heart(origin+(Vector2(91+i*46,41)-origin)*zoom,i,.87*zoom)
	if s.jetpack_available:
		for i in Rush.FUEL_BARS:
			var r := Rect2(77+i*24,64,21,6)
			box(r,3,Color("2e4862"))
			var pct := clampf(Rush.FUEL_BARS*s.fuel-i,0,1)
			if pct > .08:
				r.size.x *= pct
				box(r,minf(3.,r.size.x*.4),YELLOW if s.jet_restarting else MINT)

func _collection() -> void:
	# A single row of physical currencies, in rarity order.
	var x := 1260.
	var colours := Rush.Gems.TIERS.keys()
	colours.reverse()
	for kind in colours:
		var count: int = s.gem_counts[kind]
		var label := str(count)
		var width := maxf(76.,font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+51.)
		x -= width
		var frame := Rect2(x,20,width,42)
		box(frame,20.,Color("08192de8"))
		box(frame.grow(-1),19.,Color("355674e8"))
		box(frame.grow(-2),18.,Color("102541e8"))
		jewel(Vector2(x+20.,41.),13.,1.1,kind)
		title(label,Vector2(x+width*.5+12.,41.),19,CREAM if count>0 else Color("adc1d4"),0,false)
		x -= 6.
	if not tutorial and not s.expedition_enabled and not paused and not s.ended:
		_ingredients(74.)

func _ingredients(y: float) -> void:
	for kind in Rush.INGREDIENTS:
		var carried: int = s.pending_ingredients.get(kind,0)
		var stored: int = s.stored_ingredients.get(kind,0)
		if carried+stored==0:
			continue
		panel(Rect2(957,y,302,52),16)
		draw_texture_rect(Icons.texture(kind),Rect2(966,y+8,36,36),false)
		title(Rush.INGREDIENTS[kind],Vector2(1127,y+16),12,CREAM,0,false)
		title("In viaggio  %d     ·     A bordo  %d"%[carried,stored],Vector2(1127,y+35),14,MINT,0,false)
		y += 57.

func world_pointer() -> Vector2:
	return center+(pointer-CENTER)*FLIP/SCALE

func _blueprint() -> String:
	var cell := Vector2i(world_pointer().floor())
	var issue := s.cube_issue(cell)
	var tint := Color("58ecff") if issue.is_empty() else Color("ff7872")
	var square := Rect2(screen(Vector2(cell)+Vector2(0,1)),Vector2.ONE*SCALE)
	draw_rect(square,Color(tint,.16 if issue.is_empty() else .065))
	var corners := [square.position,Vector2(square.end.x,square.position.y),square.end,Vector2(square.position.x,square.end.y)]
	for i in 4:
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[(i+1)%4]
		draw_dashed_line(a,b,INK,5.,7.)
		draw_dashed_line(a,b,tint,2.7,7.)
	disc(pointer,4.,INK)
	disc(pointer,2.5,tint)
	return issue

func _boarding_heal() -> void:
	var pulse := pow(sin(2.*TAU*healing_progress),2.)
	_health_bar(1.+.07*pulse)

	# Follow the astronaut across the sill while the simulation clock is paused.
	var origin := screen(healing_origin)
	for i in 7:
		var age := (healing_progress-.09-i*.073)/.44
		if age<=0. or age>=1.:
			continue
		var alpha := smoothstep(0.,.16,age)*(1.-smoothstep(.64,1.,age))
		var side := -1. if i%2 else 1.
		var drift := side*(10.+(31.+i%3*12.)*age+7.*sin(age*TAU+i))
		var p := origin+Vector2(drift,-9.-age*(92.+i%3*14.))
		var size := 22.*(.55+.45*alpha)
		if i in [1,3,4]:
			halo(p,size,Color("ff4261",.45*alpha))
			draw_texture_rect(HeartBonus,Rect2(p-Vector2.ONE*size*.5,Vector2.ONE*size),false,Color(Color.WHITE,alpha))
		else:
			halo(p,size,Color("58ffad",.42*alpha))
			for axis in [Vector2.RIGHT,Vector2.DOWN]:
				var arm: Vector2 = axis*size*.34
				segment(p-arm,p+arm,Color("064835",alpha),7.)
			for axis in [Vector2.RIGHT,Vector2.DOWN]:
				var arm: Vector2 = axis*size*.31
				segment(p-arm,p+arm,Color("71ff88",alpha),4.)

func _draw() -> void:
	_panels.begin_draw()
	if not s:
		return
	if page=="chart" and not orbital_origin.is_empty():
		menu()
		return
	super()
	if tutorial:
		var clear := not in_transit and not paused and not s.ended and advice.topic.is_empty() and tutorial.health_hint_until<=s.time and not showing_task_completion()
		tutorial_projection.draw(self,s,tutorial,clear)
	if in_transit:
		if healing_progress>=0.:
			_boarding_heal()
		return
	if s.mode==Rush.SUCTION and not (building or s.swimming or paused or s.ended):
		_draw_intake()
	var issue := ""
	if building and not paused and not s.ended:
		issue = _blueprint()
	elif pointing and not paused and not s.ended:
		stroke_arc(pointer,9,0,TAU,24,INK,4)
		stroke_arc(pointer,9,0,TAU,24,CREAM,2)
		disc(pointer,2,YELLOW)
	_health_bar()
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
		if not tutorial:
			var top := task_top()
			planet_tasks.draw(self,_planet_task_list(),s.time,top,comms)
		var message := robbie_message()
		if message.is_empty():
			comms.dismiss()
		elif robbie_speaking():
			comms.dismiss()
			speech.draw(self,s,message)
		elif tutorial:
			var completion := celebration_progress() if showing_task_completion() else -1.
			var entrance := task_entrance() if (tutorial or s.expedition_enabled) and advice.topic.is_empty() else -1.
			comms.draw(self,s,message,completion,entrance,tutorial!=null or s.expedition_enabled)
		_tool_bar()
		if not tutorial and not s.expedition_enabled:
			_belt_bar()
		if s.belt.recall>0.:
			hint("Richiamo   ·   Resta fermo   ·   %.1f s"%s.belt.recall,MINT)
		elif s.time<belt_until:
			hint(belt_message,YELLOW)
		elif building:
			var action := "X  Posa cubo" if pad else "Clic  Posa cubo"
			var status := action if issue.is_empty() else issue
			hint("%s    ·    %d blu per cubo    ·    %d disponibili"%[status,Rush.CUBE_COST,s.blue_available],MINT if issue.is_empty() else Color("ffaaa0"))
		elif s.intake.held:
			if s.intake.sealed:
				hint("Bolla piena!   ·   Rilascia per terminare",MINT)
			elif s.intake.blocked:
				hint("Carico pieno   ·   Torna alla nave",YELLOW)
			elif not s.intake.collecting:
				hint("Segui la nube   ·   Portata %.2f m"%s.vacuum_reach(),MINT)
			else:
				var gas := "verde" if s.intake.color==1 else "viola"
				hint("Gas %s   ·   Bolla al %d%%"%[gas,s.intake.fill],Rush.GAS_TINT[s.intake.color].lightened(.4))
		elif s.mode==Rush.OVERLOAD and (s.winding>0. or toast_time<=0.):
			if s.fungi.nearby(s.pos,true):
				hint("Rilascia ora!   ·   Funghi in scarica" if s.winding>0. else "Funghi in scarica   ·   Sovraccarico",MINT)
			else:
				hint("Sovraccarico   ·   Lancia durante la scarica",MINT)
		elif s.winding>0.:
			if Rush.is_gas_bomb(s.mode):
				hint("Rilascia per lanciare   ·   Nube all’atterraggio",YELLOW)
			else:
				hint("Rilascia X per lanciare" if pad else "Rilascia per lanciare",YELLOW)
		elif s.swimming and not s.submerged and s.placed.is_empty():
			var prefix := "Acido!   ·   " if s.acid>0 else ""
			var action := "Tieni %s per decollare"%("A" if pad else "Spazio")
			hint(prefix+"Jetpack %d%%   ·   "%floori(100.*s.fuel)+action,YELLOW if s.fuel<Rush.RESTART_FUEL else MINT)
		elif Rush.is_gas_bomb(s.mode) and s.gas_ammo[s.mode-Rush.GAS+1]==0:
			hint(toast if toast_time>0. else "Scorta esaurita   ·   Crea altre bombe a bordo",YELLOW)
		elif Rush.is_gas_bomb(s.mode):
			hint("Tieni premuto %s e rilascia   ·   Nube all’atterraggio"%("X" if pad else "il clic sinistro"),Rush.GAS_TINT[s.mode-Rush.GAS+1].lightened(.45))
		elif s.near_gate>=0:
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
		elif tutorial and (not started or hint_time<5):
			hint("X  Usa     B  Cambia     A  Salta" if pad else "Clic  Usa     B  Cambia     Spazio  Salta")
		elif s.has_ladder():
			hint("Sali o scendi dalla scala con ↑ e ↓")
		title("MENU" if pad else "ESC   Pausa",Vector2(1201,679),16,CREAM,4,false)
	else:
		menu()

func _stain_meter() -> void:
	var tint: Color = Rush.GAS_TINT[s.chemical]
	# Pulse the frame and fill without changing the level or hiding the number.
	var pulse := .5+.5*cos(s.time*TAU*1.2)
	var frame := Rect2(20,_tool_top()+64.,216,39)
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
	var y := _tool_top()+84.+(46. if s.stain>0. else 0.)
	var tint := MINT if s.oxygen>Rush.AIR_WARNING else Color("ff775d").lerp(CREAM,.5+.5*sin(s.time*8.))
	box(Rect2(20,y-19,216,38),18,tint)
	box(Rect2(23,y-16,210,32),15,INK)
	draw_texture_rect(air_icon,Rect2(26,y-15,30,30),false)
	title("Aria",Vector2(76,y),15,CREAM,0,false)
	if s.submerged and s.oxygen<=Rush.AIR_WARNING:
		box(Rect2(242,y-16,108,32),14,INK)
		title("↑ RIEMERGI",Vector2(296,y),14,tint,0,false)
	box(Rect2(101,y-5,76,10),5,Color("2e4862"))
	if s.oxygen>0.:
		box(Rect2(101,y-5,76*s.oxygen,10),minf(5.,38.*s.oxygen),tint)
	title("%d%%"%maxi(1 if s.oxygen>0. else 0,roundi(s.oxygen*100)),Vector2(204,y),15,tint,0,false)

func _expedition_task() -> Array:
	if s.expedition_returned:
		return ["Batteria carica!", "Possiamo decollare."]
	if s.blue_available>=Rush.Expedition.GOAL:
		return ["Torna alla Sfera.", "Ricarica la batteria."]
	return ["Raccogli %d"%Rush.Expedition.GOAL]

func _planet_task_list() -> Array:
	if s.expedition_enabled:
		var phase := 2 if s.expedition_returned else (1 if s.blue_available>=Rush.Expedition.GOAL else 0)
		var short := "Batteria carica" if phase==2 else ("Torna alla nave" if phase==1 else "%d / %d"%[s.blue_available,Rush.Expedition.GOAL])
		return [{"id":"battery","phase":phase,"short":short,"lines":_expedition_task(),"gem":"blue" if phase==0 else ""}]
	return [
		{"id":"diamonds","phase":int(s.banked_progress()>=Rush.GOAL),"short":"Valore  %d / %d"%[s.banked_progress(),Rush.GOAL],
			"lines":["Deposita diamanti.","%d / %d blu a bordo"%[s.banked_progress(),Rush.GOAL]]},
		{"id":"animals","phase":int(s.aboard.size()>=s.friends.size()),"short":"Creature  %d / %d"%[s.aboard.size(),s.friends.size()],
			"lines":["Consegna le creature.","%d / %d a bordo"%[s.aboard.size(),s.friends.size()]]}]

func task_at(point: Vector2) -> String:
	return "" if tutorial or paused or in_transit or s.ended else planet_tasks.at(point)

func toggle_task(id: String) -> void:
	planet_tasks.toggle(id,s.time)
	queue_redraw()

func update_task_feedback(dt: float) -> void:
	if not tutorial:
		planet_tasks.update(_planet_task_list(),s.time)
		return
	var current := tutorial.lesson(s)
	if last_lesson>=0 and current>last_lesson and not task_message.is_empty():
		completed_task = task_message.duplicate()
		celebration_age = 0.
	elif current<last_lesson:
		celebration_age = TASK_TRANSITION_SECONDS
	elif advice.topic.is_empty():
		celebration_age = minf(TASK_TRANSITION_SECONDS,celebration_age+dt)
	last_lesson = current
	var health := tutorial.health_instructions(s,pad)
	task_message = health if current==Tutorial.Lesson.DESCEND and not health.is_empty() else tutorial.instructions(s,pad)

func celebration_progress() -> float:
	return celebration_age/CELEBRATION_SECONDS if celebration_age<CELEBRATION_SECONDS else -1.

func task_entrance() -> float:
	if celebration_age>=CELEBRATION_SECONDS and celebration_age<TASK_TRANSITION_SECONDS:
		return (celebration_age-CELEBRATION_SECONDS)/TASK_ENTER_SECONDS
	return -1.

func showing_task_completion() -> bool:
	return celebration_progress()>=0. and not completed_task.is_empty() and advice.topic.is_empty()

func robbie_speaking() -> bool:
	return not advice.topic.is_empty() and not robbie_message().is_empty()

func robbie_message() -> Array:
	if not s or in_transit or paused or s.ended:
		return []
	if not advice.topic.is_empty():
		return advice.lines(s,pad)
	if showing_task_completion():
		return completed_task
	if not tutorial:
		for task: Dictionary in _planet_task_list():
			if planet_tasks.expanded(task.id,s.time):
				return task.lines
		return []
	var health := tutorial.health_instructions(s,pad)
	return tutorial.instructions(s,pad) if health.is_empty() else health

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

func _tool_top() -> float:
	return 86. if s.jetpack_available else 76.

func task_top() -> float:
	var y := _tool_top()+62.
	if s.stain>0.:
		y += 46.
	if s.oxygen<1. or s.submerged:
		y += 46.
	return y

func tool_rect(mode: int) -> Rect2:
	return Rect2(18+mode*51,_tool_top(),46,49)

func ladder_rect() -> Rect2:
	var count := 2 if tutorial or s.expedition_enabled else Rush.MODES.size()
	return tool_rect(count)

func tool_at(point: Vector2) -> int:
	for mode in (2 if tutorial or s.expedition_enabled else Rush.MODES.size()):
		if tool_rect(mode).has_point(point):
			return mode
	return -1

func belt_rect(slot: int) -> Rect2:
	return Rect2(24+slot*95,638,90,60)

func belt_at(point: Vector2) -> int:
	if tutorial or s.expedition_enabled:
		return -1
	for i in Rush.Belt.SIZE:
		if belt_rect(i).has_point(point):
			return i
	return -1

func _belt_bar() -> void:
	panel(Rect2(14,621,302,86),20)
	box(Rect2(117,613,96,23),10,INK)
	title("CINTURA",Vector2(165,624),13,MINT,0,false)
	for i in Rush.Belt.SIZE:
		var kind: String = s.belt.slots[i]
		var r := belt_rect(i)
		var p := r.get_center()
		var focus := not pad and not building and r.has_point(pointer)
		var edge := YELLOW if focus else (Color("41617e") if kind.is_empty() else Color("50bcbc"))
		box(r,12,edge)
		box(r.grow(-2),10,INK)
		if kind.is_empty():
			title("+",p-Vector2(0,8),22,Color("6987a5"),0,false)
		else:
			draw_texture_rect(belt_icons[kind],Rect2(p-Vector2(14,27),Vector2(39,39)),false)
		var key: String = "RT+"+Rush.Belt.PAD[i] if pad else Rush.Belt.KEYS[i]
		var w := 35 if pad else 19
		box(Rect2(r.position-Vector2(1,1),Vector2(w,19)),5,YELLOW if focus else CREAM)
		title(key,r.position+Vector2(w*.5-1,8),11 if pad else 14,INK,0,false)
		var caption: String = "Libero" if kind.is_empty() else Rush.Belt.RECIPES[kind].short
		title(caption,p+Vector2(0,18),13,Color("a7b9cc") if kind.is_empty() else CREAM,0,false)
	if s.belt.cloak>0. or s.belt.recall>0.:
		var at := screen(s.pos)
		var recall := s.belt.recall>0.
		var tint := Color("ceb6ff") if recall else MINT
		var progress := 1.-s.belt.recall/Rush.Belt.RECALL_SECONDS if recall else s.belt.cloak/Rush.Belt.CLOAK_SECONDS
		if recall:
			halo(at,75.,Color(tint,.45))
			stroke_arc(at,49.,0.,TAU,48,INK,5.)
			stroke_arc(at,49.,-PI/2,-PI/2+TAU*progress,48,tint,3.)
			for j in 3:
				var phase := fposmod(progress*4.+j/3.,1.)
				var pos := at+Vector2(0,37.-phase*74.)
				segment(pos-Vector2(21,0),pos+Vector2(21,0),Color(tint,sin(phase*PI)*.65),2.)
		else:
			var tag := at-Vector2(0,64)
			box(Rect2(tag-Vector2(78,15),Vector2(156,30)),12,INK)
			title("Mimetismo   %.1f s"%s.belt.cloak,tag-Vector2(0,2),14,tint,0,false)
			segment(tag+Vector2(-65,10),tag+Vector2(-65+130*progress,10),tint,2.)

func _tool_bar() -> void:
	for mode in (2 if tutorial or s.expedition_enabled else Rush.MODES.size()):
		var r := tool_rect(mode)
		var p := r.get_center()
		var active := mode==s.mode and not building
		var empty: bool = Rush.is_gas_bomb(mode) and not s.gas_ammo[mode-Rush.GAS+1]
		var wet := s.swimming and mode in [Rush.RAY,Rush.SUCTION]
		var tint := Color("ffd461") if active else Color("355674")
		box(r,10,Color("08192de8"))
		box(r.grow(-1),9,tint)
		box(r.grow(-2.5),8,Color("254b62") if active else Color("102541e8"))
		var icon := cube_icon if building and mode==Rush.RAY else mode_icons[mode]
		var has_ammo := mode in [Rush.NORMAL,Rush.OVERLOAD] or Rush.is_gas_bomb(mode)
		var icon_size := 32. if has_ammo else 36.
		var icon_center := p-Vector2(0,5 if has_ammo else 0)
		draw_texture_rect(icon,Rect2(icon_center-Vector2.ONE*icon_size*.5,Vector2.ONE*icon_size),false,Color(1.,1.,1.,.4 if empty or wet else 1.))
		if not pad:
			box(Rect2(r.position+Vector2(1,1),Vector2(15,16)),4,tint if active else CREAM)
			title(str(mode+1),r.position+Vector2(8,9),12,INK,0,false)
		var count := ""
		if mode in [Rush.NORMAL,Rush.OVERLOAD]:
			count = "×%d"%s.bombs
			if s.bombs+s.active_bombs()<s.MAGAZINE:
				stroke_arc(icon_center,17,-PI/2,-PI/2+TAU*s.recharge/s.refill_seconds(),25,MINT,1.7)
		elif Rush.is_gas_bomb(mode):
			count = "×%d"%s.gas_ammo[mode-Rush.GAS+1]
		elif wet:
			count = "—"
		elif mode==Rush.RAY and s.boost_wait>0.:
			stroke_arc(p,18,-PI/2,-PI/2+TAU*(1-s.boost_wait/.95),25,MINT,1.7)
		elif mode==Rush.SUCTION and active and (s.intake.collecting or s.intake.sealed):
			count = "%d%%"%s.intake.fill
		if not count.is_empty():
			title(count,p+Vector2(0,15),13,Color("a7b9cc") if empty else CREAM,0,false)
	if not s.swimming:
		var r := ladder_rect()
		box(r,10,Color("355674e8"))
		box(r.grow(-1.5),8,Color("102541e8"))
		draw_texture_rect(ladder_icon,Rect2(r.get_center()-Vector2(17,17),Vector2(34,34)),false)
		box(Rect2(r.position+Vector2(1,1),Vector2(15,16)),4,CREAM)
		title("Y" if pad else "L",r.position+Vector2(8,9),12,INK,0,false)

func hint(text: String, color := CREAM) -> void:
	var w := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+46
	var x := maxf(640.,388.+w*.5)
	box(Rect2(x-w*.5,650,w,40),18,Color("0a1a31ec"))
	title(text,Vector2(x,669),17,color,0,false)

func guidance() -> void:
	var placed: Array[Vector2] = []
	if s.submerged and s.oxygen<=Rush.AIR_WARNING:
		return
	if tutorial and not tutorial.battery_charged:
		var target := tutorial.target(s)
		if target.is_finite():
			var tag := screen(target)
			if not Rect2(Vector2.ZERO,get_viewport_rect().size).has_point(tag):
				_marker(tag,s.pos.distance_to(target),"Obiettivo",YELLOW,placed)
	if not s.thief.cargo.is_empty():
		var prize := screen(s.thief.at)
		if not Rect2(48,100,1184,490).has_point(prize):
			_marker(prize,s.pos.distance_to(s.thief.at),"Bolla" if s.thief.dropped else "Ladro",Color("ff91ca"),placed)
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
	if s.cargo_used()>0 and not Rect2(40,74,1200,566).has_point(screen(hatch)):
		_marker(screen(hatch),s.pos.distance_to(hatch),"Nave",Color("a7a5ff"),placed)
	if not s.joined.has("echofin") and not s.known_gates.is_empty() and not s.lake_open():
		var target := s.gate_target()
		if not Rect2(48,100,1184,490).has_point(screen(target)):
			_marker(screen(target),s.pos.distance_to(target),"Varco",MINT,placed)
		elif s.near_gate<0:
			title("Varco",screen(target)-Vector2(0,66),16,MINT,4,false)
	if s.sonar_target!=Rush.ANIMALS and not Rush.NAMES.has(s.sonar_target):
		_object_guidance(placed)
		return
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

const SONAR_LABELS := {"electric_fungi":"Fungo ⚡","lava":"Lava","quartz":"Quarzo",
	"spikes":"Spuntoni","puffball":"Soffietto"}

func _object_guidance(placed: Array[Vector2]) -> void:
	var label: String = SONAR_LABELS.get(s.sonar_target,s.album.names[s.sonar_target])
	var tint := Color("ffac64") if s.sonar_target=="lava" else MINT
	for target in s.signals():
		var at := screen(target.p)
		if not Rect2(74,114,1132,470).has_point(at):
			_marker(at,target.distance,label,tint,placed)
			continue
		var tag := at-Vector2(0,51)
		for dy in [-51,51,-88,88]:
			var trial := at+Vector2(0,dy)
			if not Rect2(75,90,1130,520).has_point(trial) or COLLECTION.grow(50.).has_point(trial):
				continue
			if not placed.any(func(q): return absf(q.x-trial.x)<125. and absf(q.y-trial.y)<36.):
				tag = trial
				break
		placed.append(tag)
		segment(at,tag,Color(tint,.65),1.5)
		disc(at,3.,tint)
		box(Rect2(tag-Vector2(61,14),Vector2(122,28)),12,INK)
		title("%s  %d m"%[label,ceili(target.distance)],tag,14,tint,0,false)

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

func destinations() -> Array:
	return [s.world.planet] if ocra_departed else Rush.Burrow.FREE_SITES

func labels() -> Array:
	if page=="expedition_ship":
		return ["Torna alla spedizione",chart.Text.line("ORBIT_LAUNCH")]
	if page=="training_ship":
		var options := ["Torna fuori"]
		options.append(chart.Text.line("TRAINING_TAKEOFF" if tutorial.battery_charged else "ORBIT_TRIAL"))
		return options
	if page=="chart":
		return chart.labels()
	if page=="lab":
		return ["Torna alla spedizione"]+s.friends+Rush.TOOLS.keys()+["Verde","Viola","Ordine armi","Cintura",chart.Text.line("ORBIT_LAUNCH")]
	if page=="belt":
		return ["Laboratorio"]+Rush.Belt.RECIPES.keys()+s.belt.slots
	if page=="order":
		return ["Laboratorio"]+s.order
	if page=="planets":
		var options := ["Indietro"]
		for planet in destinations():
			options.append(planet+"    ·    "+Rush.Burrow.SITES[planet])
		options.append(chart.Text.line("MAP_OPEN"))
		return options
	if tutorial or s.expedition_enabled:
		return ["Riparti dalla nave","Ricomincia","Campagna classica","Torna alla carta stellare"] if s.ended else [
			"Riprendi","Ricomincia","Audio  ·  " + ("no" if muted else "sì"),"Campagna classica","Torna alla carta stellare"]
	if s.ended:
		var options := ["Rigioca","Cambia pianeta","Campagna classica"]
		options.push_front("Continua a esplorare" if s.won else "Riparti dalla nave")
		options.append("Torna alla carta stellare")
		return options
	return ["Riprendi","Ricomincia","Audio  ·  " + ("no" if muted else "sì"),"Cambia pianeta","Campagna classica","Torna alla carta stellare"]

func button(index: int) -> Rect2:
	if page=="chart":
		return chart.button(index)
	if page=="belt":
		return Lab.belt_button(index)
	if page=="lab":
		return Lab.button(index)
	if page=="order":
		return Rect2(417,581,446,46) if index==0 else Rect2(365,170+(index-1)*66,550,54)
	if labels().size()>5:
		return Rect2(431,355+index*37,418,33)
	return Rect2(431,355+index*44,418,38)

func _order_menu() -> void:
	draw_rect(Rect2(0,0,1280,720),Color("040922"))
	panel(Rect2(295,48,690,624),34)
	title("Ordine armi",Vector2(640,101),32,YELLOW)
	title("B cambia strumento. I gas esauriti vengono saltati.",Vector2(640,144),17,MINT,0,false)
	for i in labels().size():
		var r := button(i)
		var cy := r.get_center().y
		var ink := INK if selected==i else CREAM
		box(r,17,YELLOW if selected==i else Color("203e5c"))
		if i==0:
			title("Torna al laboratorio",Vector2(640,cy),19,ink)
			continue
		var mode: int = s.order[i-1]
		title(str(i),Vector2(404,cy),19,ink)
		draw_texture_rect(mode_icons[mode],Rect2(445,cy-21,42,42),false)
		title(Rush.MODES[mode],Vector2(608,cy),20,ink)
		if Rush.is_gas_bomb(mode):
			title("×%d"%s.gas_ammo[mode-Rush.GAS+1],Vector2(748,cy),19,ink)
		title("↑",Vector2(817,cy),25,ink,0,false)
		title("↓",Vector2(882,cy),25,ink,0,false)
	title("↑ ↓  Seleziona     ← →  Sposta     Esc  Indietro",Vector2(640,649),15,MINT,0,false)

func _defeat() -> void:
	var quarters := roundi(s.last_hearts*4.)
	var before := ["","Ti restava un quarto di cuore.","Ti restava mezzo cuore.",
		"Ti restavano tre quarti di cuore.","Ti restava un cuore."]
	var loss := ["","l’ultimo quarto di cuore","l’ultimo mezzo cuore","gli ultimi tre quarti di cuore","l’ultimo cuore"]
	title(before[quarters],Vector2(640,236),22,Color("ffb29f"),0,false)
	title(s.death_cause,Vector2(640,266),20,CREAM,0,false)
	title("e hai perso "+loss[quarters]+".",Vector2(640,290),20,CREAM,0,false)
	var crystals := "1 diamante" if s.lost_crystals==1 else "%d diamanti"%s.lost_crystals
	var bubbles := "1 bolla" if s.lost_bubbles==1 else "%d bolle"%s.lost_bubbles
	var items := "Persi in viaggio   ·   "+crystals+"   ·   "+bubbles
	if s.lost_ingredients:
		items += "   ·   "+("1 ingrediente" if s.lost_ingredients==1 else "%d ingredienti"%s.lost_ingredients)
	title(items,Vector2(640,326),16,YELLOW,0,false)
	title("%d punti    ·    %d blocchi    ·    Record %d"%[s.score,s.dug,hi_score],Vector2(640,552),17,MINT,0,false)

func _album() -> void:
	var book := s.album
	panel(Rect2(20,96,290,528),26)
	title("Album",Vector2(80,125),23,YELLOW)
	title("%d / %d"%[book.found.size(),book.names.size()],Vector2(245,125),18,MINT)
	var y := 153.
	for id in book.names:
		if id in ["sporello","thief","electric_fungi"]:
			var group: String = {"sporello":"ANIMALI","thief":"AVVERSARI","electric_fungi":"OSTACOLI"}[id]
			title(group,Vector2(165,y),12,MINT,0,false)
			y += 21.
		var known := book.found.has(id)
		disc(Vector2(43,y),4.,MINT if known else Color("50647f"))
		title(book.names[id] if known else "???",Vector2(144,y),14,CREAM if known else Color("879cb4"),0,false)
		if known:
			title(book.found[id],Vector2(262,y),12,MINT,0,false)
		y += 21.
	segment(Vector2(40,578),Vector2(290,578),Color("375774"),1.5)
	title("Il radar riconosce le voci scoperte.",Vector2(165,600),14,MINT,0,false)

func _gem_prices() -> void:
	panel(Rect2(970,146,288,334),23)
	title("Valore in diamanti blu",Vector2(1114,176),20,MINT)
	var y := 219.
	for kind in Rush.Gems.TIERS:
		var tier: Dictionary = Rush.Gems.TIERS[kind]
		jewel(Vector2(1002,y),14.,1.1,kind)
		title(tier.name,Vector2(1087,y-8),15,CREAM)
		title(tier.rarity,Vector2(1087,y+10),13,Color("b4d7ee"),0,false)
		title("%d blu"%tier.value,Vector2(1205,y),16,YELLOW)
		y += 45.
	segment(Vector2(990,425),Vector2(1238,425),Color("375774"),1.5)
	_ingredients(488.)
	title("Valore a rischio · %d blu"%s.risk_value(),Vector2(1114,450),16,MINT,0,false)

func _training_ship() -> void:
	draw_rect(Rect2(0,0,1280,720),Color("060e27bd"))
	panel(Rect2(328,116,624,420),35)
	title("ROBBIE  ·  NAVE",Vector2(640,163),20,MINT)
	if tutorial.battery_charged:
		title("Batteria cosmica ricaricata",Vector2(640,223),33,YELLOW)
		comms.check_mark(self,Vector2(640,193),maxf(0.,celebration_progress()),13.)
		title("Possiamo partire per Ocra.",Vector2(640,276),21,CREAM)
		title("Troppo caldo per un secondo atterraggio.",Vector2(640,311),18,CREAM,0,false)
	else:
		title("Ricarica cosmica",Vector2(640,223),33,YELLOW)
		title("%d / %d diamanti blu a bordo"%[s.blue_available,Tutorial.BLUE_GOAL],Vector2(640,274),21,CREAM)
		title(chart.Text.line("ORBIT_TRIAL_HINT"),Vector2(640,311),18,CREAM,0,false)
	var options := labels()
	for i in options.size():
		var rect := button(i)
		box(rect,18,YELLOW if selected==i else Color("1e3d5a"))
		title(options[i],rect.get_center(),20,INK if selected==i else CREAM,0,false)
	segment(Vector2(369,454),Vector2(911,454),Color("375774"),1.5)
	title(tutorial.ship_health_note(),Vector2(640,479),17,MINT,0,false)
	title("I cuori del tutto persi restano vuoti.",Vector2(640,506),16,CREAM,0,false)

func menu() -> void:
	if page=="expedition_ship":
		draw_rect(Rect2(0,0,1280,720),Color("060e27bd"))
		panel(Rect2(328,116,624,420),35)
		title("ROBBIE  ·  NAVE",Vector2(640,163),20,MINT)
		title("Ricarica cosmica completa" if s.expedition_returned else "Ricarica cosmica",Vector2(640,223),30,YELLOW)
		title("%d / %d diamanti blu a bordo"%[s.blue_available,Rush.Expedition.GOAL],Vector2(640,275),21,CREAM)
		title("Esplora con raggio, granate e scale.",Vector2(640,311),18,CREAM,0,false)
		for i in labels().size():
			var rect := button(i)
			box(rect,18,YELLOW if selected==i else Color("1e3d5a"))
			title(labels()[i],rect.get_center(),20,INK if selected==i else CREAM,0,false)
		return
	if page=="training_ship":
		_training_ship()
		return
	if page=="chart":
		chart.draw(self,orbital_origin.is_empty())
		return
	if page=="belt":
		Lab.draw_belt(self)
		return
	if page=="lab":
		Lab.draw(self)
		return
	if page=="order":
		_order_menu()
		return
	draw_rect(Rect2(0,0,1280,720),Color("060e27a9"))
	panel(Rect2(328,96,624,528),42)
	var location: String = "CENERE    /    PIANETA MORTO" if tutorial else s.world.planet.to_upper()+"    /    "+Rush.Burrow.SITES[s.world.planet].to_upper()
	title(location,Vector2(640,141),19,MINT,0,false)
	var caption := ("Squadra al completo!" if s.won else "Energia esaurita") if s.ended else "Pausa"
	if page=="planets":
		caption = "Scegli il pianeta"
	title(caption,Vector2(640,194),39,YELLOW,4)
	if not s.ended or s.won or page=="planets":
		title("%d punti    •    %d blocchi" % [s.score,s.dug],Vector2(640,242),18,CREAM,0,false)
	if page=="planets":
		title("Scegli dove iniziare una nuova spedizione.",Vector2(640,279),19,MINT,0,false)
		title("Ripartirai senza diamanti, studi o potenziamenti.",Vector2(640,313),16,CREAM,0,false)
	elif s.ended:
		if s.won:
			title("%s     /     %d amici     /     %d blob" % [Rush.Gems.amount(s.gems),s.joined.size(),s.popped],Vector2(640,287),22)
			title("Record della sessione    %d"%hi_score,Vector2(640,332),19,MINT,0,false)
		else:
			_defeat()
	else:
		_album()
		_gem_prices()
		title("Saldo sulla nave     ·     %s"%Rush.Gems.amount(s.diamond_balance-s.risk_value()),Vector2(640,272),17,MINT,0,false)
		if s.jetpack_available:
			title("Leva sinistra  ·  Muovi      A  ·  Salta e vola      RB  ·  Scatto" if pad else "WASD  ·  Muovi      Spazio  ·  Salta e vola      Ctrl  ·  Scatto",Vector2(640,300),16,CREAM,0,false)
		else:
			title("Leva sinistra  ·  Muovi      A  ·  Salta" if pad else "WASD  ·  Muovi      Spazio  ·  Salta",Vector2(640,300),16,CREAM,0,false)
		title("B  Cambia     X  Carica e lancia     LB  Esplodi" if pad else "1–6  Seleziona     Clic  Usa     Q  Esplodi bombe normali",Vector2(640,322),16,CREAM,0,false)
		title("Y  Scala    •    LT + X  Cubo blu    •    In acqua solo bombe" if pad else "L  Scala    •    Maiusc + clic  Cubo blu    •    B  Cambia",Vector2(640,343),16,MINT,0,false)
	var options := labels()
	for i in options.size():
		var rect := button(i)
		box(rect,18,YELLOW if selected==i else Color("1e3d5a"))
		title(options[i],rect.get_center()-Vector2(0,1),19,INK if selected==i else CREAM,0,false)
	title("A   Conferma       Y   Audio" if pad else "↑ ↓   Seleziona       Invio   Conferma       M   Audio",Vector2(640,589),15,Color("b2cadd"),0,false)
