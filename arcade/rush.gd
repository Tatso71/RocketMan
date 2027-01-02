extends RefCounted

const Burrow = preload("res://arcade/burrow.gd")
const ElectricFungi = preload("res://arcade/electric_fungi.gd")
const Hazard = preload("res://arcade/hazard.gd")
const Gems = preload("res://arcade/gem_economy.gd")
const Belt = preload("res://arcade/belt.gd")
const Intake = preload("res://arcade/intake.gd")
const GasBurst = preload("res://arcade/gas_burst.gd")
const Throw = preload("res://arcade/throw_arc.gd")
const Wave = preload("res://arcade/pressure_wave.gd")
const HERO_SCALE := 0.75
const Sandstorm = preload("res://arcade/duna_storm.gd")
const Storm = preload("res://arcade/fulmen_storm.gd")
const CLIMB_SPEED := 2.55
const LADDER_EXIT_MARGIN := 1.0
const HALF := Vector2(0.375,0.87)*HERO_SCALE
const Spider = preload("res://arcade/spider.gd")
const Blobs = preload("res://arcade/blobs.gd")
const PET_SCALE := .8
const MOSS_HALF := Vector2(.4,.41)*PET_SCALE
const ECHO_HALF := Vector2(.4,.52)*PET_SCALE
const TIP := 1.15*HERO_SCALE
const GAS_TINT := [Color.TRANSPARENT,Color("a7ff34"),Color("ff46c6"),Color(GasBurst.PETROL)]
const GOAL := 50
const CUBE_COST := 1
const AIR_SECONDS := 12.
const AIR_WARNING := .3
const MAX_HEARTS := 3
const HEART_HALF := Vector2(.26,.25)
const HEART_HEAL := 1.
const STUDY_COST := 5
const COSTS := [5,10,15]
const TEAM_COSTS := [5,10]
const CARGO_COSTS := [5,10]
const MAX_BUBBLES := 3
const GAS_COST := 2
const FULL_VIAL := Burrow.GasPocket.FULL
const BOMB_STEP := .38
const PRESSURE_MARGIN := 1.5 # Half a metre of damage and one more metre of push.
const BOMB_SELF_MAX_DAMAGE := 1.
const BOMB_TUTORIAL_MAX_DAMAGE := .5
const BOMB_SPILL_FRACTION := .20
const BOMB_SPILL_LIMIT := 8
const BOMB_PICKUP_DELAY := .8
const LAUNCH_DELAY := .14
const MODES := ["Raggio","Bomba normale","Aspiratore","Bomba verde","Bomba viola","Sovraccarico"]
const MODE_ICONS := ["arc_ray","arcade_bomb","gas_intake","gas_bomb_green","gas_bomb_violet","overload_bomb"]
const RAY := 0
const NORMAL := 1
const SUCTION := 2
const GAS := 3
const OVERLOAD := 5
const Lapilli = preload("res://arcade/lapilli.gd")
const FUNGUS_PIECE := "cursed_fungus"
const SilkEgg = preload("res://arcade/concordia/egg.gd")
var silk_eggs: Array[SilkEgg] = []
var spider_safe := 0.
const INGREDIENTS := {SilkEgg.ITEM:"Bava di ragno",Web.Widow.HEART:"Cuore di mamma ragno",Lapilli.ITEM:"Scheggia di madre terra",Hazard.Jelly.ITEM:"Nucleo ardente",Hazard.Bomber.ITEM:"Uovo di lava",Hazard.Frog.ITEM:"Lingua appiccicosa fuxia",Hazard.Beetle.MOTHER:"Gemma madre",Hazard.Worm.TOOTH:"Dente di verme antipatico",Hazard.Armadillo.SCALE_ITEM:"Scaglia dura elettrica",Hazard.Colony.WING_ITEM:"Ali di pipistrello","iron_ash":"Cenere di ferro","scream_drop":"Goccia d’urlo","fairy_wing_piece":"Pezzo d’ala fatato","pod_shell":"Gusci di baccello",FUNGUS_PIECE:"Pezzetti di funghi elettrici maledetti"}
const TOOLS := {"sonar":"Radar","magnet":"Magnete","ray":"Raggio","filter":"Filtro tuta",
	"workshop":"Officina nave","ladder":"Scala",
	"bomb":"Bombe","vacuum":"Aspiratore","cargo":"Carico"}
const TOOL_ICONS := {"sonar":"radar","magnet":"arcade_magnet","ray":"arc_ray","filter":"suit_filter",
	"workshop":"ship_workshop","ladder":"ladder",
	"bomb":"arcade_bomb","vacuum":"gas_intake","cargo":"bubble_pack"}
const JETPACK_REFILL := Belt.JETPACK_REFILL
const FUEL_BARS := 5
const RESTART_FUEL := 1. / FUEL_BARS
const ECHOFIN_RATE := 1.2
const LADDER_LIMITS := [1,4,10,0] # Zero fills the entire shaft.
var ladder_drop := {}
var ladder_drop_id := 0
# The future radar menu selects one layer. Animal discovery keeps its own rules.
const Album = preload("res://arcade/encounter_album.gd")
const ANIMALS := "animals"
const SONAR_LIMIT := 3
const SCANS := ["Direzione","Distanza","Nome della specie","Tutte le creature"]
const MAGAZINE := 4
const BUBBLE_RADIUS := 3.18
const ARC_RANGE := 6.7
const PULSE := 0.172
const NAMES := Album.PETS
const GIFTS := {"sporello":"Filtra gas e spore","luccivola":"Luce e richiamo gemme","mossback":"Bombe maxi","echofin":"Volo lungo · Ricarica +20%"}
const GEM_HALF := Vector2(.146,.175)
const MAGNET_RADIUS := 1.55
const MAGNET_STEP := .6
const BLOB_GEM_CHANCE := Gems.BLOB_CHANCE
const HOVER := .105
const BOB := .047
const START := Vector2(Burrow.SHAFT,HALF.y)
var world: Burrow
var heat_arrivals: Dictionary[Vector2i,float] = {}
var heat_cycle := -1
var fog_layers: Array[float] = []
var fungi: ElectricFungi
const Web = preload("res://arcade/concordia/trap.gd")
var webs: Array[Web] = []
var snare: Web
var web_grace := 0.
var captor: Hazard.Geode
var gripping_agave: Hazard
# Per expedition, each nest is the persistent identity of exactly one shard.
var lapilli: Dictionary[Vector2,Lapilli] = {}
var carried_shards: Array[Vector2] = []
var hazards: Array[Hazard] = []
var album := Album.new()
var sonar_target := ANIMALS
var rng := RandomNumberGenerator.new()
var _gem_rng := RandomNumberGenerator.new()
var pos := START
var vel := Vector2.ZERO
var buddy := START + Vector2(-1.65,.46)
# Allow for the thrusters, antenna and hover motion inside a one-cell shaft.
const BUDDY_HALF := Vector2(.35,.47)
var buddy_ladder_direction := -1.
var buddy_single_file := false
var buddy_side := -1.
var buddy_travel_dir := 1.
var buddy_velocity := Vector2.ZERO
var buddy_route := PackedVector2Array()
var buddy_replan := 0.
# Quote di pilota e Robbie negli ultimi 0,18 s a 60 Hz.
const TAIL_DELAY := .06
var _tail_heights := PackedVector2Array()
var _tail_head := 0
var _tail_age := 0.
var ingredient_flights := {}
var buddy_turn_candidate := 0.
var buddy_turn_time := 0.
var buddy_blocked_time := 0.
var tutorial_guiding := false
var facing := 1.0
var aim := Vector2.RIGHT
var grounded := true
var climbing := false
var grip_lock := 0.
var fulmen_briefed := false
var fulmen_descended := false
var jetpack_reminder_at := INF
var swimming := false
var oxygen := 1.
var submerged := false
var breath_wait := 0.
var known_gates := {}
var near_gate := -1
var acid := 0
var washing := false
var stain := 0.0
var chemical := 0
var cloud_id := 0
var thrust := false
var fuel := 1.0
var jet_restarting := false
var squash := 0.0
var invulnerable := 0.0
var respawn_shield_until := 0.
var geode_escape_until := 0.
var next_flea_attack := 0.
var flea_crowds := {}
var next_crowd_check := 0.
var bite_wait := 0.0 # Colony bites must not confer immunity to live ladders.
var sandstorm: Sandstorm
var time := 0.0
var hearts := float(MAX_HEARTS)
var stain_source := ""
var death_cause := ""
var last_hearts := 0.
var bombs := MAGAZINE
var recharge := 0.0
var bomb_wait := 0.0
var sway := Vector2.ZERO
var sway_speed := Vector2.ZERO
var gems := 0
var diamond_balance := 0
var blue_available := 0
class Crew:
	var studied := {}
	var aboard := {}
	var squad: Array[String] = []

var crew := Crew.new()
var studied: Dictionary:
	get: return crew.studied
var aboard: Dictionary:
	get: return crew.aboard
var squad: Array[String]:
	get: return crew.squad
var robbie_pickup_at := 0.
var levels := {"robbie":1,"sonar":1,"magnet":1,"ray":1,"filter":1,"workshop":1,"ladder":1,
	"bomb":1,"vacuum":1,"cargo":1,"team":1}
# Stock is measured in percent of one vial, separately for each colour.
var gas_bank := [0,0,0]
var death_spore_gas := 0 # Gas X has no assigned colour in the campaign.
var corazzap_gas := 0 # Gas X is undecided. Only the dedicated trial enables green.
var cirripede_gas := 0 # Gas X is undecided. Only previews enable a substitute.
var gas_ammo := [0,0,0]
var gas_cargo: Array[Dictionary] = []
var gas_bursts: Array[GasBurst] = []
var intake := Intake.new()
var belt := Belt.new()
var cargo_hint := 0.
var pending_gems := {}
var pending_ingredients := {}
var stored_ingredients := {}
var lost_ingredients := 0
var pending_spent := 0
var lost_bubbles := 0
var lost_crystals := 0
var order := [RAY,NORMAL,SUCTION,GAS,GAS+1,OVERLOAD]
var mode := RAY
var winding := 0.
var flights: Array[Dictionary] = []
var rock_hint := ""
var rock_hint_time := 0.
var rock_hint_at := Vector2.ZERO
var score := 0
var charge := 0.0
var pulse_wait := 0.0
var endpoint := Vector2.ZERO
var pulse_aim := Vector2.RIGHT
var fork := Vector2.ZERO
var fork_time := 0.0
var coyote := 0.1
var buffer := 0.0
const VINE_KICK_TIME := .31
var vine_kick_left := 0.
var vine_kick_end := 0.
var vine_kick_ground := false
var boost := 0.0
var boost_wait := 0.0
var boost_dir := Vector2.RIGHT
var ended := false
var won := false
var completed := false
var enemies: Array[Dictionary] = []
var friends: Array[Dictionary] = []
var joined := {}
var placed: Array[Vector2] = []
var chain_wait := -1.0
var loot: Array[Dictionary] = []
var heart_bonus: Dictionary
var events: Array[Dictionary] = []
var changed: Array[Vector2i] = []
var dug := 0
var blobs := Blobs.new()
var thief := Blobs.Thief.new()
var popped := 0
var gem_counts := {}
const Expedition = preload("res://arcade/ocra_expedition.gd")
var expedition_enabled := false
var expedition_returned := false
var practice_enabled := false
var builder_available: bool:
	get: return belt.slots.has("builder") and belt.available(self,"builder")

var jetpack_available: bool:
	get: return belt.found.has("jetpack") and not practice_enabled
var gadget_cargo: Array[Dictionary] = []
const PACK_ICON := "sticker_pack"
const CardOpening = preload("res://arcade/album/opening.gd")
var pack_drops := {}
var pack_bubbles: Array[Dictionary] = []
var delivered_cards: Array[String] = []
var pack_receipts: Array[Dictionary] = []
var collected_packs := {}

static func pack_icon(count: int) -> String:
	return PACK_ICON+"_"+str(count)

func pack_scan_enabled() -> bool:
	return not world.sticker_packs.is_empty() and belt.slots.has("sonar") and belt.levels.sonar>=2

func parcels() -> Array:
	return gadget_cargo if pack_bubbles.is_empty() else gadget_cargo+pack_bubbles

func pack_position(cell: Vector2i) -> Vector2:
	return pack_drops[cell].p if pack_drops.has(cell) else Vector2(cell)+Vector2(.5,.5)

func _update_pack(dt: float) -> void:
	for cell: Vector2i in world.sticker_packs:
		if collected_packs.has(cell) or world.cells.has(cell):
			continue
		if not pack_drops.has(cell):
			pack_drops[cell] = {"p":pack_position(cell),"v":Vector2(0,5.7),"phase":0.,"age":0.}
		var drop_item: Dictionary = pack_drops[cell]
		drop_item.age += dt
		_fall_or_hover(drop_item,dt,Vector2(.20,.29),.21)
		var at: Vector2 = drop_item.p
		if drop_item.age<.32 or pos.distance_to(at)>.76 or not world.clear_path(pos,at):
			continue
		if cargo_used()>=levels.cargo:
			_full_hint()
			continue
		var count: int = world.sticker_packs[cell]
		pack_bubbles.append({"cell":cell,"cards":CardOpening.pack_cards(count,cell),"p":at})
		collected_packs[cell] = true
		pack_drops.erase(cell)
		emit("pack_found",at)

func carrying_gadget(kind: String) -> bool:
	return thief.cargo.get("gadget","")==kind or gadget_cargo.any(func(b): return b.gadget==kind)

func gadget_visible(kind: String) -> bool:
	return not belt.found.has(kind) and not carrying_gadget(kind)

func shows_help() -> bool:
	return world.planet in ["Cenere","Ocra"]

func ladder_lesson_active() -> bool:
	return world.planet=="Fulmen" and not fulmen_descended and time>=Storm.HITS[0].x+Storm.FLASH_END

func sees_jetpack() -> bool:
	if world.planet!="Fulmen" or not world.gadget_positions.has("jetpack") or not gadget_visible("jetpack"):
		return false
	var at := jetpack_display_position()
	return pos.distance_squared_to(at)<6.5*6.5 and world.clear_path(pos,at)

func jetpack_display_position() -> Vector2:
	return world.gadget_positions.jetpack+Vector2(0.,.21+.09*sin(time*3.))

func descent_window() -> float:
	for y in range(Burrow.Mine.ENTRY.y,0):
		if not world.rung(Vector2i(Burrow.Mine.ENTRY.x,y)):
			return -1.
	return Storm.descent_window(time,-Burrow.Mine.ENTRY.y,CLIMB_SPEED,world.event_interval)

func repopulate_roosts() -> void:
	if world.planet!="Fulmen":
		return
	bite_wait = 0.
	for h in hazards:
		if h.swarm:
			h.swarm = Hazard.Colony.new(h.origin,world.roost(h.origin))
			h.gone = false

func add_cirripede(cell: Vector2i, data: Array) -> void:
	var h: Hazard = Hazard.cirripede(cell,data)
	hazards.append(h)
	if not world.plant_roots.has(h.support):
		world.plant_roots[h.support]=[]
	world.plant_roots[h.support].append(h)

