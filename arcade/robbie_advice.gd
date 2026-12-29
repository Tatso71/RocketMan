extends RefCounted
## Each expedition has its own guide. Read time only advances for the
## visible lesson. Re-evaluating the situation drops obsolete advice.

const Rush = preload("res://arcade/rush.gd")
const READ_TIME := 2.8
const JETPACK_INTERVAL := 30.
const READ_TIMES := {"fulmen":4.5, "cloud_scorpion":4., "cloud_pink":3.6, "trail":3.6, "acid":3.6, "spit":3.6, "cloud":3.6}
const LINES := {
	"fulmen":["Laggiù c’è un diamante viola!","Scendi la scala e stai","attento alla corrente!"],
	"jetpack_found":["Un jetpack!","Sembra ancora in ottimo stato!"],
	"jetpack_reminder":["Ehi, il jetpack è ancora là.","Lo portiamo con noi?"],
	"spores":["Spore sulla tuta!","Arretra quando si gonfia.","Il gas viola lo addormenta."],
	"lava":["Lava letale!","Hai portato i marshmallow?","Aspetta che smetta di colare."],
	"quartz":["Il cristallo baionetta trema!","Proprio lì dovevi sederti?","Vola o aspetta che rientri."],
	"spikes":["Occhio agli anelli!","Le punte salgono dal fondo.","Nuota sopra di loro."],
	"air":["Ossigeno esaurito!","Nuota verso la superficie","o cerca una sacca d’aria."],
	"cloud_scorpion":["Scorpiondino ha lasciato una nube verde petrolio.","Il gas resta qui. Una cascata pulirà la tuta."],
	"cloud":["Il gas verde. Bel travestimento!","Il residuo riduce la spinta del jetpack."],
	"cloud_pink":["Il gas viola ti dona un bel rosa!","Il gas aderisce alla tuta e frena il jetpack."],
	"acid":["Una doccia d’acido? Ottima idea.","L’acido colora la tuta e frena il jetpack."],
	"spit":["Il Blob Verde ti ha fatto la doccia!","L’acido ha sporcato la tuta."],
	"trail":["La scia viola ti ha vestito di rosa.","Il residuo riduce la spinta del jetpack."],
	"swim":["Hai %d secondi d’aria."%int(Rush.AIR_SECONDS),"Tieni il casco fuori dall’acqua","per riprendere fiato."],
	"gate":["Ho segnato il varco.","Tornaci con lo strumento","o il compagno giusto."],
	"bomb_hit":["Hey, stai cercando di ucciderti?","O di fare fuori me?","Allontanati prima di detonare."],
}

const AIR_LINES := [
	["Mi han detto che per voi umani","respirare è abbastanza importante.","Che ne dici di riemergere?"],
	["Branchie dimenticate?","Riemergi, prima che mi tocchi","spiegarti la respirazione."],
	["Aria quasi finita!","Io posso stare qui tutto il giorno.","Tu, invece, risali."],
]
const STAIN_QUIPS := [
	["La tuta è al dente.","Doccia? Offro io."],
	["Friggi anche tu?", "Io sento già odore di bruciato."],
	["Ti preferivo opaco.", "Forse è ora di lavarsi."],
	["Spero che sia la moda del pianeta.","Altrimenti siamo messi male."],
]
const STAIN_TOPICS := ["cloud","cloud_pink","cloud_scorpion","acid","spit","trail"]
const STAIN_QUIP_INTERVAL := 50.
const STAIN_QUIP_DELAY := 9.
var _stain_elapsed := 0.
var _stain_quip_remaining := 0.
var _stain_quip_index := -1
var _air_line := -1
const QUIPS := {
	"pepe":"Ti ha già adottato.",
	"electric_fungi":"Li volevi al dente?", "thief":"Controlla le tasche.",
	"luccivola":"Almeno lei sa parcheggiare.",
	"spikes":"Bella scelta di spiaggia.", "egg":"Oggi niente frittata.",
}
var _last_joke := -INF
var _discoveries := 0
var _discovery_time := 0.
var _quip := ""
var topic := ""
var prepared := 0
var _remaining := {}
var _blocked := 0.
var _full_cooldown := 0.

func reset_trip() -> void:
	topic = ""
	_blocked = 0.
	_full_cooldown = 0.
	prepared = 0
	_remaining.erase("bomb_hit")
	_stain_elapsed = 0.
	_stain_quip_remaining = 0.

