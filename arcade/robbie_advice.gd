extends RefCounted
## Each expedition has its own guide. Read time only advances for the
## visible lesson. Re-evaluating the situation drops obsolete advice.

const Rush = preload("res://arcade/rush.gd")
const READ_TIME := 4.5
const LINES := {
	"spores":["Spore sulla tuta!","Arretra quando si gonfia.","Il gas viola lo addormenta."],
	"lava":["Lava letale!","Aspetta che si fermi","o scava sopra la sorgente."],
	"quartz":["Il quarzo trema!","Aspetta che le punte rientrino","o vola sopra di loro."],
	"spikes":["Occhio agli anelli!","Le punte salgono dal fondo.","Nuota sopra di loro."],
	"air":["Manca l’ossigeno!","Nuota verso la superficie","o cerca una sacca d’aria."],
	"cloud":["Tuta sporca, volo ridotto!","Aspira dal bordo della nube.","Lavati alla cascata o alla nave."],
	"acid":["Questa pozza è acida!","La tuta sporca frena il volo.","Lavati alla cascata o alla nave."],
	"spit":["Ti ha colpito il Blob Verde!","L’acido ha sporcato la tuta.","Lavati alla cascata o alla nave."],
	"trail":["Occhio alla scia viola!","Sporca la tuta e frena il volo.","Lavati alla cascata o alla nave."],
	"swim":["Hai %d secondi d’aria."%int(Rush.AIR_SECONDS),"Tieni il casco fuori dall’acqua","per riprendere fiato."],
	"gate":["Ho segnato il varco.","Tornaci con lo strumento","o il compagno giusto."],
}

var topic := ""
var prepared := 0
var _remaining := {}
var _blocked := 0.

func reset_trip() -> void:
	topic = ""
	_blocked = 0.
	prepared = 0

func blocked() -> void:
	_blocked = READ_TIME

func _unread(key: String) -> bool:
	return _remaining.get(key,READ_TIME)>0.

func _choose(s: Rush) -> String:
	if s.submerged and s.oxygen<=Rush.AIR_WARNING:
		return "air"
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
	if s.stain>0. and not s.washing and not s.stain_source.is_empty() and _unread(s.stain_source):
		return s.stain_source
	if _blocked>0. and s.cargo_used()>=s.levels.cargo:
		return "full"
	if s.submerged and _unread("swim"):
		return "swim"
	if s.cargo_used()>0 and _unread("cargo"):
		return "cargo"
	if prepared and s.gas_ammo[prepared] and s.at_ship() and _unread("prepared"):
		return "prepared"
	if s.near_gate>=0 and not s.lake_open() and _unread("gate"):
		return "gate"
	return ""

func update(s: Rush, dt: float) -> void:
	if not s.at_ship() or (prepared and not s.gas_ammo[prepared]):
		prepared = 0
	if s.cargo_used()<s.levels.cargo:
		_blocked = 0.
	topic = _choose(s)
	if topic=="full":
		_blocked = maxf(0.,_blocked-dt)
	elif topic not in ["","air"]:
		_remaining[topic] = maxf(0.,_remaining.get(topic,READ_TIME)-dt)

func lines(s: Rush, pad: bool) -> Array:
	if topic=="refill":
		return ["Jetpack in ricarica!", "Tieni %s per decollare"%("A" if pad else "Spazio"), "appena hai una tacca."]
	if topic=="prepared":
		var mode := Rush.GAS+prepared-1
		if s.mode==mode:
			return [Rush.MODES[mode]+" pronta!","Tieni premuto X e mira." if pad else "Tieni premuto il clic e mira.",
				"Rilascia per lanciare."]
		return [Rush.MODES[mode]+" pronta!","Selezionala con %s."%("B" if pad else str(mode+1)),
			"Tieni premuto X e rilascia." if pad else "Tieni il clic e poi rilascia."]
	if topic in ["cargo","full"]:
		var action := "Premi %s alla nave per scaricare."%("Back" if pad else "E")
		if topic=="cargo":
			return ["Gas e animali in bolla","Ogni bolla occupa un posto.",action]
		var reason := "Gas e animali usano le bolle."
		if s.levels.cargo==1:
			reason = "Il gas occupa l’unico posto." if s.gas_cargo else "Hai già un animale in bolla."
		return ["Bolle occupate  %d/%d"%[s.cargo_used(),s.levels.cargo],reason,action]
	return LINES[topic]