func _init(planet := "Ocra", gem_seed := randi(), spawn_seed := randi(), training := false, discover_jetpack := false, expedition := false, map_patch: Variant = null, build_trial := Callable()) -> void:
	for kind in Gems.TIERS:
		gem_counts[kind] = 0
	practice_enabled = training and planet=="Ocra"
	expedition_enabled = expedition and planet=="Ocra"
	if not practice_enabled and not expedition_enabled and not discover_jetpack and planet not in ["Fulmen","Duna"]:
		belt.discover("jetpack")
	if practice_enabled or expedition_enabled:
		order.assign([RAY,NORMAL])
	if planet=="Duna":
		sandstorm = Sandstorm.new()
	world = Burrow.new(Burrow.SEEDS[planet],planet,practice_enabled,expedition_enabled)
	var authored := preload("res://arcade/editor/map_design.gd")
	if build_trial.is_valid():
		build_trial.call(world)
	else:
		authored.apply(world,authored.read(world) if map_patch==null else map_patch)
	for c: Vector2i in world.silk_eggs:
		silk_eggs.append(SilkEgg.new(c))
		world.silk_supports[c+Vector2i.DOWN] = true
	for area: Rect2i in world.webs.values():
		webs.append(Web.new(area))
	# Harden only the playable copy. Erasing a plate in the editor preserves its substrate.
	for top: Vector2i in world.thermal_plates:
		world.cells[top+Vector2i.UP] = Burrow.CORE
	if sandstorm:
		sandstorm.configure(world)
	if not build_trial.is_valid():
		world.liquid.start_flow()
	var biome := Burrow.biome(planet)
	fungi = ElectricFungi.new(world.electric_caps)
	fungi.step(self,0.)
	for cell: Vector2i in world.vents:
		add_cirripede(cell,world.vents[cell])
	var encounters: Dictionary = world.hazard_positions
	for kind in encounters:
		for origin in encounters[kind]:
			if kind==Lapilli.NAME:
				if planet=="Vulcania" and not lapilli.has(origin) and Lapilli.fits(world,origin):
					var swarm := Lapilli.new(origin,spawn_seed)
					lapilli[origin] = swarm
					loot.append(swarm.shard_at(origin))
				continue
			var hazard := Hazard.new(kind,origin,world.roost(origin))
			if hazard.flea:
				hazard.flea.color = world.flea_colors.get(origin,0)
				hazard.flea.settle(world)
			if hazard.bloom:
				hazard.bloom.rng.seed = spawn_seed ^ hash(origin)
			if hazard.bloom or hazard.geode:
				if not world.plant_roots.has(hazard.support):
					world.plant_roots[hazard.support] = []
				world.plant_roots[hazard.support].append(hazard)
			if hazard.worm:
				hazard.worm.hearing = world.worm_hearing.get(origin,Hazard.Worm.HEARING)
			if hazard.rumble:
				# Replace the terrain only in the playable copy. Erasing the brush restores it.
				world.cells.erase(hazard.rumble.home)
				world.living_rocks[hazard.rumble.home] = true
			if hazard.moth:
				hazard.moth.settle(world,spawn_seed ^ hash(origin))
			if hazard.seedling:
				hazard.seedling.pause_rng.seed = spawn_seed ^ hash(origin)
			hazards.append(hazard)
			if kind in [Hazard.AGAVE,Hazard.CACTUS]:
				for cell in [hazard.support,hazard.support+Vector2i.UP]:
					if world.cells.has(cell):
						if not world.plant_roots.has(cell):
							world.plant_roots[cell] = []
						world.plant_roots[cell].append(hazard)
			if kind==Hazard.QUARTZ:
				world.quartz_supports[hazard.support] = true
	heart_bonus = {"p":world.site.heart,"v":Vector2.ZERO,"phase":0.}
	rng.seed = 1971
	_gem_rng.seed = gem_seed
	blobs.spawn_rng.seed = spawn_seed
	for kind in world.creature_positions:
		friend(kind,world.creature_positions[kind])
	for nest in world.site.nests:
		var kind: String = nest.kind
		var at: Vector2 = nest.p
		var respawn: bool = nest.get("respawn",true)
		if kind=="thief":
			if not thief.active:
				_spawn_blob(kind,at,null,false)
			continue
		# Standalone editor placements keep their species even at zero spawn weight.
		if respawn and Blobs.PROFILES[biome].weights[kind]==0:
			kind = blobs.roll_kind(planet,nest.kind=="violet" and blobs.needs_flyer(world,nest.hole))
			if kind=="":
				continue
			if nest.kind!="violet":
				at.y = floorf(at.y)+Blobs.HALF[kind].y
		var spawn_half: Vector2 = Blobs.HALF[kind]
		if not respawn or world.blocked(at,spawn_half):
			var anchor := Vector2(Vector2i(at.floor()))+Vector2(.5,.5)
			var fitted := Blobs.placement(world,anchor,kind)
			if not fitted.is_finite():
				spawn_half = spawn_half.min(Vector2(.49,.49))
				fitted = Blobs.placement(world,anchor,kind,spawn_half)
			if not fitted.is_finite():
				continue
			at = fitted
		var e := _spawn_blob(kind,at,null,respawn)
		if spawn_half!=Blobs.HALF[kind]:
			e.spawn_half = spawn_half
		if e.fissure:
			e.fissure.suspended = nest.kind=="violet"
			e.fissure.origin = nest.hole
	for origin in world.fissure_positions:
		var suspended: bool = not world.cells.has(Vector2i(origin.floor())+Vector2i(0,-1))
		var kind := blobs.roll_kind(planet,suspended and blobs.needs_flyer(world,origin))
		if kind.is_empty():
			continue
		var fissure := Blobs.Fissure.new(kind,origin,blobs.reserve(Blobs.SPLITS[biome]))
		fissure.suspended = suspended
		fissure.cooldown = 0.
		blobs.fissures.append(fissure)
	if practice_enabled:
		var training_blob := _spawn_blob("red",Burrow.PRACTICE_BLOB,null,false)
		training_blob.practice_patrol = true
	for p in world.site.diamonds:
		loot.append({"p":p,"v":Vector2.ZERO,"age":0.0,"kind":"blue"})
	for gem in world.site.colored_diamonds:
		loot.append({"p":gem.p,"v":Vector2.ZERO,"age":0.0,"kind":gem.kind})

# Rebuild only missing follower actors on arrival. Wild animals and bubbles
# belong to this expedition, while deposited companions travel with the ship.
func board_crew(shared: Crew) -> void:
	crew = shared
	for kind in aboard:
		if not joined.has(kind):
			joined[kind] = joined.size()
		if not friends.any(func(f): return f.kind==kind):
			friend(kind,START)

func local_deliveries() -> int:
	var count := 0
	for kind in world.creature_positions:
		if aboard.has(kind):
			count += 1
	return count

func friend(kind: String, p: Vector2) -> void:
	friends.append({"kind":kind,"p":p,"home":p,"spawn":p,"phase":rng.randf()*TAU,"v":Vector2.ZERO,"dir":1.,
		"seen":false,"flee":0.})

func at_ship() -> bool:
	return absf(pos.x-Burrow.SHAFT)<1.35 and pos.y>=HALF.y-.02 and pos.y<1.6

func ability(kind: String) -> String:
	return GIFTS[kind] if studied.has(kind) else ""

func dock() -> bool:
	if not at_ship() or ended:
		return false
	_service_suit()
	hearts = minf(MAX_HEARTS,ceilf(hearts))
	for kind in joined:
		aboard[kind] = true
		if expedition_enabled and kind=="luccivola" and not studied.has(kind):
			studied[kind] = true
			if squad.size()<levels.team:
				squad.append(kind)
	for bubble in gadget_cargo:
		belt.discover(bubble.gadget)
	for box in pack_bubbles:
		var rewards := {}
		for i in box.cards.size():
			var id: int = box.cards[i]
			var card: String = CardOpening.NAMES[id]
			if card in delivered_cards:
				var reward: Dictionary = CardOpening.PAYOUT[CardOpening.RARITY[id]]
				rewards[i] = reward
				gem_counts[reward.gem] += reward.amount
				diamond_balance += Gems.TIERS[reward.gem].value*reward.amount
			else:
				delivered_cards.append(card)
		pack_receipts.append({"selection":box.cards,"rewards":rewards})
	pack_bubbles.clear()
	gadget_cargo.clear()
	for vial in gas_cargo:
		gas_bank[vial.color] += vial.amount
	gas_cargo.clear()
	for kind in pending_ingredients:
		stored_ingredients[kind] = stored_ingredients.get(kind,0)+pending_ingredients[kind]
	for nest in carried_shards:
		lapilli.erase(nest)
	carried_shards.clear()
	pending_ingredients.clear()
	ingredient_flights.clear()
	pending_gems.clear()
	pending_spent = 0
	if expedition_enabled and blue_available>=Expedition.GOAL:
		expedition_returned = true
	return true

func cargo_used() -> int:
	return joined.size()-aboard.size()+gas_cargo.size()+gadget_cargo.size()+pack_bubbles.size()+pending_ingredients.size()

func partial_vial(color: int) -> Dictionary:
	for vial in gas_cargo:
		if vial.color==color and vial.amount<FULL_VIAL:
			return vial
	return {}

func can_carry_gas(color: int) -> bool:
	return cargo_used()<levels.cargo or not partial_vial(color).is_empty()

func ingredient_count(stock: Dictionary) -> int:
	var total := 0
	for count: int in stock.values():
		total += count
	return total

func risk_count() -> int:
	var total := 0
	for count: int in pending_gems.values():
		total += count
	return total-pending_spent

func risk_value() -> int:
	return Gems.value(pending_gems)-pending_spent

func banked_progress() -> int:
	# Building spends the carried blue first. Its discovery still counts
	# towards the mission once the explorer actually returns to the ship.
	return gems-Gems.value(pending_gems)

func convert_gas(color: int) -> bool:
	if expedition_enabled or not at_ship() or ended or color not in [1,2] or gas_bank[color]<FULL_VIAL or diamond_balance<GAS_COST:
		return false
	_pay_lab(GAS_COST)
	gas_bank[color] -= FULL_VIAL
	gas_ammo[color] += 1
	return true

func _lose_cargo() -> void:
	var lost_item := not thief.cargo.is_empty() and not thief.cargo.has("kind")
	var stolen_count := int(thief.cargo.amount) if thief.cargo.has("ingredient") else 0
	if thief.cargo.has("cards"):
		collected_packs.erase(thief.cargo.cell)
	thief.lose(self)
	lost_bubbles = cargo_used()+int(lost_item)
	for box in pack_bubbles:
		collected_packs.erase(box.cell)
	pack_bubbles.clear()
	lost_crystals = risk_count()
	carried_shards.clear()
	lost_ingredients = ingredient_count(pending_ingredients)+stolen_count
	pending_ingredients.clear()
	ingredient_flights.clear()
	gas_cargo.clear()
	gadget_cargo.clear()
	for f in friends:
		if transporting(f.kind):
			joined.erase(f.kind)
			f.p = f.spawn
			f.home = f.spawn
			f.v = Vector2.ZERO
			f.erase("push")
			f.erase("returning")
			f.flee = 0.
			f.seen = false
	diamond_balance -= risk_value()
	var lost_blue := int(pending_gems.get("blue",0))-pending_spent
	blue_available -= lost_blue
	if lost_crystals>0:
		score = maxi(0,score-10*risk_value())
		_scatter_lost_gems(lost_blue)
	gems = banked_progress()
	for kind in pending_gems:
		gem_counts[kind] -= pending_gems[kind]
	pending_gems.clear()
	pending_spent = 0

# Flood from the ship through open tunnels and rock the equipped ray can dig.
# Only empty, dry cells receive loot. Draw without replacement across the map.
func _scatter_lost_gems(lost_blue: int) -> void:
	var occupied := world.crystals.duplicate()
	for item in loot:
		occupied[Vector2i(item.p.floor())] = true
	for h in hazards:
		for dx in range(-1,2):
			occupied[Vector2i(h.origin.floor())+Vector2i(dx,0)] = true
	for p in world.gadget_positions.values():
		occupied[Vector2i(p.floor())] = true
	for e in enemies:
		occupied[Vector2i(e.p.floor())] = true
	var left := Burrow.PRACTICE_LEFT if practice_enabled else Burrow.LEFT
	var right := Burrow.PRACTICE_RIGHT if practice_enabled else Burrow.RIGHT-1
	var bottom := -9 if practice_enabled else Burrow.BOTTOM
	var queue: Array[Vector2i] = [Vector2i(START.floor())]
	var seen := {}
	var places: Array[Vector2] = []
	var reserve: Array[Vector2] = []
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		if seen.has(c) or c.x<left or c.x>right or c.y<bottom or c.y>0:
			continue
		seen[c] = true
		if world.cells.has(c) and world.required_hits(c,Burrow.Tool.RAY,levels.ray)==0:
			continue
		for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			queue.append(c+d)
		if world.cells.has(c) or occupied.has(c) or world.rung(c):
			continue
		var point := Vector2(c)+Vector2(.5,.5)
		if point.distance_squared_to(START)<25. or world.wet(point) or world.shower(point):
			continue
		if c.y<0:
			places.append(point)
		else:
			reserve.append(point)
	if places.size()<lost_crystals:
		places.append_array(reserve)
	# If a very small map fills up, reuse shuffled sites with a small offset.
	if places.is_empty():
		places.append(pos)
	var remaining := places.size()
	var cycle := 0
	for kind in pending_gems:
		var count: int = lost_blue if kind=="blue" else pending_gems[kind]
		for i in count:
			if remaining==0:
				remaining = places.size()
				cycle += 1
			var index := rng.randi_range(0,remaining-1)
			var point := places[index]
			remaining -= 1
			places[index] = places[remaining]
			places[remaining] = point
			if cycle>0:
				point += Vector2.from_angle(cycle*2.4)*.24
			loot.append({"p":point,"v":Vector2.ZERO,"age":0.,"kind":kind})

func _service_suit() -> void:
	belt.reset_effects()
	stain = 0.
	stain_source = ""
	chemical = 0
	acid = 0
	cloud_id = 0
	washing = false
	intake = Intake.new()
	cargo_hint = 0.

func respawn() -> void:
	if not ended or won:
		return
	if captor:
		captor.release(self)
	if snare:
		snare.mother.free_player(self)
	pos = START
	vine_kick_left = 0.
	vel = Vector2.ZERO
	buddy_route.clear()
	buddy_replan = 0.
	buddy = START+Vector2(-1.65,.46)
	reset_tail()
	buddy_ladder_direction = -1.
	buddy_single_file = false
	buddy_side = -1.
	buddy_travel_dir = 1.
	buddy_turn_candidate = 0.
	buddy_turn_time = 0.
	buddy_blocked_time = 0.
	fog_layers.clear()
	hearts = MAX_HEARTS
	death_cause = ""
	last_hearts = 0.
	invulnerable = 2.
	respawn_shield_until = time+invulnerable
	geode_escape_until = 0.
	# A lethal spit freezes the trap before it can rearm outside the player's reach.
	for h in hazards:
		if h.geode and not h.gone:
			h.geode.enter(Hazard.Geode.State.CLOSED)
	fuel = 1.
	jet_restarting = false
	oxygen = 1.
	_service_suit()
	swimming = false
	submerged = false
	grounded = true
	breath_wait = 0.
	near_gate = -1
	coyote = .1
	winding = 0.
	mode = RAY
	ended = false

