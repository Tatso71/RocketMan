extends RefCounted
## Local progress across Arcade expeditions. Simulations stay in memory unless
## the game scene explicitly attaches a profile.
const Lapilli = preload("res://arcade/lapilli.gd")
const Hazard = preload("res://arcade/hazard.gd")
const Blobs = preload("res://arcade/blobs.gd")
const FILE := "user://arcade-encounters.cfg"
const REACH := .10
const PETS := {"sporello":"Sporello","luccivola":"Luccivola","mossback":"Mossback","echofin":"Echofin"}
const HAZARDS := {
	Hazard.Bloom.SMALL:"death_spore",Hazard.Bloom.MEDIUM:"death_spore",Hazard.Bloom.LARGE:"death_spore",
	Hazard.Flea.NAME:"hotel_flea",
	Hazard.Frog.NAME:"lingualunga",
	Hazard.Jelly.NAME:"scaldino",
	Hazard.Bomber.NAME:"bombardino",
	Hazard.Geode.NAME:"falso_geode",
	Hazard.Beetle.NAME:"gemmivoro",
	Hazard.Worm.NAME:"verme",
	Hazard.Spore.NAME:"miopia",
	Hazard.Armadillo.NAME:"corazzap",
	Hazard.Welder.STRAIGHT:"welder", Hazard.Welder.DOUBLE:"welder", Hazard.Welder.HEAVY:"welder",
	Hazard.BAT:Hazard.Colony.ALBUM_ID,
	Hazard.Vent.NAME:"cirripede",
	Hazard.RUMBLE:"rimbombo",
	Hazard.MOTH:"soffialia", Hazard.SEED:"saltabaccello", Hazard.LIANA:"liana", Hazard.AGAVE:"agave", Hazard.SCORPION:"scorpiondino", Hazard.CACTUS:"sputaspine",
	Hazard.LAVA:"lava", Hazard.QUARTZ:"quartz", Hazard.SPIKE:"spikes", Hazard.FUNGUS:"puffball"
}
const ENVIRONMENT := {"lava":Hazard.LAVA}
const CRYSTAL := "ombra_crystal"
const BUD := "viridia_bud"
const Wetland = preload("res://arcade/duna_wetland.gd")
const NATIVE_FLORA := {CRYSTAL:"Cristallo timido",BUD:"Bocciolo pendulo",
	"duna_tifa":Wetland.PLANTS[0],"duna_rosetta":Wetland.PLANTS[1],"duna_felce":Wetland.PLANTS[2],
	"duna_carice":Wetland.PLANTS[3],"duna_soldinella":Wetland.PLANTS[4]}
const NATIVE_HAZARDS := {
	"death_spore":Hazard.Bloom.NAME,
	"hotel_flea":Hazard.Flea.NAME,
	"lingualunga":Hazard.Frog.NAME,
	"scaldino":Hazard.Jelly.NAME,
	"lapilli":Lapilli.NAME,
	"bombardino":Hazard.Bomber.NAME,
	"falso_geode":Hazard.Geode.NAME,
	"gemmivoro":Hazard.Beetle.NAME,
	"verme":Hazard.Worm.NAME,
	"miopia":Hazard.Spore.NAME,
	"corazzap":Hazard.Armadillo.NAME,
	"welder":"Saldatore Pazzo",
	Hazard.Colony.ALBUM_ID:Hazard.Colony.NAME,
	"cirripede":Hazard.Vent.NAME,
	"rimbombo":Hazard.RUMBLE,
	"agave":Hazard.AGAVE,"soffialia":Hazard.MOTH,"saltabaccello":Hazard.SEED,"liana":Hazard.LIANA,"scorpiondino":Hazard.SCORPION,"sputaspine":Hazard.CACTUS,
	"electric_fungi":"Fungo elettrico","quartz":Hazard.QUARTZ_NAME,
	"spikes":Hazard.SPIKE,"puffball":Hazard.FUNGUS
}
var names := PETS.duplicate()
var found := {}
var announcements: Array[String] = []
var _path := ""
var dirty := false

func _init() -> void:
	for kind in Blobs.NAMES:
		names[kind] = "Blob "+Blobs.NAMES[kind]
	names["pepe"] = "Pepe"
	names.merge(NATIVE_HAZARDS)
	names.merge(ENVIRONMENT)
	names.merge(NATIVE_FLORA)

static func enemy_id(e: Dictionary) -> String:
	if e.has("birth") or e.get("stage","")=="egg":
		return ""
	return "pepe" if e.has("stage") else e.kind

func observe(s, id: String, center: Vector2, half: Vector2) -> void:
	if not names.has(id) or found.has(id):
		return
	var gap: Vector2 = ((center-s.pos).abs()-s.HALF-half).max(Vector2.ZERO)
	if gap.length_squared()>REACH*REACH or not s.world.clear_path(s.pos,center):
		return
	record(id,s.world.planet)

func record(id: String, planet: String) -> void:
	if not names.has(id) or found.has(id):
		return
	found[id] = planet
	announcements.append(id)
	dirty = true