func bomb_hit() -> void:
	_remaining["bomb_hit"] = 3.

func pack_found() -> void:
	_remaining["pack"] = READ_TIME
	_remaining["cargo"] = 0.

func blocked() -> void:
	if _blocked<=0. and _full_cooldown<=0.:
		_blocked = READ_TIME
		_full_cooldown = 12.

func _unread(key: String) -> bool:
	return _remaining.get(key,READ_TIMES.get(key,READ_TIME))>0.

func _choose(s: Rush) -> String:
	if s.submerged and s.oxygen<=Rush.AIR_WARNING:
		return "air"
	if _remaining.get("bomb_hit",0.)>0.:
		return "bomb_hit"
	if not s.fulmen_briefed and s.ladder_lesson_active():
		return "fulmen"
	if topic=="jetpack_found" and _unread(topic):
		return topic
	if is_inf(s.jetpack_reminder_at) and s.sees_jetpack():
		s.jetpack_reminder_at = s.time+JETPACK_INTERVAL
		return "jetpack_found"
	for h in s.hazards:
		if h.kind==Rush.Hazard.LAVA and not h.hidden and h.phase!=Rush.Hazard.Phase.IDLE and _unread("lava") and absf(s.pos.x-h.origin.x)<6. and s.world.clear_path(s.pos,h.origin-Vector2(0,.15)):
			return "lava"
		if h.gone or h.hidden or s.pos.distance_to(h.origin)>=4.:
			continue
		if h.kind==Rush.Hazard.QUARTZ and _unread("quartz") and (h.warning() or topic=="quartz"):
			return "quartz"
		# Let the player finish reading even after the rings contract.
		if h.kind==Rush.Hazard.SPIKE and _unread("spikes") and (h.warning() or topic=="spikes"):
			return "spikes"
	if s.swimming and not s.submerged and (s.fuel<Rush.RESTART_FUEL or topic=="refill") and _unread("refill"):
		return "refill"
	if s.stain>0. and not s.washing and not s.stain_source.is_empty():
		var stain_topic := "cloud_pink" if s.stain_source=="cloud" and s.chemical==2 else s.stain_source
		if _unread(stain_topic):
			return stain_topic
	if _blocked>0. and s.cargo_used()>=s.levels.cargo:
		return "full"
	if s.pack_bubbles and _remaining.get("pack",0.)>0.:
		return "pack"
	if s.submerged and _unread("swim"):
		return "swim"
	if not s.album.announcements.is_empty():
		return "discovery"
	if s.cargo_used()>0 and _unread("cargo"):
		return "cargo"
	if prepared and s.gas_ammo[prepared] and s.at_ship() and _unread("prepared"):
		return "prepared"
	if s.near_gate>=0 and not s.lake_open() and _unread("gate"):
		return "gate"
	if is_finite(s.jetpack_reminder_at) and s.gadget_visible("jetpack") and s.world.gadget_positions.has("jetpack"):
		if s.time>=s.jetpack_reminder_at:
			s.jetpack_reminder_at = s.time+JETPACK_INTERVAL
			_remaining["jetpack_reminder"] = READ_TIME
		if _remaining.get("jetpack_reminder",0.)>0.:
			return "jetpack_reminder"
	return ""