func transporting(kind: String) -> bool:
	return joined.has(kind) and not aboard.has(kind)

func toggle_companion(kind: String) -> bool:
	if ended or not at_ship() or not studied.has(kind):
		return false
	if squad.has(kind):
		squad.erase(kind)
	elif squad.size()<levels.team:
		squad.append(kind)
	else:
		return false
	return true

func _pay_lab(cost: int) -> void:
	# Spend the value of non-blue diamonds first. The five collection totals are historical.
	diamond_balance -= cost
	blue_available = mini(blue_available,diamond_balance)

func study(kind: String) -> bool:
	if not at_ship() or ended or not aboard.has(kind) or studied.has(kind) or diamond_balance<STUDY_COST:
		return false
	_pay_lab(STUDY_COST)
	studied[kind] = true
	emit("studied",pos,kind)
	return true

func price(tool: String) -> int:
	var level: int = levels[tool]
	var costs := CARGO_COSTS if tool=="cargo" else TEAM_COSTS if tool=="team" else COSTS
	return costs[level-1] if level<=costs.size() else 0

func tool_info(tool: String) -> String:
	var next := int(levels[tool])+int(price(tool)>0)
	match tool:
		"robbie": return "Recupera un diamante vicino ogni %.1f s"%robbie_delay(next)
		"sonar": return SCANS[next-1]
		"magnet": return "Raggio %.2f m"%(MAGNET_RADIUS+(next-1)*MAGNET_STEP)
		"ray": return "Roccia compatta · %d %s"%[5-next,"colpo" if next==4 else "colpi"]
		"filter": return "Spore e gas −15%" if next==2 and world.planet=="Nox" else "Contaminazione −%d%%"%(15*(next-1))
		"workshop": return "Ricarica bombe %.2f s"%(3.7-.45*(next-1))
		"ladder": return "Pozzo intero" if next==4 else "%d blocchi"%LADDER_LIMITS[next-1]
		"bomb": return "Raggio %.2f m"%bomb_radius(next)
		"vacuum": return "%.2f m · Cono %d°"%[Intake.REACH[next-1],Intake.ARC[next-1]]
		"cargo": return "%d bolle"%next
	return ""

func bomb_radius(level := 0) -> float:
	return BUBBLE_RADIUS + BOMB_STEP*((level if level else levels.bomb)-1) + (.8 if squad.has("mossback") else 0.)

func vacuum_reach() -> float:
	return Intake.REACH[levels.vacuum-1]

func vacuum_angle() -> float:
	return deg_to_rad(Intake.ARC[levels.vacuum-1])

func upgrade(tool: String) -> bool:
	if not at_ship() or ended or (expedition_enabled and tool not in ["robbie","cargo","team"]) or not levels.has(tool) or (practice_enabled and tool in ["robbie","cargo","team"]):
		return false
	var cost := price(tool)
	if cost==0 or diamond_balance<cost:
		return false
	_pay_lab(cost)
	levels[tool] += 1
	emit("upgrade",pos,tool)
	return true

func refill_seconds() -> float:
	return 3.7-.45*(levels.workshop-1)

func jetpack_refill_seconds(level: int) -> float:
	return JETPACK_REFILL[level-1] / (ECHOFIN_RATE if squad.has("echofin") else 1.)

func _refill_jetpack(dt: float, hold_jump: bool) -> void:
	# Exhaustion needs one full bar before relighting. Otherwise a held
	# button oscillates between charging and burning a single frame of fuel.
	if fuel<=0.:
		jet_restarting = true
	if not thrust:
		fuel = minf(1.,fuel + dt/jetpack_refill_seconds(belt.levels.jetpack))
	if jet_restarting and fuel>=RESTART_FUEL:
		jet_restarting = false
		if hold_jump and grounded:
			buffer = .12

func continue_exploring() -> void:
	if won:
		ended = false

func sonar_level() -> int:
	return maxi(levels.sonar,1+belt.levels.sonar) if belt.slots.has("sonar") else levels.sonar

func active_target() -> String:
	if sonar_target==PACK_ICON and not pack_scan_enabled():
		return ANIMALS
	return sonar_target if sonar_level()>=2 else ANIMALS

func set_sonar_target(target: String) -> bool:
	if target==PACK_ICON:
		if not pack_scan_enabled():
			return false
	elif target!=ANIMALS and (sonar_level()<2 or not album.found.has(target)):
		return false
	sonar_target = target
	return true

func _object_signals() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if sonar_target==PACK_ICON and pack_scan_enabled():
		for cell: Vector2i in world.sticker_packs:
			if not collected_packs.has(cell):
				var at := pack_position(cell)
				# Track the rock during ejection and the resting point during hover.
				var drop: Dictionary = pack_drops.get(cell,{})
				var anchor := Vector2(cell)+Vector2(.5,.5)
				if drop.has("floor_y"):
					anchor = Vector2(drop.rest_x,drop.floor_y+.5)
				elif drop and drop.age>.32:
					anchor = at
				found.append({"p":at,"cell":cell,"anchor":anchor,"distance":pos.distance_to(anchor)})
		found.sort_custom(func(a,b): return a.distance<b.distance)
		return found.slice(0,SONAR_LIMIT)
	if sonar_level()<2 or not album.found.has(sonar_target):
		return found
	if sonar_target=="electric_fungi":
		for i in fungi.caps.size():
			if fungi.alive[i] and fungi.exposed[i]:
				found.append({"p":fungi.caps[i]})
	elif sonar_target==Album.BUD:
		for cell: Vector2i in world.buds:
			if world.bud_visible(cell):
				found.append({"p":world.bud_center(cell)})
	elif Album.NATIVE_FLORA.has(sonar_target):
		for cell: Vector2 in world.wetland:
			if world.wetland[cell]==Album.NATIVE_FLORA[sonar_target] and Album.Wetland.supported(world,Vector2i(cell.floor()),world.wetland[cell]):
				found.append({"p":cell+Vector2(0,.4)*float(world.plant_scales.get(cell,1.))})
		for cell: Vector2i in world.crystals:
			if world.crystals[cell]==sonar_target and not world.cells.has(cell):
				found.append({"p":Vector2(cell)+Vector2(.5,.3)})
	elif Album.NATIVE_HAZARDS.has(sonar_target) or Album.ENVIRONMENT.has(sonar_target):
		for h in hazards:
			if h.bloom and not h.bloom.rooted:
				continue
			if Album.HAZARDS[h.kind]==sonar_target and not h.gone and not h.hidden:
				if h.swarm:
					for b in h.swarm.bats:
						if not b.dead:
							found.append({"p":b.p})
					continue
				found.append({"p":h.target_center() if h.kind==Hazard.LIANA or h.moth or h.bloom or h.flea or h.frog or h.jelly or h.bomber or h.beetle or h.worm or h.welder or h.armadillo else h.origin})
	else:
		for e in enemies:
			if Album.enemy_id(e)==sonar_target:
				found.append({"p":e.p})
	for target in found:
		target.distance = pos.distance_to(target.p)
	found.sort_custom(func(a,b):
		return a.p<b.p if a.distance==b.distance else a.distance<b.distance)
	if found.size()>SONAR_LIMIT:
		found.resize(SONAR_LIMIT)
	return found

func signals() -> Array[Dictionary]:
	var target := active_target()
	if target!=ANIMALS and not NAMES.has(target):
		return _object_signals()
	var show_lake := known_gates.is_empty() or lake_open()
	var found := friends.filter(func(f):
		return album.found.has(f.kind) and (target==ANIMALS or target==f.kind) \
			and not f.has("stolen") and not joined.has(f.kind) and (f.kind!="echofin" or show_lake))
	found.sort_custom(func(a,b): return pos.distance_squared_to(a.p)<pos.distance_squared_to(b.p))
	if sonar_level()<4 and found.size()>1:
		found.resize(1)
	return found

func spawn_blob(kind: String, p: Vector2, source: Blobs.Fissure = null) -> Dictionary:
	return _spawn_blob(kind,p,source,true)

func _spawn_blob(kind: String,p: Vector2,source: Blobs.Fissure,register_fissure: bool) -> Dictionary:
	# A family rolls only at birth. A division transfers the visible core.
	var depth: int = Blobs.SPLITS[Burrow.biome(world.planet)] if kind=="coral" else 0
	if not source and register_fissure and kind!="thief":
		source = Blobs.Fissure.new(kind,p,blobs.reserve(Blobs.SPLITS[Burrow.biome(world.planet)]))
		blobs.fissures.append(source)
	var slot := source.index if source else blobs.reserve(depth)
	var e := {"kind":kind,"p":p,"home":source.home if source else p,"dir":-1.0,"v":Vector2.ZERO,"phase":rng.randf_range(0,TAU),
		"wait":.2,"charge":0.,"index":slot,"family":slot,
		"splits":depth,"generation":0,"grace":0.,
		"fissure":source,"gem":Gems.roll(_gem_rng,"Cenere" if practice_enabled else world.planet)}
	enemies.append(e)
	if kind=="thief":
		e.blink_offset = Vector2.ZERO
		e.arrival = 0.
		e.wounds = 0.
		e.heal = 0.
		e.target = pos
		thief.active = true
		thief.rethink = 0.
		thief.route.clear()
	if kind=="electric":
		e.flash = 0.
	return e

func add_miopia() -> void:
	if fog_layers.size()<3:
		fog_layers.append(Hazard.Spore.FOG)

func step_miopia(dt: float) -> void:
	for i in range(fog_layers.size()-1,-1,-1):
		fog_layers[i] -= dt
		if fog_layers[i]<=0.:
			fog_layers.remove_at(i)

func miopia_strength() -> float:
	var amount := 0.
	for left in fog_layers:
		amount += smoothstep(0.,.24,Hazard.Spore.FOG-left)*smoothstep(0.,1.,left)
	return amount

func _flea_noise(at: Vector2, radius: float) -> void:
	for h in hazards:
		if h.flea and not h.gone:
			h.flea.hear(at,radius)

func emit(kind: String, p: Vector2, value: Variant = 0, sound := "") -> void:
	if kind=="land" or kind=="dash":
		_flea_noise(p,4.)
	elif kind=="zap":
		_flea_noise(pos,7.)
		_flea_noise(p,5.)
	elif kind in ["gas_release","overload"]:
		_flea_noise(p,9.)
	events.append({"kind":kind,"p":p,"value":value})
	if not sound.is_empty():
		events.back().sound = sound

func pulled_by_frog() -> bool:
	for h in hazards:
		if h.frog and not h.gone and h.frog.state==Hazard.Frog.State.PULL:
			return true
	return false

func _web_step(dt: float,axis: float) -> void:
	for web in webs:
		if web.mother.hp==0 or snare==web or web.mother.pos.distance_squared_to(pos)<400.:
			web.mother.step(self,web,dt,axis)

