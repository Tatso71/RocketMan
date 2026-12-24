extends RefCounted
## Ocra landing orders. Record real actions, including ones taken ahead of a prompt.
const Rush = preload("res://arcade/rush.gd")
const Map = preload("res://arcade/burrow.gd")
const BLUE_GOAL := 8
enum Lesson { DESCEND, DIG, LADDER, BLOB, FIRE, THROW, DETONATE, BLUE, DOCK, DONE }
var descended := false
var dug := false
var built_ladder := false
var met_blob := false
var hit_blob := false
var practice_blob_gone := false
var ladder_ready := false
var climb_started := false
var climbed_ladder := false
var threw_bomb := false
var detonated := false
var battery := preload("res://arcade/ship_battery.gd").new(false)
var battery_charged: bool:
	get: return battery.charged
	set(value): battery.charged = value
var health_hint_until := -1.
var boarded_hearts := 0.
var restored_hearts := 0.

func observe(s: Rush) -> void:
	# Only the two cells forming the passage count, even if dug early.
	dug = true
	for cell: Vector2i in Map.PRACTICE_DIG_CELLS:
		if s.world.cells.has(cell):
			dug = false
			break
	descended = descended or s.pos.y<-5.65
	var count := 0
	for cell: Vector2i in Map.PRACTICE_RUNG_CELLS:
		if s.world.rung(cell):
			count += 1
	built_ladder = count>0
	ladder_ready = count==Map.PRACTICE_RUNG_CELLS.size()
	if ladder_ready and s.climbing and s.vel.y>0.:
		climb_started = true
	if climb_started and s.pos.y-Rush.HALF.y>=-4.05:
		climbed_ladder = true
	if health_hint_until<0. and s.hearts<Rush.MAX_HEARTS:
		health_hint_until = s.time+5.
	for enemy in s.enemies:
		if enemy.kind=="red" and s.pos.distance_to(enemy.p)<4.4 and s.world.clear_path(s.pos,enemy.p):
			met_blob = true
			break

func record(event: Dictionary) -> void:
	match event.kind:
		"practice_ray_hit":
			met_blob = true
			hit_blob = true
		"pop":
			met_blob = true
			practice_blob_gone = true
		"zap":
			if practice_blob_gone:
				hit_blob = true
		"place": threw_bomb = threw_bomb or event.value==Rush.NORMAL
		"burst": detonated = true

func lesson(s: Rush) -> int:
	if battery_charged:
		return Lesson.DONE
	var milestones := [descended,dug,ladder_ready and climbed_ladder,met_blob,hit_blob,threw_bomb,detonated]
	for i in milestones.size():
		if not milestones[i]:
			return i
	return Lesson.BLUE if s.blue_available<BLUE_GOAL else Lesson.DOCK

func dock(s: Rush) -> bool:
	if lesson(s)!=Lesson.DOCK:
		return false
	battery_charged = true
	return true

func boarded(before: float,after: float) -> void:
	boarded_hearts = before
	restored_hearts = after-before

func ship_health_note() -> String:
	if restored_hearts>0.:
		var before := str(boarded_hearts).replace(".",",")
		var after := str(boarded_hearts+restored_hearts).replace(".",",")
		return "Cuore completato   ·   %s → %s"%[before,after]
	return "La nave completa il cuore parziale   ·   Es. 1,5 → 2"

func health_instructions(s: Rush,pad: bool) -> Array:
	if health_hint_until>s.time:
		return ["Tieni d’occhio i cuori.","La nave completa il cuore parziale.",
			"I cuori del tutto persi restano vuoti."]
	if s.time<4. and not descended and not battery_charged:
		return ["Hai 3 cuori.","Se si svuotano tutti, riparti dalla nave.",
			"Scendi con la leva sulla scala." if pad else "Premi ↓ o S per scendere."]
	return []

