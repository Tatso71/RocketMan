extends SceneTree
const Rush = preload("res://arcade/rush.gd")
const Hazard = Rush.Hazard
var failed := false

func check(ok: bool,label: String) -> void:
	if not ok:
		failed = true
		push_error(label)

func _initialize() -> void:
	var s := Rush.new("Viridia",1,1)
	var h := Hazard.new(Hazard.MOTH,Vector2(-9.5,-27.36))
	var m := h.moth
	s.hazards.clear()
	s.hazards.append(h)
	s.pos = Vector2(-13.7,-28.+s.HALF.y)
	s.aim = Vector2.RIGHT
	s.invulnerable = 0.
	s.lightning()
	check(m.body.wounds==1. and m.phase==m.Phase.CHARGE_UP,"Colpibile nel rifugio")
	for i in 4:
		for j in 18:
			h.step(s,.01)
		s.pulse_wait = 0.
		s.lightning()
		check(h.gone==(i==3),"Cinque colpi per abbatterla")
	check(m.cloud<.2 and m.width>0.,"La carica continua sotto i colpi")
	var wing: Dictionary = s.loot.back()
	check(wing.kind=="fairy_wing_piece","Pezzo d’ala fatato recuperabile")
	s.drop(wing.p,1,"blue")
	var gem: Dictionary = s.loot.back()
	s.drop(wing.p,1,"blue",true)
	var prize: Dictionary = s.loot.back()
	var low_wing := INF
	var low_prize := INF
	for frame in 240:
		s.time += 1./60.
		s.update_loot(1./60.)
		low_wing = minf(low_wing,wing.p.y)
		low_prize = minf(low_prize,prize.p.y)
		if frame>=180:
			var bob := Rush.BOB*sin(s.time*3.7+wing.phase)
			check(wing.has("floor_y") and is_equal_approx(wing.p.y,wing.floor_y+.5+bob),"Ala sospesa a mezza cella")
			check(gem.has("floor_y") and is_equal_approx(gem.p.y,gem.floor_y+.28+bob),"Quota del diamante blu invariata")
	check(low_wing>=wing.floor_y+.5-Rush.BOB-.001,"Ala frenata prima del terreno")
	check(low_prize>=prize.floor_y+.28-Rush.BOB-.001,"Diamante del mostro frenato prima del terreno")
	s.pos = wing.p
	s.update_loot(.01)
	check(s.pending_ingredients.get("fairy_wing_piece")==1,"Frammento nella bolla")
	s.pos.x = -12.
	var hp := s.hearts
	var speed := s.vel
	s.world.cells[Vector2i(-11,-28)] = s.world.DIRT
	for i in 70:
		h.step(s,.01)
	check(s.hearts==hp and m.width<1.,"Roccia contro il polline")
	s.world.cells.erase(Vector2i(-11,-28))
	for i in 115:
		h.step(s,.01)
	check(s.hearts==hp-1. and s.vel==speed,"Polline persistente senza spinta")
	for i in 130:
		h.step(s,.01)
	check(s.hearts==hp-1.,"Nube dissolta")
	var other := Hazard.new(Hazard.MOTH,Vector2(-9.5,-27.36))
	other.moth.hit(other,s)
	other.step(s,.85)
	check(Hazard.Moth.Regen.remaining_damage(other.moth.body)==1.,"Ritardo cura")
	other.step(s,.575)
	other.moth.hit(other,s)
	check(is_equal_approx(other.moth.body.wounds,1.5),"Cura interrotta a metà")
	other.step(s,2.)
	check(other.moth.body.wounds==0.,"Cura completa")
	for mode in ["laser","bomba","vicinanza"]:
		var trial := Rush.new("Viridia",1,1,false,false,false,{"hazards":[["Soffialia",-9.5,-27.36]],"nests":[],"fissures":[]})
		var enemy := trial.hazards[0]
		var moth := enemy.moth
		var perch := moth.center
		var tilt := moth.angle
		trial.pos = Vector2(-13.7,-28.+trial.HALF.y)
		enemy.step(trial,.1)
		check(absf(tilt)<=.65 and moth.on_bark(perch) and moth.center==perch and moth.angle==tilt,"Riposo sulla corteccia")
		match mode:
			"laser":
				trial.aim = Vector2.RIGHT
				trial.lightning()
			"bomba":
				trial.smash(perch+Vector2.LEFT,1.5)
			"vicinanza":
				trial.pos.x = perch.x-2.
				enemy.step(trial,.01)
		check(moth.phase==moth.Phase.CHARGE_UP,"Risveglio con "+mode)
		trial.pos.x = -17.
		for frame in 300:
			var before := moth.center
			enemy.step(trial,1./60.)
			check(absf(moth.angle)<=.65,"Testa sempre in alto")
			check(not trial.world.blocked(moth.center,moth.HALF),"Volo libero")
			if moth.phase==moth.Phase.REST:
				break
			check(before!=moth.center,"Volo continuo con "+mode)
		check(moth.phase==moth.Phase.REST and moth.on_bark(moth.center) and moth.center.distance_to(perch)>1.65 and moth.angle!=tilt,"Altro posatoio dopo "+mode)
	print("Soffialia ", "KO" if failed else "OK")
	quit(int(failed))