func tick(dt: float, move: Vector2, target: Vector2, jump: bool, hold_jump: bool, fire: bool, cycle: bool, dash: bool, pop := false, build := false, cube_target := Vector2.INF) -> void:
	if captor and not captor.valid_grip(self):
		captor.release(self)
	if ended or belt.arriving:
		return
	time += dt
	if not fog_layers.is_empty():
		step_miopia(dt)
	grip_lock = maxf(0.,grip_lock-dt)
	rock_hint_time = maxf(0.,rock_hint_time-dt)
	world.liquid.step(dt)
	world.step_gas(dt)
	update_immersion()
	if (fire or winding>0.) and pulled_by_frog():
		fire = false
		# Cancel the throw before a forced trigger release can launch it.
		winding = 0.
	for egg in silk_eggs:
		egg.step(self,dt)
	if not webs.is_empty():
		_web_step(dt,move.x)
	if snare:
		move = Vector2.ZERO
		jump = false
		cube_target = Vector2.INF
	if captor:
		if captor.state==Hazard.Geode.State.HOLD:
			captor.struggle(move.x,dt)
		move = Vector2.ZERO
		target = aim
		jump = false
		cube_target = Vector2.INF
	if gripping_agave or captor or snare:
		fire = false
		dash = false
		build = false
		pop = false
		hold_jump = false
		cycle = false
	if cycle:
		cycle_mode()
		fire = false
	_step_ladder_drop(dt)
	if build:
		build_ladder()
	if swimming:
		fire = fire and mode!=RAY and mode!=SUCTION and not cube_target.is_finite()
		dash = false
	var attacking := fire or pop or dash or winding>0. or boost>0.
	belt.cloak = 0. if attacking else maxf(0.,belt.cloak-dt)
	if cube_target.is_finite() or dash:
		winding = 0.
	if winding>0. and not fire:
		launch_bomb(mode,winding)
		winding = 0.
	invulnerable = maxf(0,invulnerable-dt)
	bite_wait = maxf(0.,bite_wait-dt)
	squash = move_toward(squash, 0,dt*5.6)
	bomb_wait = maxf(0,bomb_wait-dt)
	boost_wait = maxf(0,boost_wait-dt)
	if bombs + active_bombs() < MAGAZINE:
		recharge += dt
		if recharge >= refill_seconds():
			bombs += 1
			recharge = 0.0
	pulse_wait = maxf(0,pulse_wait-dt)
	fork_time = maxf(0,fork_time-dt)
	charge = maxf(0,charge-dt*9.0)
	if boost <= 0 and (fire or charge <= 0 or dash):
		if absf(move.x)>0.1:
			facing = signf(move.x)
		if target.length() > 0.1 and (not swimming or mode!=RAY):
			aim = target.normalized()
			if absf(aim.x) > 0.14:
				facing = signf(aim.x)
		else:
			aim = Vector2(facing,0)
		if dash and boost_wait <= 0 and not practice_enabled and not expedition_enabled:
			climbing = false
			boost_dir = aim
			boost = 0.155
			boost_wait = 0.95
			charge = 0.0
			emit("dash",pos)
		elif fire and cube_target.is_finite():
			build_cube(Vector2i(cube_target.floor()))
		elif fire and mode==SUCTION:
			charge = 0.
		elif fire and mode!=RAY:
			if is_gas_bomb(mode) and not gas_ammo[mode-GAS+1]:
				if bomb_wait<=0.:
					emit("no_ammo",pos)
					bomb_wait = LAUNCH_DELAY
			else:
				winding = minf(1.,winding+dt/Throw.CHARGE_TIME)
		elif fire:
			charge = 1.0
			lightning()
	if pop and chain_wait<0 and (not placed.is_empty() or flights.any(func(b): return b.mode==NORMAL)):
		chain_wait = 0
	if gripping_agave or captor or snare:
		vel = Vector2.ZERO
		thrust = false
	elif boost > 0:
		boost = maxf(0,boost-dt)
		shatter(pos+boost_dir*0.5,1.1,boost_dir,Burrow.Tool.DASH)
		smash(pos+boost_dir*0.8,1.33)
		vel = boost_dir * 19
		if boost == 0:
			vel *= 0.4
		thrust = false
	else:
		motion(dt,move,jump,hold_jump)
	if vine_kick_left>0.:
		_step_vine_kick(dt)
	if sandstorm:
		sandstorm.step(self,dt)
	var prev := pos
	pos = _pilot_slide(Vector2(vel.x*dt,0),0)
	if absf(pos.x-prev.x) < absf(vel.x*dt)-0.0001:
		vel.x = 0
	pos = _pilot_slide(Vector2(0,vel.y*dt),1)
	update_immersion()
	if charge>0.:
		_clip_arc()
	# A final partial climb step must not carry upward speed into a sideways exit.
	if climbing and vel.y>0. and at_ladder_top():
		vel.y = 0.
	var landed := not swimming and (world.blocked(pos-Vector2(0,0.015),HALF) or _clip_shells(pos.y-.015,1)>pos.y-.015 or at_ladder_top()) and vel.y <= 0
	if landed:
		if not grounded and vel.y < -4:
			squash = 0.95
			emit("land",pos - Vector2(0,HALF.y))
		vel.y = 0
		coyote = 0.10
	elif (vel.y>0 or swimming) and absf(pos.y-prev.y) < absf(vel.y*dt)-0.0001:
		vel.y = 0
	if swimming and not fire and absf(vel.x)>.4:
		facing = signf(vel.x)
	grounded = landed
	if world.planet=="Fulmen" and pos.y-HALF.y<=Burrow.Mine.ENTRY.y+.03:
		fulmen_descended = true
	# Resolve after motion so a jump on the crossing tick breaks contact.
	if world.planet=="Fulmen" and climbing and not at_ladder_top() and has_ladder() \
			and invulnerable<=0. and Storm.crosses(time,dt,prev.y,pos.y,world.event_interval):
		grip_lock = .25
		_hurt(.5,Vector2(0.,-1.),"Scarica sulla scala di Fulmen",false,"ladder_shock")
	_refill_jetpack(dt,hold_jump)
	_update_pack(dt)
	for kind in world.gadget_positions:
		var pickup: Vector2 = world.gadget_positions[kind]
		if pos.distance_to(pickup)<.7 and gadget_visible(kind) and world.clear_path(pos,pickup):
			if Belt.permanent(kind):
				if belt.discover(kind):
					emit("permanent_found",pickup,kind)
				continue
			if cargo_used()>=levels.cargo:
				_full_hint()
				continue
			gadget_cargo.append({"gadget":kind,"p":pickup})
			emit("gadget_found",pickup,kind)
	# Companions and carried samples swing back without detaching from the suit.
	sway_speed -= (sway*176.+sway_speed*12.)*dt
	sway += sway_speed*dt
	if not tutorial_guiding:
		_follow_buddy(dt)
	_record_tail(dt)
	update_bombs(dt)
	var drawing := mode==SUCTION and fire and not swimming and boost<=0. and not dash and not cube_target.is_finite()
	intake.step(self,dt,drawing)
	update_loot(dt)
	thief.recover(self)
	update_friends(dt)
	cargo_hint -= dt
	update_suit(dt)
	for hazard in hazards:
		hazard.step(self,dt)
	if world.planet=="Vulcania":
		preload("res://arcade/vulcania_mine.gd").contact(self)
		for nest in lapilli:
			lapilli[nest].step(self,dt)
	if world.planet=="Duna" and time>=next_crowd_check:
		next_crowd_check = time+.2
		Hazard.Flea.disperse(self,flea_crowds)
	if fungi:
		fungi.step(self,dt)
		album.obstacles(self)
	_breathe(dt)
	update_enemies(dt)
	if hearts <= 0 or (not practice_enabled and not expedition_enabled and not completed and local_deliveries() == world.creature_positions.size() and banked_progress() >= GOAL):
		ended = true
		if snare:
			snare.held = false
			snare.mother.free_player(self)
		if captor:
			captor.release(self)
		won = hearts > 0
		if won:
			completed = true
		else:
			_lose_cargo()
		emit("win" if won else "out",pos)
	belt.advance(self,dt,attacking or build or jump or hold_jump or not move.is_zero_approx())

func build_ladder() -> void:
	var limit: int = LADDER_LIMITS[levels.ladder-1]
	var entry = world.ladder_drop_entry(pos,pos.y-HALF.y,facing) if grounded or at_ladder_top() else null
	if swimming:
		# Use the surface as the fixed end of the stack, even as Elio swims.
		entry = Vector2i(pos.floor())
		while world.liquid.water.has(entry+Vector2i.DOWN):
			entry += Vector2i.DOWN
		if world.ladder_cell(entry+Vector2i.DOWN):
			entry += Vector2i.DOWN
	if not ladder_drop.is_empty():
		if entry==ladder_drop.entry:
			ladder_drop.queued += 1
		return
	if entry is Vector2i and _start_ladder_drop(entry,limit):
		emit("ladder_drop",Vector2(entry)+Vector2(.5,.5))
		return
	var on_top := at_ladder_top()
	var count := world.extend_ladder(pos,limit,grounded or climbing or on_top)
	if on_top and not at_ladder_top():
		climbing = true
	emit("ladder",pos,count)

func _start_ladder_drop(entry: Vector2i,limit: int,queued := 0,start := INF) -> bool:
	var plan := world.ladder_drop_plan(entry,limit)
	if plan.is_empty():
		return false
	var top := float(plan.back().y)
	var release := minf(entry.y+.24,pos.y) if swimming else entry.y+.24
	var height := maxf(top,release if not is_finite(start) else start)
	ladder_drop_id += 1
	ladder_drop = {"id":ladder_drop_id,"entry":entry,"top":top,"count":plan.size(),
		"start":height,"elapsed":0.,"duration":clampf(sqrt(2.*(height-top)/30.),.14,.65),
		"queued":queued,"limit":limit}
	return true

func _step_ladder_drop(dt: float) -> void:
	if ladder_drop.is_empty():
		return
	ladder_drop.elapsed += dt
	if ladder_drop.elapsed<ladder_drop.duration:
		return
	var entry: Vector2i = ladder_drop.entry
	var limit: int = ladder_drop.limit
	var queued: int = ladder_drop.queued
	var top: float = ladder_drop.top
	ladder_drop.clear()
	var plan := world.ladder_drop_plan(entry,limit)
	if not plan.is_empty() and float(plan.back().y)<top:
		_start_ladder_drop(entry,limit,queued,top)
		return
	for cell in plan:
		world.ladders[cell] = true
	emit("ladder",Vector2(entry)+Vector2(.5,.5),plan.size())
	if queued>0:
		_start_ladder_drop(entry,limit,queued-1)

# Approccio smorzato. Il limite supera di poco la corsa (6,8 m/s).
# Un distacco grande non si traduce in uno scatto di velocità.
static func _flight_velocity(delta: Vector2, velocity: Vector2, dt: float) -> Vector2:
	var desired := (delta*10.).limit_length(8.5)
	return velocity.lerp(desired,1.-exp(-30.*dt))

func _follow_item(item: Dictionary, target: Vector2, dt: float) -> void:
	var delta: Vector2 = target-item.p
	var v := _flight_velocity(delta,item.get("follow_v",Vector2.ZERO),dt)
	item.follow_v = v
	item.p += (v*dt).limit_length(delta.length())

func _buddy_clear(start: Vector2, target: Vector2) -> bool:
	for corner in [Vector2.ONE,Vector2(-1,1),Vector2(1,-1),-Vector2.ONE]:
		var offset: Vector2 = corner*(BUDDY_HALF-Vector2.ONE*.0001)
		if not world.clear_path(start+offset,target+offset):
			return false
	return true

func _buddy_waypoint(trail: Vector2, dt: float) -> Vector2:
	if _buddy_clear(buddy,trail):
		buddy_route.clear()
		buddy_replan = 0.
		return trail
	buddy_replan -= dt
	if buddy_replan<=0.:
		var grid := AStarGrid2D.new()
		grid.region = Rect2i(Burrow.LEFT+1,Burrow.BOTTOM,Burrow.RIGHT-Burrow.LEFT-2,Burrow.CEILING-Burrow.BOTTOM)
		grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
		grid.offset = Vector2(.5,.5)
		grid.update()
		for cell: Vector2i in world.cells:
			if grid.is_in_boundsv(cell):
				grid.set_point_solid(cell)
		var start := Vector2i(buddy.floor())
		var goal := Vector2i(trail.floor())
		buddy_route.clear()
		if grid.is_in_boundsv(start) and grid.is_in_boundsv(goal):
			buddy_route = grid.get_point_path(start,goal)
		buddy_replan = .3
	while not buddy_route.is_empty() and buddy.distance_to(buddy_route[0])<.02:
		buddy_route.remove_at(0)
	if buddy_route.is_empty() or not _buddy_clear(buddy,buddy_route[0]):
		return buddy
	while buddy_route.size()>1 and _buddy_clear(buddy,buddy_route[1]):
		buddy_route.remove_at(0)
	return buddy_route[0]

func _follow_buddy(dt: float) -> void:
	# Aiming changes facing every frame. Only sustained movement may turn
	# Robbie around, so aiming in place never swaps his side.
	if not climbing and absf(vel.x)>.8 and signf(vel.x)!=buddy_travel_dir:
		var direction := signf(vel.x)
		if buddy_turn_candidate!=direction:
			buddy_turn_candidate = direction
			buddy_turn_time = 0.
		buddy_turn_time += dt
		if buddy_turn_time>=.17:
			buddy_travel_dir = direction
			buddy_side = -direction
			buddy_turn_time = 0.
			buddy_turn_candidate = 0.
	else:
		buddy_turn_candidate = 0.
		buddy_turn_time = 0.
	var offset := Vector2(0.,.46+.16*sin(time*4.))+sway*1.5
	# Elio can stand closer to a wall than Robbie's half-width allows.
	var anchor := pos
	if world.blocked(anchor,BUDDY_HALF):
		anchor.x = floorf(pos.x)+.5
	var trail := pos+Vector2(buddy_side*1.65,0)+offset
	var side_blocked := world.blocked(trail,BUDDY_HALF) or not _buddy_clear(anchor,trail)
	buddy_blocked_time = buddy_blocked_time+dt if side_blocked else 0.
	if side_blocked and not climbing:
		var other := pos+Vector2(-buddy_side*1.65,0)+offset
		if buddy_blocked_time>=.35 and not world.blocked(other,BUDDY_HALF) and _buddy_clear(anchor,other):
			buddy_side *= -1.
			buddy_blocked_time = 0.
			trail = other
			side_blocked = false
	buddy_single_file = climbing or (side_blocked and has_ladder())
	if buddy_single_file:
		# Keep the last climbing direction when the player pauses.
		if climbing and absf(vel.y)>.35:
			buddy_ladder_direction = signf(vel.y)
		var column := world.slide(pos,Vector2(floorf(pos.x)+.5-pos.x,0),BUDDY_HALF)
		trail = world.slide(column,Vector2(0.,-1.18*buddy_ladder_direction),BUDDY_HALF)
		if absf(trail.y-pos.y)<.9 or not _buddy_clear(anchor,trail):
			for side in [buddy_side,-buddy_side]:
				var landing := anchor+Vector2(side*1.65,.18)
				if not world.blocked(landing,BUDDY_HALF) and _buddy_clear(anchor,landing):
					trail = landing
					break
			if absf(trail.x-pos.x)<1.:
				var opposite := world.slide(column,Vector2(0.,1.18*buddy_ladder_direction),BUDDY_HALF)
				if opposite.distance_to(pos)>trail.distance_to(pos) and _buddy_clear(anchor,opposite):
					trail = opposite
	elif side_blocked:
		trail = world.slide(anchor,Vector2(0.,1.18),BUDDY_HALF)
	if not _buddy_clear(anchor,trail):
		trail = anchor
	trail = _buddy_waypoint(trail,dt)
	buddy_velocity = _flight_velocity(trail-buddy,buddy_velocity,dt)
	var step := (buddy_velocity*dt).limit_length(trail.distance_to(buddy))
	var direct := world.slide(buddy,step,BUDDY_HALF)
	if direct.distance_squared_to(buddy+step)<.00001:
		buddy = direct
	else:
		# Align with the shaft if the diagonal is blocked by its upper lip.
		buddy = world.slide(buddy,Vector2(step.x,0.),BUDDY_HALF)
		buddy = world.slide(buddy,Vector2(0.,step.y),BUDDY_HALF)

func update_immersion() -> void:
	if world.liquid.touches_lava(pos,HALF-Vector2(.025,.01)):
		swimming = false
		_hurt(hearts,Vector2.ZERO,"Hai toccato la lava",true)
		return
	var immersed := world.wet(pos)
	if immersed!=swimming:
		winding = 0.
	if immersed and not swimming:
		emit("splash",pos)
		vel = vel.limit_length(4.0)
	swimming = immersed
	if swimming:
		charge = 0.0
		fork_time = 0.0
		boost = 0.0
		thrust = false
		grounded = false
		buffer = 0.0
		coyote = 0.0

# Sample the helmet once after movement, independently of swimming at waist depth.
func _breathe(dt: float) -> void:
	submerged = world.wet(pos+Vector2(0,.35))
	if not submerged:
		oxygen = minf(1.,oxygen+dt*.8)
		breath_wait = 0.
		return
	var before := oxygen
	oxygen = maxf(0.,oxygen-dt/AIR_SECONDS)
	if is_zero_approx(oxygen):
		oxygen = 0.
	if before>AIR_WARNING and oxygen<=AIR_WARNING:
		emit("low_air",pos)
	if oxygen<=0.:
		breath_wait -= dt
		if breath_wait<=0. and invulnerable<=0.:
			_hurt(1.,vel,"Hai esaurito l’ossigeno sott’acqua")
			breath_wait = 3.

## The radar and Robbie share the same nearest usable cleaning source.
func cleaning_target() -> Dictionary:
	var target := {"name":"Nave","p":START,"distance":pos.distance_to(START)}
	for i in world.falls.size():
		var fall: Rect2 = world.falls[i]
		var left := floori(fall.position.x)
		for column in range(left,ceili(fall.end.x)):
			var bottom: float = fall.position.y+world.fall_offsets[i][column-left]
			if bottom+.05>=fall.end.y:
				continue
			var point := Vector2(clampf(pos.x,maxf(float(column),fall.position.x)+.025,minf(column+1.,fall.end.x)-.025),
				clampf(pos.y,minf(bottom+HALF.y,fall.end.y-.025),fall.end.y-.025))
			var distance := pos.distance_to(point)
			if distance<target.distance and world.shower(point) and not world.solid(point):
				target = {"name":"Cascata","p":point,"distance":distance}
	return target

func suit_tint() -> Color:
	if stain<=0.:
		return Color.TRANSPARENT
	# A brief brush with gas should already read at gameplay size. Fade
	# back to gold during the last part of the rinse.
	var tint: Color = GAS_TINT[chemical]
	tint.a = lerpf(.8,1.,stain)
	if washing:
		tint.a *= smoothstep(0.,.4,stain)
	return tint

