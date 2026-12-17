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
var reached_lower_gallery := false
var threw_bomb := false
var detonated := false
var battery_charged := false
var health_hint_until := -1.
var boarded_hearts := 0.
var restored_hearts := 0.

func observe(s: Rush) -> void:
	descended = descended or s.pos.y<-2.85
	reached_lower_gallery = reached_lower_gallery or s.pos.y<-5.65
	if health_hint_until<0. and s.hearts<Rush.MAX_HEARTS:
		health_hint_until = s.time+5.
	for enemy in s.enemies:
		if enemy.kind=="red" and s.pos.distance_to(enemy.p)<4.4 and s.world.clear_path(s.pos,enemy.p):
			met_blob = true
			break

func record(event: Dictionary) -> void:
	match event.kind:
		"impact": dug = true
		"ladder": built_ladder = built_ladder or event.value>0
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
	var milestones := [descended,dug,built_ladder and reached_lower_gallery,met_blob,hit_blob,threw_bomb,detonated]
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
			return ["Ci servono 8 diamanti blu.","Scendi nella galleria sotto la nave.","Leva in basso sulla scala." if pad else "Premi ↓ o S sulla scala."]
		Lesson.DIG:
			return ["Apri un passaggio.","Mira alla parete a destra.","Tieni premuto %s con il raggio."%fire]
		Lesson.LADDER:
			if not built_ladder:
				return ["Cala la scala nel pozzo.","Allineati all’apertura a destra.",
					"Premi %s. Il tratto scivola fino in fondo."%ladder]
			return ["Allunga la scala e scendi.","Premi ancora %s per calare altri pezzi."%ladder,
				"Quando la scala ti raggiunge, premi ↓." if not pad else "Poi porta la leva in basso."]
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
			return ["Falla esplodere da lontano.","Arretra dopo averla lanciata.","Premi %s per detonarla."%("LB" if pad else "Q")]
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
		Lesson.DIG: return Map.PRACTICE_WALL
		Lesson.LADDER: return Map.PRACTICE_LADDER
		Lesson.BLOB, Lesson.FIRE:
			for enemy in s.enemies:
				if enemy.kind=="red" and enemy.home==Map.PRACTICE_BLOB:
					return enemy.p
			return Map.PRACTICE_BLOB
		Lesson.THROW: return Map.PRACTICE_BRECCIA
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