func instructions(s: Rush,pad: bool) -> Array:
	var fire := "X" if pad else "il clic sinistro"
	var ladder := "Y" if pad else "L"
	var up := "la leva in alto" if pad else "↑"
	match lesson(s):
		Lesson.DESCEND:
			return ["Ci servono 8 diamanti blu.","Scendi dalla scala a sinistra della nave.","Leva in basso sulla scala." if pad else "Premi ↓ o S sulla scala."]
		Lesson.DIG:
			var cleared := 0
			for cell: Vector2i in Map.PRACTICE_DIG_CELLS:
				if not s.world.cells.has(cell):
					cleared += 1
			return ["Apri il passaggio  ·  %d/2"%cleared,
				"Scava i due blocchi segnati vicino al pozzo.",
				"Tieni premuto %s con il raggio."%fire]
		Lesson.LADDER:
			if not ladder_ready:
					return ["Nel pozzo a destra serve una scala.","Costruiscila sul fondo.",
					"Premi %s per aggiungere i tratti."%ladder]
			return ["Sali alla galleria superiore.","Usa %s sulla scala."%up,
				"Alla cima spostati a destra."]
		Lesson.BLOB:
			return ["Occhio al Blob Rosso.","È più avanti, sulla destra.","Prendi la mira dal fondo della scala."]
		Lesson.FIRE:
			if practice_blob_gone:
				return ["Ora prova il raggio.","Selezionalo con %s."%("B" if pad else "1"),
					"Mira alla roccia e tieni %s."%fire]
			return ["Mira al blob e spara.","Resta a distanza e tieni %s."%fire,
				"Seleziona il raggio con %s."%("B" if pad else "1")]
		Lesson.THROW:
			return ["Apri la breccia con una bomba.","Seleziona la bomba con %s."%("B" if pad else "2"),
				"Tieni %s e rilascia verso la breccia."%fire]
		Lesson.DETONATE:
			return ["Falla esplodere da lontano.","Arretra: lo scoppio ti ferisce.","Premi %s per detonarla."%("LB" if pad else "Q")]
		Lesson.BLUE:
			return ["Diamanti blu  %d / %d"%[s.blue_available,BLUE_GOAL],
				"Avvicinati ai diamanti per raccoglierli.","Ce ne sono altri oltre la breccia."]
		Lesson.DOCK:
			return ["Riporta i diamanti alla Sfera.","Usa %s sulla scala per risalire."%up,
				"Alla nave premi %s per entrare."%("Back" if pad else "E")]
	return []

func target(s: Rush) -> Vector2:
	match lesson(s):
		Lesson.DESCEND, Lesson.DOCK: return Rush.START
		Lesson.DIG:
			for cell: Vector2i in Map.PRACTICE_DIG_CELLS:
				if s.world.cells.has(cell):
					return Vector2(cell)+Vector2(.5,.5)
			return Map.PRACTICE_WALL
		Lesson.LADDER: return Map.PRACTICE_LADDER
		Lesson.BLOB, Lesson.FIRE:
			for enemy in s.enemies:
				if enemy.kind=="red" and enemy.home==Map.PRACTICE_BLOB:
					return enemy.p
			return Map.PRACTICE_BLOB
		Lesson.THROW: return Map.PRACTICE_BRECCIA
		Lesson.DETONATE:
			return s.placed[0] if not s.placed.is_empty() else Map.PRACTICE_BRECCIA
		Lesson.BLUE:
			var closest := INF
			var point := Map.PRACTICE_BLUE
			for gem in s.loot:
				if gem.kind!="blue":
					continue
				var distance: float = s.pos.distance_squared_to(gem.p)
				if distance<closest and s.world.clear_path(s.pos,gem.p):
					closest = distance
					point = gem.p
			return point
	return Vector2.INF


func guide_station(s: Rush, current: int, target_point: Vector2) -> Vector2:
	# Leave the shaft and the intended approach clear.
	match current:
		Lesson.DESCEND: return Vector2(Map.SIDE_LADDER_X+.5,.5)
		Lesson.DIG: return Vector2(-4.65,-5.5)
		Lesson.LADDER: return Vector2(-1.5,-6.35)
		Lesson.BLOB, Lesson.FIRE: return Vector2(-1.25,-3.3)
		Lesson.THROW: return Vector2(1.6,-2.6)
		Lesson.DETONATE:
			if not s.placed.is_empty():
				var direction := Vector2(-1,0) if s.pos.x<=target_point.x else Vector2.RIGHT
				return target_point+direction*(s.bomb_radius()+.9)+Vector2(0,.6)
			return Vector2.INF
		Lesson.BLUE: return target_point+Vector2(-1,.65)
		Lesson.DOCK: return Vector2(Map.SHAFT,.5) if s.pos.y>-.6 else Vector2(Map.SIDE_LADDER_X+.5,-5.5)
	return Vector2.INF