func update_suit(dt: float) -> void:
	cloud_id = 0 if squad.has("sporello") else world.cloud(pos)
	if cloud_id==0 and not squad.has("sporello"):
		for cloud in gas_bursts:
			if cloud.color==GasBurst.SCORPION and cloud.covers(world,pos):
				cloud_id = GasBurst.SCORPION
				break
	acid = maxi(Burrow.Liquid.Catalog.contact(world.liquid.sample(pos)),
			Burrow.Liquid.Catalog.contact(world.liquid.sample(pos-Vector2(0,HALF.y-.035))))
	washing = acid==0 and world.shower(pos)
	var contact := blobs.exposure(world,pos,HALF,dt)
	var struck: bool = contact.get("kind")=="green"
	if contact.get("kind")=="violet":
		cloud_id = 2
	if washing:
		if stain<=0.:
			return
		stain = maxf(0.0,stain-dt*1.35)
		if stain == 0.0:
			chemical = 0
			stain_source = ""
			emit("clean",pos)
	elif struck or acid>0 or cloud_id>0:
		var source := "cloud_scorpion" if cloud_id==GasBurst.SCORPION else "cloud"
		if struck:
			source = "spit"
			emit("acid_hit",contact.p)
			_hurt(.5,Vector2(contact.v.x*.86,4.6),"Ti ha colpito lo sputo acido del Blob Verde")
		elif acid>0:
			source = "acid"
		elif contact.get("kind")=="violet":
			source = "trail"
		var exposure := 1 if struck else (acid if acid>0 else cloud_id)
		var dose := .48 if struck else dt*(1.25 if acid>0 else .68)
		contaminate(exposure,dose,source)

func contaminate(exposure: int, dose: float, source: String) -> void:
	stain_source = source
	if chemical != exposure:
		emit("stained",pos,stain==0.)
	chemical = exposure
	stain = minf(1.0,stain+dose*(1.-.15*(levels.filter-1)))

func has_ladder() -> bool:
	var cell := Vector2i(pos.floor())
	var foot := Vector2i((pos-Vector2(0,HALF.y+.04)).floor())
	return world.rung(cell) or world.rung(foot)

func at_ladder_top() -> bool:
	var feet := pos.y-HALF.y
	var top := Vector2i(floori(pos.x),roundi(feet))
	return absf(feet-top.y)<.001 and world.rung(top-Vector2i.DOWN) and not world.rung(top)

func _pilot_slide(delta: Vector2, axis: int) -> Vector2:
	var end := world.slide(pos,delta,HALF)
	if end[axis]!=pos[axis]:
		end[axis]=_clip_shells(end[axis],axis)
	return end

# Sweep against the main tube only. Its lip remains solid until shattered.
func _clip_shells(target: float, axis: int) -> float:
	var cross_axis := 1-axis
	for h in hazards:
		if not h.vent or h.gone:
			continue
		var n := h.vent.normal
		var center := h.vent.mouth-n*.28
		var extent := HALF+n.abs()*.28+n.orthogonal().abs()*.17
		if absf(pos[cross_axis]-center[cross_axis])>=extent[cross_axis]-.0001:
			continue
		var low := center[axis]-extent[axis]
		var high := center[axis]+extent[axis]
		if pos[axis]<=low+.0001 and target>low:
			target=low
		elif pos[axis]>=high-.0001 and target<high:
			target=high
	return target

func motion(dt: float, move: Vector2, jump: bool, hold_jump: bool) -> void:
	var on_ladder := grip_lock<=0. and has_ladder()
	if swimming:
		climbing = on_ladder and not (jump or hold_jump) and absf(move.x)<=.25 and (climbing or absf(move.y)>.2)
	if swimming and not climbing:
		# Swim up even on an empty tank. Wait at the waterline until there
		# is enough thrust to clear the edge instead of repeatedly splashing.
		var direction := Vector2(move.x,1 if hold_jump else move.y)
		vel = vel.move_toward(direction.limit_length(1)*4.65,dt*22)
		if (not hold_jump or fuel<RESTART_FUEL) and vel.y>0 and not world.wet(pos+Vector2(0,vel.y*dt+.045)):
			vel.y = 0.
		return
	vel.x = move_toward(vel.x, move.x*6.8, (52.0 if grounded else 34.0)*dt)
	buffer = 0.12 if jump else maxf(0,buffer-dt)
	coyote = maxf(0,coyote-dt)
	# A mostly horizontal stick turn is not a request to descend.
	var down := move.y<-.2 and -move.y>absf(move.x)
	var sideways := absf(move.x)>.25 and not down
	var feet := pos.y-HALF.y
	var top := Vector2i(floori(pos.x),floori(feet)+1)
	if at_ladder_top():
		top.y = roundi(feet)
	var remaining := top.y-feet
	# Keep the grip over the entire last metre, including the rung boundary.
	var finish := climbing and sideways and vel.y>=0. and remaining>.001 \
		and remaining<=LADDER_EXIT_MARGIN and not world.rung(top) \
		and not world.blocked(pos+Vector2(0,remaining),HALF)
	if not on_ladder or (sideways and not finish) or hold_jump or jump:
		climbing = false
	elif absf(move.y)>.2:
		climbing = true
	thrust = false
	if buffer > 0 and (coyote>0 or on_ladder):
		coyote = 0
		buffer = 0
		_start_tail()
		vel.y = 10.3
		squash = -0.92
		emit("jump",pos)
	elif climbing:
		var shift := floorf(pos.x)+.5-pos.x
		pos = _pilot_slide(Vector2(clampf(shift,-dt*5,dt*5),0),0)
		vel.x = 0.0
		vel.y = CLIMB_SPEED if finish else move.y*CLIMB_SPEED
		# Stop with both boots on the last rung, also in mid-shaft.
		if vel.y>0. and not world.rung(top) and vel.y*dt>=remaining:
			vel.y = remaining/dt
	elif at_ladder_top() and not down and absf(vel.y)<.01:
		vel.y = 0.0
	elif hold_jump and jetpack_available and not grounded and not jet_restarting and fuel>0.:
		thrust = true
		fuel = maxf(0,fuel - dt * (1.0+0.65*stain) / (3.15 if squad.has("echofin") else 2.25))
		# Clogging slows the climb but keeps full braking during a fall.
		var lift := 1.-.2*stain
		var acceleration := 30. if vel.y<0. else 30.*lift
		vel.y = move_toward(vel.y,8.5*lift,dt*acceleration)
	else:
		vel.y = maxf(-17,vel.y-27*dt)

# The astronaut can move behind a ledge during a pulse. Only shorten the
# arc between hits, even if the previous hit just opened a passage.
func _clip_arc() -> void:
	var delta := endpoint-pos
	if aim.dot(pulse_aim)<.98 or delta.dot(aim)<=0.:
		charge = 0.
		fork_time = 0.
		return
	var distance := delta.length()
	var clear := world.reach(pos,delta/distance,distance)
	if clear<distance-.0001:
		endpoint = pos+delta*(clear/distance)
		fork_time = 0.

func _overlaps_cell(cell: Vector2i, p: Vector2, half: Vector2) -> bool:
	var distance := (p-Vector2(cell)-Vector2(.5,.5)).abs()
	return distance.x<.4998+half.x and distance.y<.4998+half.y

func _cube_contact(center: Vector2) -> Vector2:
	if world.clear_path(pos,center):
		return center
	# When extending a walkway, the last cube can hide the centre of the
	# next cell. Target its exposed lip, still just inside the selected cell.
	for axis in [Vector2.UP,Vector2.RIGHT]:
		var lip: Vector2 = center+axis*clampf((pos-center).dot(axis),-.49,.49)
		if world.clear_path(pos,lip):
			return lip
	return Vector2.INF

# The preview and the actual shot use the same test, including moving actors.
func cube_issue(cell: Vector2i) -> String:
	if practice_enabled or expedition_enabled:
		return "Costruzione non disponibile in questa spedizione"
	if not builder_available:
		return "Monta Crea blocchi sulla cintura"
	if swimming:
		return "In acqua solo bombe"
	var target := Vector2(cell)+Vector2(.5,.5)
	if pos.distance_to(target)>ARC_RANGE:
		return "Fuori portata"
	var obstacle := world.cube_obstacle(cell)
	if not obstacle.is_empty():
		return obstacle
	if not _cube_contact(target).is_finite():
		return "Visuale bloccata"
	if _overlaps_cell(cell,pos,HALF):
		return "Spostati di una cella"
	if thief.dropped and _overlaps_cell(cell,thief.at,Vector2(.3,.3)):
		return "Bolla da recuperare"
	for e in enemies:
		if _overlaps_cell(cell,e.p,Blobs.half_size(e)):
			return "Cella occupata"
	for f in friends:
		if not joined.has(f.kind) and _overlaps_cell(cell,f.p,MOSS_HALF if f.kind=="mossback" or f.kind=="sporello" else ECHO_HALF):
			return "Cella occupata"
	for p in placed:
		if _overlaps_cell(cell,p,Vector2(.18,.18)):
			return "Bomba piazzata"
	for ball in flights:
		if _overlaps_cell(cell,ball.p,Throw.HALF):
			return "Bomba in volo"
	if not heart_bonus.is_empty() and _overlaps_cell(cell,heart_bonus.p,HEART_HALF):
		return "Cella occupata dal cuore"
	for piece in loot:
		if _overlaps_cell(cell,piece.p,GEM_HALF):
			return "Raccogli l’ingrediente" if INGREDIENTS.has(piece.kind) else "Raccogli il diamante"
	if blue_available<CUBE_COST or diamond_balance<CUBE_COST:
		return "Ti serve un diamante blu"
	return ""

func build_cube(cell: Vector2i) -> bool:
	if ended or practice_enabled or expedition_enabled or not cube_issue(cell).is_empty():
		return false
	var center := Vector2(cell)+Vector2(.5,.5)
	endpoint = _cube_contact(center)
	world.place_cube(cell)
	changed.append(cell)
	blue_available -= CUBE_COST
	diamond_balance -= CUBE_COST
	if pending_gems.get("blue",0)>pending_spent:
		pending_spent += CUBE_COST
	aim = pos.direction_to(endpoint)
	pulse_aim = aim
	charge = 1.
	fork_time = 0.
	emit("construct",center)
	return true

# Only axis-aligned excavation needs the two extra clearance probes.
# On a slight downward aim the lower probe would hit the floor at our feet.
func lightning() -> void:
	if snare or captor or pulse_wait>0 or pulled_by_frog():
		return
	pulse_aim = aim
	var dist := world.reach(pos,aim,ARC_RANGE)
	var extent := (HALF.x if absf(aim.y)>.8 else HALF.y)-0.02
	if is_zero_approx(aim.y) or is_zero_approx(aim.x):
		for side in [-1,1]:
			var offset := aim.orthogonal()*extent*float(side)
			dist = minf(dist,world.reach(pos+offset,aim,ARC_RANGE))
	var victim := {}
	for e: Dictionary in enemies:
		if e.get("stage")=="egg":
			continue
		var diff: Vector2 = e.p-pos
		var along := diff.dot(aim)
		# A level shot should still catch a small fragment at the hero's feet.
		var tolerance := maxf(.46,.79*Blobs.SIZES[e.generation])
		if e.has("birth"):
			tolerance = aim.orthogonal().abs().dot(Blobs.half_size(e))+.12
		if along >= -0.10 and along <= dist and absf(diff.cross(aim)) < tolerance and world.clear_path(pos,e.p):
			dist = maxf(along,0)
			victim = e
	# Only a direct shot on the raised tip interrupts the countdown.
	var sting: Hazard
	var armor: Hazard
	for h in hazards:
		if h.kind!=Hazard.SCORPION or h.hidden or h.gone or h.phase==Hazard.Phase.DYING:
			continue
		var tip := h.origin+h.stinger_offset()
		var offset := tip-pos
		var along := offset.dot(aim)
		# At point blank, aiming down at the nest must still strike the rock.
		var radius := lerpf(.20,Hazard.STINGER_RADIUS,smoothstep(.22,.65,along))
		if h.phase!=Hazard.Phase.ROLL and along>=0. and along<dist and absf(offset.cross(aim))<=radius and world.clear_path(pos,tip):
			sting = h
			armor = null
			dist = along
			continue
		var shell := h.origin+h.body_offset()
		var projection := (shell-pos).dot(aim)
		if projection>=0. and projection<dist and absf((shell-pos).cross(aim))<.29 and world.clear_path(pos,shell):
			armor = h
			sting = null
			dist = projection
	var flower: Hazard
	var bat: Hazard.Colony.Bat
	for h in hazards:
		if h.swarm and not h.gone:
			for b in h.swarm.bats:
				if b.dead:
					continue
				var diff := b.p-pos
				var projection := diff.dot(aim)
				var extent_bat := Vector2(.23,.36) if b.phase==Hazard.Colony.Phase.HANG else Vector2(.44,.24)
				if projection>=0. and projection<dist and absf(diff.cross(aim))<=extent_bat.dot(aim.orthogonal().abs()) and world.clear_path(pos,b.p):
					dist = projection
					flower = h
					bat = b
			continue
		if h.bloom:
			if h.bloom.ready():
				var offset := h.bloom.center-pos
				var along := offset.dot(aim)
				if along>=0. and along<dist and absf(offset.cross(aim))<=h.bloom.radius and world.clear_path(pos,h.bloom.center):
					flower = h
					dist = along
			continue
		if h.flea:
			if not h.gone and not world.solid(h.flea.center):
				var to_flea: Vector2 = h.flea.center-pos
				var projection := to_flea.dot(aim)
				var tolerance := .51 if h.flea.state==Hazard.Flea.State.WALK and h.flea.normal==Vector2.DOWN else .23*h.flea.plane_scale()
				if projection>=0. and projection<dist and absf(to_flea.cross(aim))<=tolerance and world.clear_path(pos,h.flea.center):
					flower = h
					dist = projection
			continue
		if h.hidden or h.gone or (not h.jelly and not h.bomber and not h.frog and not h.beetle and not h.worm and not h.armadillo and not h.welder and h.kind not in [Hazard.LIANA,Hazard.SEED,Hazard.MOTH,Hazard.RUMBLE,Hazard.Vent.NAME]):
			continue
		if h.worm and h.worm.phase==Hazard.Worm.Phase.EXPOSED:
			for part: Vector2 in h.worm.exposed:
				var delta := part-pos
				var projection := delta.dot(aim)
				if projection>=0. and projection<dist and absf(delta.cross(aim))<.46 and world.clear_path(pos,part):
					flower = h
					h.worm.center = part
					dist = projection
			continue
		var center := h.target_center()
		var offset := center-pos
		var along := offset.dot(aim)
		if h.rumble and world.living_rocks.has(h.rumble.home):
			if Vector2i((pos+aim*(dist+.001)).floor())==h.rumble.home and dist<ARC_RANGE:
				flower = h
			continue
		if along>=0. and along<dist and absf(offset.cross(aim))<.46 and world.clear_path(pos,center):
			flower = h
			dist = along
	var struck: Lapilli
	for nest in lapilli:
		var swarm := lapilli[nest]
		var hit := swarm.ray(self,dist)
		if hit>=0:
			struck = swarm
			endpoint = swarm.positions[hit]
			dist = (endpoint-pos).dot(aim)
	var cut: Web
	for web in webs:
		var point := web.ray_hit(pos,pos+aim*dist,time)
		if point.is_finite():
			cut = web
			endpoint = point
			dist = pos.distance_to(point)
	var egg_hit: SilkEgg
	var spider_hit: SilkEgg.Spider
	for egg in silk_eggs:
		if egg.hp>0:
			var offset := egg.pos-pos
			var d := offset.dot(aim)
			if d>=0. and d<dist and absf(offset.cross(aim))<.4 and world.clear_path(pos,egg.pos):
				egg_hit = egg
				spider_hit = null
				dist = d
		for bug in egg.spiders:
			if bug.dead:
				continue
			var offset := bug.center-pos
			var d := offset.dot(aim)
			var reach := .54 if is_zero_approx(aim.y) and not bug.jumping and bug.normal==SilkEgg.UP else .21
			if d>=0. and d<dist and absf(offset.cross(aim))<reach and world.clear_path(pos,bug.center):
				spider_hit = bug
				dist = d
	if spider_hit or egg_hit:
		if spider_hit:
			spider_hit.dead = true
		else:
			egg_hit.hit(self,aim)
		pulse_wait = PULSE
		endpoint = pos+aim*dist
		emit("zap",endpoint)
		return
	if cut:
		if cut.hit_index>=2:
			cut.mother.kill_child(self,cut.hit_index-2)
		else:
			cut.mother.hurt(self,1,aim)
		pulse_wait = PULSE
		emit("zap",endpoint)
		return
	if struck:
		pulse_wait = PULSE
		emit("zap",endpoint)
		struck.scatter(self,endpoint,1.15,false)
		return
	if flower:
		endpoint = bat.p if flower.swarm else flower.target_center()
		pulse_wait = PULSE
		emit("zap",endpoint)
		if flower.bloom:
			flower.bloom.release(aim)
		elif flower.flea:
			flower.flea.kill(flower,self)
		elif flower.jelly:
			flower.jelly.hit(flower,self)
		elif flower.bomber:
			flower.bomber.hit(flower,self)
		elif flower.frog:
			flower.frog.hit(flower,self)
		elif flower.beetle:
			flower.beetle.hit(flower,self)
		elif flower.worm:
			flower.worm.hit(flower,self)
		elif flower.armadillo:
			emit("carapace",endpoint)
		elif flower.welder:
			flower.welder.hit()
			emit("carapace",endpoint)
		elif flower.swarm:
			flower.swarm.kill(flower,self,bat)
		elif flower.vent:
			flower.vent.hit(flower,self)
		elif flower.rumble and flower.rumble.state==flower.rumble.State.HIDDEN:
			flower.rumble.noise(self,endpoint)
		elif flower.rumble:
			flower.rumble.hit(flower,self)
		elif flower.moth:
			flower.moth.hit(flower,self)
		elif flower.seedling:
			_hit_seed(flower)
		elif flower.vine_stunned():
			flower.sever_vine()
			emit("vine_rewind",endpoint)
			album.record("liana",world.planet)
		else:
			emit("carapace",endpoint)
		return
	if armor:
		armor.hit_shell(aim)
		endpoint = pos+aim*dist
		pulse_wait = PULSE
		emit("zap",endpoint)
		emit("carapace",endpoint)
		return
	if sting:
		sting.kill_scorpion()
		endpoint = sting.origin+sting.stinger_offset()
		pulse_wait = PULSE
		emit("zap",endpoint)
		return
	endpoint = pos+aim*dist if victim.is_empty() else victim.p
	pulse_wait = PULSE
	emit("zap",endpoint)
	if not victim.is_empty():
		if practice_enabled:
			emit("practice_ray_hit",victim.p)
		destroy(victim)
		for next: Dictionary in enemies:
			if next.index==victim.index or next.grace>0.:
				continue
			if endpoint.distance_to(next.p)<3.15 and world.clear_path(endpoint,next.p) and world.clear_path(pos,next.p):
				fork = next.p
				fork_time = 0.105
				destroy(next)
				break
	elif dist < ARC_RANGE:
		var before := dug
		shatter(endpoint,1.26,aim,Burrow.Tool.RAY)
		if before < dug:
			emit("impact",endpoint)
			squash = 0.26