func obstacles(s) -> void:
	if not found.has("lapilli"):
		for nest in s.lapilli:
			for p in s.lapilli[nest].positions:
				observe(s,"lapilli",p,Lapilli.HALF)
	for c: Vector2 in s.world.wetland:
		if s.world.wetland[c] in Wetland.PLANTS and Wetland.supported(s.world,Vector2i(c.floor()),s.world.wetland[c]):
			var factor: float = s.world.plant_scales.get(c,1.)
			observe(s,NATIVE_FLORA.find_key(s.world.wetland[c]),c+Vector2(0,.4)*factor,Vector2(.44,.4)*factor)
	if not found.has(BUD):
		for cell: Vector2i in s.world.buds:
			if s.world.bud_visible(cell):
				observe(s,BUD,s.world.bud_center(cell),Vector2(.4,.4))
	if not found.has("electric_fungi"):
		for i in s.fungi.caps.size():
			if s.fungi.exposed[i]:
				observe(s,"electric_fungi",s.fungi.caps[i],Vector2(.42,.28))
	for h in s.hazards:
		if h.gone or h.hidden:
			continue
		var id: String = HAZARDS[h.kind]
		if found.has(id):
			continue
		if h.jelly:
			observe(s,id,h.jelly.center,Hazard.Jelly.HALF)
			continue
		if h.bomber:
			observe(s,id,h.bomber.center,Hazard.Bomber.HALF)
			continue
		if h.geode:
			if h.geode.state!=Hazard.Geode.State.CLOSED:
				observe(s,id,h.origin+Vector2(0,.5),Vector2(.6,.5))
			continue
		if h.bloom:
			if h.bloom.rooted:
				observe(s,id,h.bloom.center,Vector2.ONE*h.bloom.radius)
			continue
		if h.flea:
			observe(s,id,h.flea.center,Hazard.Flea.HALF)
			continue
		if h.frog:
			observe(s,id,h.frog.center,Hazard.Frog.HALF)
			continue
		if h.beetle:
			observe(s,id,h.beetle.center,Hazard.Beetle.HALF)
			continue
		if h.worm:
			observe(s,id,h.worm.center,Vector2(.44,.44))
			continue
		if h.spore:
			observe(s,id,h.origin,Vector2(.44,.44))
			continue
		if h.armadillo:
			observe(s,id,h.armadillo.center,Hazard.Armadillo.HALF)
			continue
		if h.welder:
			observe(s,id,Vector2(h.welder.x,h.origin.y-.5),Vector2(.42,.35))
			continue
		match h.kind:
			Hazard.BAT:
				for b in h.swarm.bats:
					if not b.dead:
						observe(s,id,b.p,Hazard.Colony.HALF)
			Hazard.Vent.NAME:
				observe(s,id,h.target_center(),Vector2(.35,.35))
			Hazard.RUMBLE:
				observe(s,id,h.rumble.center,h.rumble.HALF)
			Hazard.MOTH:
				observe(s,id,h.moth.center,Vector2(.46,.38))
			Hazard.SEED:
				observe(s,id,h.origin+Hazard.Seed.CENTER,Hazard.Seed.HALF)
			Hazard.AGAVE,Hazard.CACTUS:
				observe(s,id,h.origin+Vector2(0,.55),Vector2(.58,.52))
			Hazard.LIANA:
				observe(s,id,h.vine_head(),Vector2(.44,.44))
			Hazard.SCORPION:
				observe(s,id,h.origin+Hazard.STINGER,Vector2(.22,.2))
			Hazard.LAVA:
				# The mouth remains accessible during the safe part of the cycle.
				observe(s,id,h.origin-Vector2(0,.1),Vector2(Hazard.HALF_STREAM,.1))
				if h.stream_bottom>h.stream_top:
					var mid: float = (h.stream_bottom+h.stream_top)*.5
					observe(s,id,h.origin-Vector2(0,mid),Vector2(Hazard.HALF_STREAM,mid-h.stream_top))
			Hazard.FUNGUS:
				observe(s,id,h.origin+Vector2(0,.55),Vector2(.44,.4))
			_:
				var half_height := maxf(.06,h.extension()*.48)
				observe(s,id,h.origin+Vector2(0,half_height),Vector2(.4,half_height))

func open_profile(path: String) -> Error:
	var cfg := ConfigFile.new()
	if FileAccess.file_exists(path):
		var result := cfg.load(path)
		if result!=OK:
			return result
		if cfg.get_value("album","version")!=1:
			return ERR_INVALID_DATA
		for id in names:
			var planet = cfg.get_value("found",id,"")
			if planet is String and not planet.is_empty():
				found[id] = planet
	_path = path
	return OK

func save() -> Error:
	if not dirty or _path.is_empty():
		return OK
	var cfg := ConfigFile.new()
	cfg.set_value("album","version",1)
	for id in found:
		cfg.set_value("found",id,found[id])
	var tmp := _path+".tmp"
	var result := cfg.save(tmp)
	if result==OK:
		result = DirAccess.rename_absolute(tmp,_path)
	if result==OK:
		dirty = false
	return result