func update(s: Rush, dt: float) -> void:
	if not s.at_ship() or (prepared and not s.gas_ammo[prepared]):
		prepared = 0
	_full_cooldown = maxf(0.,_full_cooldown-dt)
	if s.cargo_used()<s.levels.cargo:
		_blocked = 0.
		_full_cooldown = 0.
	var next := _choose(s)
	if s.stain>.10 and not s.washing:
		_stain_elapsed += dt
	else:
		_stain_elapsed = 0.
		_stain_quip_remaining = 0.
	var can_joke := next.is_empty() and _stain_elapsed>=STAIN_QUIP_DELAY and s.grounded and not s.swimming \
		and s.invulnerable<=0. and s.hearts>0. and not s.practice_enabled and (not s.expedition_enabled or s.time>=12.)
	if can_joke:
		if _stain_quip_remaining<=0. and s.time-_last_joke>=STAIN_QUIP_INTERVAL:
			_stain_quip_index = (_stain_quip_index+1)%STAIN_QUIPS.size()
			_stain_quip_remaining = 2.6
			_last_joke = s.time
		if _stain_quip_remaining>0.:
			next = "stain_quip"
			_stain_quip_remaining -= dt
	else:
		_stain_quip_remaining = 0.
	if next=="air" and topic!="air":
		_air_line = (_air_line+1)%AIR_LINES.size()
	topic = next
	if topic=="discovery":
		var id := s.album.announcements[0]
		if _discovery_time<=0.:
			_discovery_time = 2.
			_discoveries += 1
			_quip = ""
			if _discoveries>=3 and s.time-_last_joke>=90. and QUIPS.has(id):
				_quip = QUIPS[id]
				_last_joke = s.time
				_discoveries = 0
		_discovery_time -= dt
		if _discovery_time<=0.:
			s.album.announcements.pop_front()
			topic = ""
	elif topic=="full":
		_blocked = maxf(0.,_blocked-dt)
	elif topic not in ["","air","stain_quip"]:
		_remaining[topic] = maxf(0.,_remaining.get(topic,READ_TIMES.get(topic,READ_TIME))-dt)
		if topic=="fulmen" and _remaining[topic]==0.:
			s.fulmen_briefed = true

func _cleaning_hint(s: Rush) -> String:
	var target := s.cleaning_target()
	if target.name=="Nave":
		return "Entra nella nave per lavarti." if s.at_ship() else "Nave a %d m. Rientra per lavarti."%ceili(target.distance)
	return "Cascata a %d m: lavati lì."%ceili(target.distance)

func lines(s: Rush, pad: bool) -> Array:
	if topic=="stain_quip":
		return STAIN_QUIPS[_stain_quip_index]+[_cleaning_hint(s)]
	if topic in STAIN_TOPICS:
		var message: Array = LINES[topic].duplicate()
		if not s.jetpack_available and message[1].contains("jetpack"):
			message[1] = "La tuta è contaminata."
		message.append(_cleaning_hint(s))
		return message
	if topic=="air" and s.oxygen>0.:
		return AIR_LINES[_air_line]
	if topic=="discovery":
		var id := s.album.announcements[0]
		var greeting := "Nuovo ostacolo memorizzato!" if Rush.Album.NATIVE_HAZARDS.has(id) else "Ehi, nuova specie memorizzata!"
		if Rush.Album.NATIVE_FLORA.has(id):
			greeting = "Nuova pianta memorizzata!"
		if Rush.Album.ENVIRONMENT.has(id):
			greeting = "Nuovo elemento ambientale memorizzato!"
		var progress := "Album   %d / %d"%[s.album.found.size(),s.album.names.size()]
		return [s.album.names[id],greeting,_quip if _quip!="" else progress]
	if topic=="refill":
		return ["Jetpack in ricarica!", "Tieni %s per decollare"%("A" if pad else "Spazio"), "appena hai una tacca."]
	if topic=="prepared":
		var mode := Rush.GAS+prepared-1
		if s.mode==mode:
			return [Rush.MODES[mode]+" pronta!","Tieni premuto X e mira." if pad else "Tieni premuto il clic e mira.",
				"Rilascia per lanciare."]
		return [Rush.MODES[mode]+" pronta!","Selezionala con %s."%("B" if pad else str(mode+1)),
			"Tieni premuto X e rilascia." if pad else "Tieni il clic e poi rilascia."]
	if topic=="pack":
		return ["Un pacchetto! Lo porto io.", "Torniamo alla nave per aprirlo.", "Premi %s al portello."%("Back" if pad else "E")]
	if topic in ["cargo","full"]:
		var action := "Premi %s alla nave per scaricare."%("Back" if pad else "E")
		if topic=="cargo":
			return ["Carico in bolla","Ogni bolla occupa un posto.",action]
		var reason := "Ogni bolla occupa un posto."
		if s.levels.cargo==1:
			reason = "Ho già le figurine in bolla." if s.pack_bubbles else "Hai già un ingrediente in bolla." if s.pending_ingredients else "Hai già un gadget in bolla." if s.gadget_cargo else "Il gas occupa l’unico posto." if s.gas_cargo else "Hai già un animale in bolla."
		return ["Bolle occupate  %d/%d"%[s.cargo_used(),s.levels.cargo],reason,action]
	return LINES[topic]