func shatter(p: Vector2, radius: float, dir := Vector2.ZERO, tool := Burrow.Tool.BOMB) -> void:
	var blocks := world.carve(p,radius,dir,tool,levels.ray,pos)
	var disturbed := {}
	var stagger := 0.
	for h in hazards:
		if h.flea and not h.gone and h.flea.state==Hazard.Flea.State.WALK and h.flea.depth==0.:
			var cell := Vector2i(h.flea.center.floor())
			if blocks.has(cell):
				h.hidden = false
				# Roll once per broken block, even when several fleas share it.
				var first := not disturbed.has(cell)
				disturbed[cell] = true
				if h.flea.uncover(self,first,stagger):
					stagger += Hazard.Flea.STAGGER
					next_flea_attack = maxf(next_flea_attack,time+stagger+Hazard.Flea.SHIFT+Hazard.Flea.WARNING)
		if h.worm and tool==Burrow.Tool.BOMB:
			h.worm.uncover(h,world,blocks)
		if h.swarm and not h.gone and tool==Burrow.Tool.RAY:
			h.swarm.hit_ceiling(self,Vector2i((p+dir*.01).floor()))
		if h.rumble and not h.gone and (not blocks.is_empty() or not world.resisted.is_empty()):
			h.rumble.noise(self,p)
		if h.kind!=Hazard.SCORPION or h.gone or h.phase!=Hazard.Phase.IDLE:
			continue
		if blocks.has(h.support):
			h.seek_stone(self)
		elif tool==Burrow.Tool.RAY and world.resisted.has(h.support):
			h.reveal_tail(self)
	if blocks.has(Vector2i(rock_hint_at.floor())):
		rock_hint_time = 0.
	if not world.resisted.is_empty():
		_rock_feedback(p,tool)
	if blocks.is_empty():
		return
	for cell: Vector2i in blocks:
		changed.append(cell)
		var center := Vector2(cell)+Vector2(0.5,0.5)
		var kind: int = blocks[cell]
		emit("chips",center,kind)
		var hidden := world.hidden_kind(cell)
		if hidden!="" and hidden!="pack":
			var item: String = world.hidden[hidden][cell]
			world.hidden[hidden].erase(cell)
			match hidden:
				"diamond": drop(center,1,item)
				"enemy": _spawn_blob(item,center,null,false)
				"reward": world.gadget_positions[item] = center
		if kind==Burrow.BLUE_CUBE:
			continue
		score += 5
		dug += 1
		if Burrow.ORES.has(kind):
			var gem: String = Burrow.ORES[kind]
			drop(center,Gems.TIERS[gem].pieces,gem)

func _rock_feedback(p: Vector2, tool: Burrow.Tool) -> void:
	var closest := INF
	for c: Vector2i in world.resisted:
		var point := Vector2(c)+Vector2(.5,.5)
		var distance := point.distance_squared_to(p)
		if distance>=closest:
			continue
		closest = distance
		rock_hint_at = point
		var kind: int = world.resisted[c]
		var hits := world.required_hits(c,tool,levels.ray)
		if world.rooted(c):
			rock_hint = "Le radici proteggono la roccia"
		elif kind==Burrow.STONE and hits==2:
			rock_hint = ""
		elif hits>0:
			rock_hint = "Resistenza   %d/%d" % [hits-world.wear[c],hits]
		elif kind in [Burrow.ROOTS,Burrow.SPORES]:
			rock_hint = "Cortina di spore" if kind==Burrow.SPORES else "Radici vive"
		elif kind==Burrow.LANDING_PAD:
			rock_hint = "Acciaio  ·  Indistruttibile" if world.steel.has(world.steel_origin(c)) else "Base di atterraggio  ·  Indistruttibile"
		elif kind==Burrow.CORE:
			rock_hint = "Roccia troppo dura"
			if world.site.lake.grow(1).has_point(c) and not lake_open():
				# Hitting the roof or the bottom should also lead to an entrance.
				known_gates[0 if point.x<world.site.lake.get_center().x else 1] = true
				rock_hint = "Lago protetto  ·  Cerca il varco laterale"
		elif kind==Burrow.BRECCIA:
			rock_hint = "Breccia   ·   Usa una bomba"
		elif kind==Burrow.COMPACT:
			rock_hint = "Roccia compatta   ·   Raggio LV 2"
		else:
			rock_hint = "Pietra   ·   Usa il raggio"
	# Keep gate discovery above active even when the popup is disabled.
	if not shows_help():
		rock_hint = ""
	rock_hint_time = 0. if rock_hint.is_empty() else .8

func drop(p: Vector2, amount: int, kind := "blue", monster_gem := false) -> void:
	# Scatter from the break, independently of the hero's position.
	for i in amount:
		var spread := lerpf(-1.,1.,(i+.5)/amount)
		var v := Vector2(spread*3.9,rng.randf_range(5.1,7.7)-absf(spread))
		loot.append({"p":p,"v":v,"age":0.0,"kind":kind,"launch":.38+.035*i,
			"phase":p.x*1.37+3.*p.y+i*1.82})
		if monster_gem:
			loot[-1].monster_gem = true

func destroy(e: Dictionary) -> void:
	if e.grace>0. or not enemies.has(e):
		return
	if e.kind=="thief" and not thief.hit(e):
		emit("thief_hit",e.p)
		return
	enemies.erase(e)
	if e.splits>0:
		enemies.append_array(blobs.divide(e,world,_gem_rng.randi_range(0,1)))
		emit("split",e.p,e)
		return
	# A surviving fragment keeps its whole family alive for scoring and respawn.
	if e.kind=="egg" and not e.has("stage"):
		enemies.append(Spider.drop(e))
	elif e.generation==0 or not enemies.any(func(other): return other.family==e.family):
		popped += 1
		if e.kind=="thief":
			thief.release(self,e)
		elif e.fissure:
			blobs.rest(e.fissure,world)
		score += Blobs.POINTS
	if not e.gem.is_empty():
		drop(e.p,1,e.gem,true)
	emit("pop",e.p,e)

func _hit_seed(h: Hazard) -> void:
	var center := h.origin+Hazard.Seed.CENTER
	if not h.seedling.exposed():
		h.seedling.rebound(h,world)
		emit("pod_bounce",center)
		return
	h.gone = true
	emit("pod_crack",center)
	album.record("saltabaccello",world.planet)
	drop(center,2,"pod_shell")
	# Let the halves separate before the pilot can collect either one.
	for i in 2:
		var shell := loot[-1-i]
		shell.v = Vector2(2.6 if i==0 else -2.6,4.2)
		shell.pickup_delay = .45

func smash(p: Vector2, radius: float, bomb := false) -> void:
	if bomb:
		for egg in silk_eggs:
			for bug in egg.spiders:
				if not bug.dead and bug.center.distance_to(p)<=radius and world.clear_path(p,bug.center):
					bug.dead = true
		for web in webs:
			for j in web.mother.brood.size():
				if web.mother.brood[j].distance_to(p)<=radius:
					web.mother.kill_child(self,j)
			if web.mother.pos.distance_to(p)<=radius:
				web.mother.hurt(self,web.mother.HP,p.direction_to(web.mother.pos))
	if bomb:
		for nest in lapilli:
			lapilli[nest].scatter(self,p,radius,true)
	_flea_noise(p,10. if bomb else 4.)
	for h in hazards:
		if h.flea and not h.gone and (bomb or h.flea.depth>=.98) and not world.solid(h.flea.center) and p.distance_to(h.flea.center)<radius and world.clear_path(p,h.flea.center):
			h.flea.kill(h,self)
		if h.swarm and not h.gone:
			h.swarm.blast(h,self,p,radius,true,bomb)
		if h.rumble and not h.gone and p.distance_to(h.rumble.center)<radius and world.clear_path(p,h.rumble.center,Vector2i(h.rumble.center.floor())):
			h.rumble.hit(h,self)
		if bomb and h.jelly and not h.gone and p.distance_to(h.jelly.center)<radius and world.clear_path(p,h.jelly.center):
			h.jelly.hit(h,self,2)
		if bomb and h.bomber and not h.gone and p.distance_to(h.bomber.center)<radius and world.clear_path(p,h.bomber.center):
			h.bomber.hit(h,self,true,p)
		if bomb and h.bloom:
			h.bloom.bomb(self,p,radius,0)
		if bomb and h.frog and not h.gone and p.distance_to(h.frog.center)<radius and world.clear_path(p,h.frog.center):
			h.frog.hit(h,self,true)
		if h.beetle and not h.gone and p.distance_to(h.beetle.center)<radius and world.clear_path(p,h.beetle.center):
			h.beetle.hit(h,self)
		if h.worm and h.worm.phase==Hazard.Worm.Phase.SURFACE and not h.gone and not h.hidden and p.distance_to(h.worm.center)<radius and world.clear_path(p,h.worm.center):
			h.worm.hit(h,self,3 if bomb else 1)
		if h.moth and not h.gone and p.distance_to(h.moth.center)<radius and world.clear_path(p,h.moth.center):
			h.moth.hit(h,self)
		if h.seedling and not h.gone:
			var center := h.origin+Hazard.Seed.CENTER
			if p.distance_to(center)<radius and world.clear_path(p,center):
				_hit_seed(h)
	for e: Dictionary in enemies.duplicate():
		if p.distance_to(e.p) < radius and world.clear_path(p,e.p):
			destroy(e)

static func is_gas_bomb(kind: int) -> bool:
	return kind==GAS or kind==GAS+1

func select_mode(next: int) -> void:
	if captor:
		return
	if (practice_enabled or expedition_enabled) and next not in [RAY,NORMAL]:
		return
	intake.stop()
	winding = 0.
	charge = 0.
	if swimming and next in [RAY,SUCTION]:
		return
	mode = next
	emit("mode",pos,mode)

func cycle_mode() -> void:
	var index := order.find(mode)
	for i in order.size():
		index = (index+1)%order.size()
		var candidate: int = order[index]
		if swimming and candidate in [RAY,SUCTION]:
			continue
		if candidate==OVERLOAD and not fungi.nearby(pos):
			continue
		if is_gas_bomb(candidate) and not gas_ammo[candidate-GAS+1]:
			continue
		select_mode(candidate)
		break

func move_mode(index: int, step: int) -> void:
	if not at_ship() or index<0 or index>=order.size():
		return
	var other := posmod(index+step,order.size())
	var value: int = order[index]
	order[index] = order[other]
	order[other] = value

func active_bombs() -> int:
	var total := placed.size()
	for ball in flights:
		if ball.mode in [NORMAL,OVERLOAD]:
			total += 1
	return total

func launch_bomb(kind: int, power: float) -> void:
	if captor or bomb_wait>0. or chain_wait>=0. or pulled_by_frog() or kind<NORMAL or kind==SUCTION or kind>=MODES.size():
		return
	if is_gas_bomb(kind):
		var color := kind-GAS+1
		if not gas_ammo[color]:
			emit("no_ammo",pos)
			return
		gas_ammo[color] -= 1
	elif bombs>0:
		bombs -= 1
	else:
		emit("empty",pos)
		return
	bomb_wait = LAUNCH_DELAY
	var ball := Throw.launch(world,pos,aim,power,kind)
	if kind==OVERLOAD:
		ball.targets = fungi.live_targets()
	flights.append(ball)
	emit("place",pos,kind)

func _land_capsule(ball: Dictionary) -> void:
	var p: Vector2 = ball.p
	if ball.mode==NORMAL:
		placed.append(p)
		return
	var chemical: int = ball.mode-GAS+1 if is_gas_bomb(ball.mode) else 0
	for h in hazards:
		if h.bloom and not h.gone:
			h.bloom.bomb(self,p,bomb_radius(),chemical)
			h.gone = h.bloom.dead
	if ball.mode==OVERLOAD:
		var radius := bomb_radius()
		emit("overload",p,radius)
		for point in fungi.overload(world,p,radius,ball.targets):
			emit("fungus_pop",point)
			drop(point,ElectricFungi.YIELD_PER_CAP,FUNGUS_PIECE)
		return
	if is_gas_bomb(ball.mode):
		for h in hazards:
			if h.swarm and not h.gone:
				h.swarm.blast(h,self,p,bomb_radius(),false)
		gas_bursts.append(GasBurst.new(p,ball.mode-GAS+1,bomb_radius()))
		emit("gas_release",p,ball.mode-GAS+1)

func _pressure(p: Vector2, radius: float, force: float) -> void:
	var wave := Wave.new(world,p,radius,force)
	var recoil := wave.impulse(pos)
	if not recoil.is_zero_approx():
		sway_speed = (sway_speed+recoil).limit_length(7.)
		squash = maxf(squash,minf(.68,recoil.length()*.1))
	if force==Wave.BURST:
		for pocket in world.pockets:
			pocket.stir(wave.impulse(pocket.area.get_center()))
	for g in loot:
		if g.kind!=Lapilli.ITEM:
			wave.scatter(g)
	if not heart_bonus.is_empty():
		wave.scatter(heart_bonus)
	for e in enemies:
		wave.displace(e,1.45 if force==Wave.BURST else 1.,e.kind not in ["violet","thief"])
	for f in friends:
		if joined.has(f.kind) or f.has("stolen"):
			continue
		var flying: bool = f.kind=="luccivola"
		var swimming_now: bool = f.kind=="echofin" and world.wet(f.p)
		wave.displace(f,.57,not flying and not swimming_now)
		if flying and f.has("push"):
			f.returning = true
	for h in blobs.hazards:
		var impulse := wave.impulse(h.p)
		if not impulse.is_zero_approx():
			h.v = (h.v+impulse*.65).limit_length(6.)

func _blast_player(origin: Vector2, radius: float) -> void:
	var distance := origin.distance_to(pos)
	if invulnerable>0. or hearts<=0. or distance>=radius or not world.clear_path(origin,pos):
		return
	var proximity := 1.-distance/radius
	var maximum := BOMB_TUTORIAL_MAX_DAMAGE if practice_enabled else BOMB_SELF_MAX_DAMAGE
	var damage := maxf(.25,roundf(proximity*maximum*4.)*.25)
	var direction := origin.direction_to(pos)
	if direction.is_zero_approx():
		direction = Vector2(-facing,.4).normalized()
	var kick := Vector2(direction.x*7.,maxf(3.2,4.5+direction.y*2.5))*lerpf(.5,1.,proximity)
	_hurt(damage,kick,"Ti ha colpito la tua granata")
	var spilled := _spill_diamonds(direction)
	emit("self_bomb",pos,spilled)

func _spill_diamonds(direction: Vector2) -> int:
	var available := risk_count()
	if available<=0:
		return 0
	var limit := 1 if practice_enabled else BOMB_SPILL_LIMIT
	var amount := mini(limit,maxi(1,roundi(available*BOMB_SPILL_FRACTION)))
	for i in amount:
		# Draw physical diamonds without replacement; spent blues have no pickup.
		var ticket := rng.randi_range(0,available-i-1)
		for kind in Gems.TIERS:
			var count: int = pending_gems.get(kind,0)-(pending_spent if kind=="blue" else 0)
			ticket -= maxi(0,count)
			if ticket>=0:
				continue
			var spread := lerpf(-.62,.62,(i+.5)/amount)+rng.randf_range(-.12,.12)
			var velocity := direction.rotated(spread)*rng.randf_range(5.5,8.5)+Vector2(0,2.)
			drop_carried_gem(kind,velocity,BOMB_PICKUP_DELAY)
			break
	return amount

func drop_carried_gem(kind: String, velocity: Vector2, delay: float) -> void:
	pending_gems[kind] -= 1
	gem_counts[kind] -= 1
	var value: int = Gems.TIERS[kind].value
	gems -= value
	diamond_balance -= value
	score = maxi(0,score-10*value)
	if kind=="blue":
		blue_available -= 1
	loot.append({"p":pos,"v":velocity,"age":0.,"kind":kind,"launch":.48,
		"pickup_delay":delay,"phase":rng.randf_range(0.,TAU)})

func update_bombs(dt: float) -> void:
	for i in range(gas_bursts.size()-1,-1,-1):
		gas_bursts[i].age += dt
		if gas_bursts[i].color!=GasBurst.SCORPION and gas_bursts[i].age>=GasBurst.LIFETIME:
			gas_bursts.remove_at(i)
	for ball in flights.duplicate():
		var incoming: Vector2 = ball.v
		var landed := Throw.step(world,ball,dt)
		var bounce: bool = incoming.x*ball.v.x<0. or (absf(incoming.y)>1. and incoming.y*ball.v.y<0.)
		if ball.mode==NORMAL and (landed or bounce) and incoming.length()>2.:
			_pressure(ball.p,1.52,Wave.BOUNCE)
			emit("bounce",ball.p)
		if landed:
			flights.erase(ball)
			_land_capsule(ball)
	if chain_wait<0.:
		return
	if chain_wait>dt:
		chain_wait -= dt
		return
	var p: Vector2
	if not placed.is_empty():
		p = placed.pop_front()
	else:
		var index := flights.find_custom(func(b): return b.mode==NORMAL)
		if index<0:
			chain_wait = -1.
			return
		p = flights.pop_at(index).p
	var radius := bomb_radius()
	# The outer metre pushes survivors without extending the lethal radius.
	smash(p,radius+.5,true)
	_pressure(p,radius+PRESSURE_MARGIN,Wave.BURST)
	_blast_player(p,radius+.5)
	shatter(p,radius,Vector2.ZERO,Burrow.Tool.BOMB)
	emit("burst",p,radius)
	chain_wait = .105 if not placed.is_empty() or flights.any(func(b): return b.mode==NORMAL) else -1.

func _update_heart(dt: float) -> void:
	if heart_bonus.is_empty():
		return
	_fall_or_hover(heart_bonus,dt,HEART_HALF,.25)
	if hearts<=0. or hearts>=MAX_HEARTS:
		return
	var p: Vector2 = heart_bonus.p
	var delta := (p-pos).abs()
	var reach := HALF+HEART_HALF
	if delta.x>reach.x or delta.y>reach.y or not world.clear_path(pos,p):
		return
	var restored := minf(HEART_HEAL,MAX_HEARTS-hearts)
	hearts += restored
	heart_bonus.clear()
	emit("heal",p,restored)

func robbie_delay(level: int) -> float:
	return 4.-.75*level

func update_loot(dt: float) -> void:
	_update_heart(dt)
	var upgrades := maxi(0,levels.magnet-1)
	if belt.slots.has("magnet"):
		upgrades = maxi(upgrades,belt.levels.magnet)
	var radius := MAGNET_RADIUS+MAGNET_STEP*upgrades+(.18 if squad.has("luccivola") else 0.)
	var reach := HALF+GEM_HALF
	for i in range(loot.size()-1,-1,-1):
		var piece := loot[i]
		piece.age += dt
		var launched := piece.has("launch")
		if launched and piece.age<float(piece.get("pickup_delay",.15)):
			_fall_or_hover(piece,dt,_gem_half(piece))
			continue
		if INGREDIENTS.has(piece.kind) and not pending_ingredients.has(piece.kind) and cargo_used()>=levels.cargo:
			if launched:
				_fall_or_hover(piece,dt,_gem_half(piece))
			if pos.distance_to(piece.p)<1. and world.clear_path(pos,piece.p):
				_full_hint()
			continue
		var pulled: bool = piece.kind!=Lapilli.ITEM and _pull_gem(piece,dt,radius,upgrades)
		if not pulled and levels.robbie>1 and not practice_enabled and not launched and time>=robbie_pickup_at \
				and Gems.TIERS.has(piece.kind) and buddy.distance_squared_to(piece.p)<=1.0 \
				and world.clear_path(buddy,piece.p) and world.clear_path(buddy,pos):
			pulled = _pull_gem(piece,dt,INF,upgrades)
			if pulled:
				robbie_pickup_at = time+robbie_delay(levels.robbie)
		if not pulled and launched:
			_fall_or_hover(piece,dt,_gem_half(piece))
		var delta: Vector2 = (piece.p-pos).abs()
		if delta.x>reach.x or delta.y>reach.y or not world.clear_path(pos,piece.p):
			continue
		var kind: String = piece.kind
		if INGREDIENTS.has(kind):
			if kind==Lapilli.ITEM:
				carried_shards.append(piece.nest)
				lapilli[piece.nest].release()
			pending_ingredients[kind] = pending_ingredients.get(kind,0)+1
			emit("ingredient",piece.p,kind)
			loot.remove_at(i)
			continue
		var value: int = Gems.TIERS[kind].value
		gem_counts[kind] += 1
		pending_gems[kind] = pending_gems.get(kind,0)+1
		if kind=="blue":
			blue_available += 1
		gems += value
		diamond_balance += value
		score += 10*value
		if not Gems.TIERS[kind].has("pieces"):
			emit("rare",piece.p,kind)
		else:
			emit("collect",piece.p)
		loot.remove_at(i)

func _in_intake(p: Vector2) -> bool:
	return intake.held and not intake.blocked and not intake.sealed and Intake.in_cone(
		p-pos,aim,vacuum_reach(),tan(vacuum_angle()*.5)) and world.clear_path(pos,p)

func _pull_gem(piece: Dictionary, dt: float, radius: float, upgrades: int) -> bool:
	var p: Vector2 = piece.p
	var pull: float = piece.get("pull",0.)
	# A little extra range once moving lets a running explorer pass the gem.
	var reach := radius+(.9 if pull>0. else 0.)
	if squad.has("luccivola") and piece.has("launch") and piece.age<.72:
		reach += 2.4
	if (p.distance_squared_to(pos)<=reach*reach and world.clear_path(p,pos)) or _in_intake(p):
		pull = minf(12.+upgrades*2.,maxf(2.,pull)+dt*(46.+upgrades*12.))
		var next := p.move_toward(pos,pull*dt)
		if not world.blocked(next,_gem_half(piece)):
			piece.erase("floor_y")
			piece.pull = pull
			piece.v = p.direction_to(pos)*pull
			piece.p = next
			return true
	if pull>0.:
		piece.erase("pull")
		piece.v = Vector2.ZERO
	return false

func _gem_half(piece: Dictionary) -> Vector2:
	return GEM_HALF*(1.2 if piece.kind=="green" else 1.)

func _fall_or_hover(piece: Dictionary, dt: float, half: Vector2, height := HOVER) -> void:
	var p: Vector2 = piece.p
	var v: Vector2 = piece.v
	var kind: String = piece.get("kind","")
	var ingredient := INGREDIENTS.has(kind) and kind!=FUNGUS_PIECE
	var direct := ingredient or piece.has("monster_gem")
	var altitude := .5 if ingredient else half.y+height
	if kind==Hazard.Bomber.ITEM and v.y<=0.:
		var surface := world.liquid.lava_surface_below(p,altitude+.32)
		if is_finite(surface):
			var target := surface+altitude+BOB*sin(time*3.7+piece.phase)
			var next := Vector2(p.x,lerpf(p.y,target,1.-exp(-18.*dt)))
			if not world.blocked(next,half):
				piece.erase("floor_y")
				piece.p = next
				piece.v = Vector2.ZERO
				return
	if piece.has("floor_y"):
		var floor_y: float = piece.floor_y
		if _supported(p.x,floor_y,half.x):
			var progress := minf(1.,(time-piece.landed_at)/piece.settle_time)
			var drift := smoothstep(0.,1.,progress)
			var bob := BOB*sin(time*3.7+piece.phase)
			piece.p.x = lerpf(piece.landing_x,piece.rest_x,drift)
			if direct:
				piece.p.y = lerpf(piece.landing_y,floor_y+altitude,progress*(2.-progress))+bob*drift
			else:
				piece.p.y = floor_y+half.y+(height+bob)*drift+.085*sin(PI*progress)
			return
		piece.erase("floor_y")
	v.y = maxf(-17.,v.y-dt*18.)
	if world.blocked(p+Vector2(v.x*dt,0),half):
		v.x *= -.56
	else:
		p.x += v.x*dt
	# Brake above the support instead of landing first and lifting back up.
	if direct and v.y<=0.:
		var floor_y := floorf(p.y)
		var gap := p.y-floor_y-altitude
		if gap<=maxf(.34,-v.y*dt) and _supported(p.x,floor_y,half.x):
			piece.p = p
			piece.v = Vector2.ZERO
			piece.landed_at = time
			piece.landing_x = p.x
			piece.landing_y = p.y
			piece.rest_x = _open_spot(p,half,floor_y)
			piece.floor_y = floor_y
			piece.settle_time = clampf(2.*absf(gap)/maxf(1.,-v.y),.08,.24)+absf(piece.rest_x-p.x)*.18
			return
	if not world.blocked(p+Vector2(0,v.y*dt),half):
		p.y += v.y*dt
	elif v.y>0.:
		v.y *= -.38
	else:
		var floor_y := floorf(p.y)
		p.y = floor_y+half.y
		if v.y < -4.8:
			v.y *= -.27
			v.x *= .46
		else:
			v = Vector2.ZERO
			piece.landed_at = time
			piece.landing_x = p.x
			piece.rest_x = _open_spot(p,half,floor_y)
			piece.settle_time = .16+absf(piece.rest_x-p.x)*.18
			piece.floor_y = floor_y
	piece.p = p
	piece.v = v

func _supported(x: float, y: float, half_width: float) -> bool:
	return world.blocked(Vector2(x,y-.01),Vector2(half_width,.01))

# Let the last bounce separate diamonds landing together on a ledge.
# Stop the search at a wall or a gap, even if a clear spot lies beyond it.
func _open_spot(p: Vector2, half: Vector2, floor_y: float) -> float:
	var nearby: Array[float] = []
	for other: Dictionary in loot:
		if other.get("floor_y",INF)==floor_y and absf(other.rest_x-p.x)<2.1:
			nearby.append(other.rest_x)
	var best := p.x
	var clearance := 0.
	for side in [-1,1]:
		for i in 17:
			var x: float = p.x+side*i*.10
			if not _supported(x,floor_y,half.x) or world.blocked(Vector2(x,p.y),half):
				break
			var space := .38
			for occupied in nearby:
				space = minf(space,absf(x-occupied))
			if space>clearance or (space==clearance and absf(x-p.x)<absf(best-p.x)):
				best = x
				clearance = space
			if space>=.38:
				break
	return best

func _walk(actor: Dictionary, dx: float, half: Vector2, dt: float) -> void:
	var p: Vector2 = actor.p
	# Check the actual footprint before a step can carry the walker over a new hole.
	if actor.v.y<=0. and dx!=0. and _supported(p.x,p.y-half.y,half.x):
		p = world.slide(p,Vector2(dx,0),half)
	var vy := maxf(-12.,actor.v.y-24.*dt)
	var down := Vector2(0,vy*dt)
	if vy>0.:
		var next := world.slide(p,down,half)
		if next.y<p.y+down.y-.0001:
			vy = 0.
		p = next
	elif world.blocked(p+down,half):
		# Surfaces are whole grid rows. Snap exactly to avoid a residual hover.
		p.y = floorf(p.y)+half.y
		vy = 0.
	else:
		p += down
	actor.v = Vector2((p.x-actor.p.x)/dt,vy)
	actor.p = p

func reset_tail() -> void:
	_tail_age = 0.
	buddy_velocity = Vector2.ZERO

func _start_tail() -> void:
	if _tail_age<=0.:
		_tail_heights.resize(13)
		_tail_heights.fill(Vector2(pos.y,buddy.y))
		_tail_head = 0
	_tail_age = .24

func _record_tail(dt: float) -> void:
	if _tail_age<=0.:
		return
	if climbing or swimming:
		_tail_age = 0.
		return
	_tail_age = _tail_age-dt if grounded else .24
	_tail_head = (_tail_head+1)%_tail_heights.size()
	_tail_heights[_tail_head] = Vector2(pos.y,buddy.y)

func _tail_height(index: int) -> Vector2:
	if _tail_age<=0.:
		return Vector2(pos.y,buddy.y)
	var delay := (index+1)*TAIL_DELAY*60.
	var frame := posmod(_tail_head-floori(delay),_tail_heights.size())
	var past := _tail_heights[frame].lerp(_tail_heights[frame-1],delay-floorf(delay))
	# Dopo l'atterraggio smaltisci il ritardo residuo senza tagliare la curva.
	return Vector2(pos.y,buddy.y).lerp(past,smoothstep(0.,.06,_tail_age))

func squad_offset(index: int) -> Vector2:
	# Fila bassa sotto Robbie, indipendente dalle bolle di trasporto.
	return Vector2(-buddy_travel_dir*(1.+index*.75),-.18+.08*sin(time*3.+index))

func gate_hint() -> String:
	if world.planet=="Nox":
		return "Spore dense  ·  Filtro 2 o " + ("Sporello" if studied.has("sporello") else "un amico che filtra") + "  ·  Torna alla nave"
	if near_gate>=0:
		var rock := (near_gate==0)==(world.planet!="Abisso")
		if rock and levels.ray>=2:
			return "Roccia compatta  ·  Tieni premuto per scavare"
		if rock and squad.has("luccivola"):
			return "Luccivola può aprire le radici dall’altro lato"
		if not rock and levels.ray>=2:
			return "Usa il raggio sulla roccia dall’altro lato"
	return "Raggio 2 sulla roccia o luce sulle radici  ·  Torna alla nave"

func can_open(material: int) -> bool:
	match material:
		Burrow.COMPACT: return levels.ray>=2
		Burrow.ROOTS: return squad.has("luccivola")
		Burrow.SPORES: return levels.filter>=2 or squad.has("sporello")
	return false

func lake_open() -> bool:
	for gate in world.gates:
		if not world.cells.has(gate) and not world.cells.has(gate+Vector2i.DOWN):
			return true
	return false

func gate_target() -> Vector2:
	var best := INF
	var target := Vector2.ZERO
	for i in world.gates.size():
		var gate := world.gates[i]
		var center := Vector2(gate)+Vector2(.5,1.)
		var material: int = world.cells.get(gate,world.cells.get(gate+Vector2i.DOWN,0))
		var distance := pos.distance_to(center)
		if not can_open(material):
			if not known_gates.has(i):
				continue
			distance += Burrow.RIGHT-Burrow.LEFT
		if distance<best:
			best = distance
			target = center
	return target

func _visit_gates() -> void:
	near_gate = -1
	for i in world.gates.size():
		var gate := world.gates[i]
		var point := Vector2(gate)+Vector2(.5,1.)
		if pos.distance_squared_to(point)>10.:
			continue
		var cell := gate if world.cells.has(gate) else gate+Vector2i.DOWN
		var kind: int = world.cells.get(cell,0)
		if not kind or not world.clear_path(pos,Vector2(cell)+Vector2(.5,.5),cell):
			continue
		known_gates[i] = true
		if kind==Burrow.COMPACT or not can_open(kind):
			near_gate = i
			continue
		changed.append_array(world.open_gate(gate))
		emit("unseal",point,kind)

func update_friends(dt: float) -> void:
	_visit_gates()
	var cargo := 0
	for f: Dictionary in friends:
		if f.has("stolen"):
			continue
		if joined.has(f.kind):
			var index := squad.find(f.kind)
			var target: Vector2
			if index>=0:
				target = Vector2(pos.x,_tail_height(index).x)+squad_offset(index)+sway*.25
				if world.solid(target):
					target = pos+Vector2(0.,(.95+.7*index)*(-1. if vel.y>0. else 1.))
			elif transporting(f.kind):
				target = _bubble_target(cargo)
				cargo += 1
			else:
				f.p = Vector2(Burrow.SHAFT,HALF.y)
				continue
			_follow_item(f,target,dt)
			continue
		var delta: Vector2 = f.p-pos
		var room: bool = cargo_used()<levels.cargo
		if not f.seen and delta.length()<6.5 and world.clear_path(pos,f.p):
			f.seen = true
			if room and f.kind=="luccivola" and delta.length()>1.4:
				f.dir = 1. if delta.x>=0. else -1.
				f.flee = 1.22
				emit("chase",f.p)
		var u: float = time*2.7+f.phase
		var x: float = f.home.x+.44*sin(u*.61)
		if f.has("push"):
			var fish: bool = f.kind=="echofin"
			var half := ECHO_HALF if fish else (Vector2(.32,.33) if f.kind=="luccivola" else MOSS_HALF)
			Wave.drift(f,world,half,dt,fish and world.wet(f.p))
		if f.kind=="luccivola":
			if f.flee>0.:
				var previous: Vector2 = f.p
				var step := Vector2(f.dir*4.35*dt,0)
				f.p = world.slide(f.p,step,Vector2(.38,.4))
				f.flee = maxf(0.,f.flee-dt) if absf(f.p.x-previous.x)>.001 else 0.
				f.home = f.p
			else:
				var hover := Vector2(x,f.home.y+.26*sin(u))
				if f.has("returning"):
					if not f.has("push"):
						var step: Vector2 = f.p.move_toward(hover,dt*2.)-f.p
						f.p = world.slide(f.p,step,Vector2(.32,.33))
						if f.p.is_equal_approx(hover):
							f.erase("returning")
				elif not world.blocked(hover,Vector2(.32,.33)):
					f.p = hover
		elif f.kind=="echofin" and world.wet(f.p):
			# Stay in the water that remains, even if it has drained into a lower room.
			var target := Vector2(x,f.home.y+.26*sin(u))
			var next: Vector2 = f.p.move_toward(target,dt*1.25)
			if world.wet(next) and not world.blocked(next,ECHO_HALF):
				f.p = next
			f.v = Vector2.ZERO
		else:
			_walk(f,clampf(x-f.p.x,-dt,dt),ECHO_HALF if f.kind=="echofin" else MOSS_HALF,dt)
			if absf(f.v.x)>.05:
				f.dir = signf(f.v.x)
		var body := ECHO_HALF if f.kind=="echofin" else (Vector2(.32,.33) if f.kind=="luccivola" else MOSS_HALF)
		album.observe(self,f.kind,f.p,body)
		if pos.distance_to(f.p)<1.35 and world.clear_path(pos,f.p):
			if not room:
				_full_hint()
				continue
			# The rescue bubble first comes to the astronaut's hands.
			f.p = pos+(f.p-pos).limit_length(.58)
			album.observe(self,f.kind,f.p,body)
			joined[f.kind] = joined.size()
			f.erase("push")
			f.erase("returning")
			bombs = MAGAZINE-active_bombs()
			recharge = 0
			if not f.has("rewarded"):
				score += 250
				f.rewarded = true
			emit("friend",f.p,f.kind)

	for bubble in parcels():
		_follow_item(bubble,_bubble_target(cargo),dt)
		cargo += 1
	for kind in pending_ingredients:
		if not ingredient_flights.has(kind):
			ingredient_flights[kind] = {"p":buddy}
		_follow_item(ingredient_flights[kind],_bubble_target(cargo),dt)
		cargo += 1
	for vial in gas_cargo:
		if not vial.has("p"):
			vial.p = buddy
		_follow_item(vial,_bubble_target(cargo),dt)
		cargo += 1

func _bubble_target(index: int) -> Vector2:
	# Robbie guida il carico. La mira del pilota non inverte la fila.
	var distance := .76+.66*index
	var trail := Vector2(buddy_side*distance,.63+.08*sin(time*4.+index))
	if buddy_single_file:
		trail = Vector2(0.,-buddy_ladder_direction*distance)
	var target := Vector2(buddy.x,_tail_height(index).y)+trail
	if not world.solid(target):
		return target
	for offset in [Vector2(buddy_side*distance,0.),Vector2(0.,distance),Vector2(-buddy_side*distance,0.),Vector2(0.,-distance)]:
		if not world.solid(buddy+offset):
			return buddy+offset
	return buddy

func _full_hint() -> void:
	if cargo_hint<=0.:
		emit("full",pos)
		cargo_hint = 2.

func update_enemies(dt: float) -> void:
	for e: Dictionary in enemies.duplicate():
		if e.has("birth"):
			blobs.advance_birth(self,e,dt)
			continue
		# The light flying blob can ride the current towards the player.
		if e.kind=="violet" and _in_intake(e.p):
			var drift: Vector2 = e.p.direction_to(pos)*dt*1.35
			e.p = world.slide(e.p,drift,Blobs.HALF.violet)
		if e.has("push"):
			Wave.drift(e,world,Blobs.half_size(e),dt)
		if e.kind=="thief":
			thief.step(self,e,dt)
			if not thief.active:
				continue
		elif e.has("stage"):
			Spider.step(e,self,dt)
		elif e.get("practice_patrol",false):
			var patrol := Vector2(.40*sin(time*1.35),0.)
			var goal: Vector2 = e.home+patrol
			var step: Vector2 = e.p.move_toward(goal,dt*1.1)-e.p
			e.p = world.slide(e.p,step,Blobs.half_size(e))
			e.v = step/dt
			if absf(step.x)>.001:
				e.dir = signf(step.x)
		else:
			blobs.step(e,world,pos,time,dt,belt.cloak<=0.)
		if e.generation>0:
			blobs.separate(e,enemies,world,dt)
		album.observe(self,Album.enemy_id(e),e.p,Blobs.half_size(e))
		if e.kind=="electric" and e.flash==Blobs.FLASH_TIME:
			emit("discharge",e.p)
			var hit := Geometry2D.get_closest_point_to_segment(pos,e.p,e.beam_end)
			var gap := (pos-hit).abs()
			if pos.distance_to(e.p)<=Blobs.ELECTRIC_RANGE and gap.x<=HALF.x and gap.y<=HALF.y and world.clear_path(e.p,pos):
				_hurt(1.,Vector2(e.axis.x*6.,5.),"Ti ha colpito la scarica del Blob Elettrico")
		if e.grace>0.:
			continue
		var diff: Vector2 = pos-e.p
		var reach := HALF+Blobs.half_size(e)
		if absf(diff.x)<reach.x and absf(diff.y)<reach.y and world.clear_path(e.p,pos):
			if not swimming and (boost>0 or (diff.y>0.58 and vel.y < -2)):
				destroy(e)
				vel.y = 10.8
				squash = -0.7
			else:
				if e.kind=="thief":
					continue
				if e.has("stage"):
					if e.stage=="pounce":
						Spider.retreat(e,pos)
						_hurt(Spider.DAMAGE,Vector2(-e.v.x,5.),"Ti ha morso il Ragno Nero")
					continue
				var damage := .25 if e.generation>0 else .5
				var source: String = "un piccolo di Corallo" if e.generation>0 else "il Blob "+Blobs.NAMES[e.kind]
				_hurt(damage,Vector2(8 if diff.x>=0 else -8,7),"Hai toccato "+source)
	blobs.update_fissures(self,dt)

func _hurt(damage: float, kick: Vector2, cause: String, lethal := false, sound := "hurt") -> void:
	if captor or (invulnerable>0. and not lethal) or hearts<=0.:
		return
	lose_hearts(damage,cause,sound)
	invulnerable = 1.8
	apply_knockback(kick)

func start_vine_kick(direction: float,hit_x: float,supported: bool) -> void:
	vine_kick_left = VINE_KICK_TIME
	vine_kick_end = hit_x+direction*2.15
	vine_kick_ground = supported

func _step_vine_kick(dt: float) -> void:
	# Quadratic ease-out from the current position, including jaw separation.
	var fraction := minf(1.,dt/vine_kick_left)
	var dx := (vine_kick_end-pos.x)*fraction*(2.-fraction)
	vine_kick_left = maxf(0.,vine_kick_left-dt)
	var target := pos+Vector2(dx,0.)
	var ground := target-Vector2(0,.06)
	if world.blocked(target,HALF) or (vine_kick_ground and not world.blocked(ground,HALF)):
		vine_kick_left = 0.
		vel.x = 0.
		return
	vel.x = dx/dt

func apply_knockback(kick: Vector2) -> void:
	vine_kick_left = 0.
	climbing = false
	grounded = false
	boost = 0.
	# Keep a hit from throwing the explorer into a nearby lava column.
	for h in hazards:
		if h.kind!=Hazard.LAVA or h.hidden:
			continue
		var dx: float = h.origin.x-pos.x
		if (dx*kick.x>0. and absf(dx)<Hazard.HALF_STREAM+HALF.x+absf(kick.x)*.5
			and pos.y<h.origin.y+HALF.y and pos.y>h.origin.y-h.floor_depth-HALF.y):
			kick.x = 0.
	vel = kick

# Continuous hazards share the damage feedback without applying a knockback.
func damage_blink() -> bool:
	return invulnerable>0. and time>=geode_escape_until and not gripping_agave and not captor and sin(31*time)>0.

func lose_hearts(damage: float, cause: String, sound := "hurt") -> void:
	geode_escape_until = 0.
	belt.cancel_recall(self)
	var previous := hearts
	hearts = maxf(0.,hearts-damage)
	if hearts==0:
		death_cause = cause
		last_hearts = previous
	emit("hurt",pos,previous)
	events.back()["sound"] = sound
