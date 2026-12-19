extends SceneTree

const Components = preload("res://scripts/data/component_catalog.gd")
const Industry = preload("res://scripts/data/industry_catalog.gd")
const Buildings = preload("res://scripts/systems/outpost_buildings.gd")
const Cargo = preload("res://scripts/systems/field_cargo.gd")
const Site = preload("res://scripts/systems/dig_site.gd")
const Fluids = preload("res://scripts/data/fluid_catalog.gd")
const Modules = preload("res://scripts/data/ship_module_catalog.gd")
const Ship = preload("res://scripts/systems/ship_state.gd")
const Gear = preload("res://scripts/prototype/expedition_gear.gd")
const Icons = preload("res://scripts/data/item_icon_catalog.gd")
const WaterCircuit = preload("res://scripts/systems/water_circuit.gd")
const Network = preload("res://scripts/systems/utility_network.gd")
const Rush = preload("res://arcade/rush.gd")
const OcraTutorial = preload("res://arcade/ocra_tutorial.gd")
const JSON_PATH := "res://design/generated/production-map.json"
const DOC_PATH := "res://docs/design/mappa-produzione.md"
const GROUPS := {"refining": "Semilavorati", "production": "Componenti e consumabili", "assembly": "Montaggio delle strutture", "infrastructure": "Scale tubi e cavi", "utilities": "Acqua gas ed energia", "agriculture": "Coltivazione", "upgrade": "Potenziamenti", "repair": "Riparazioni", "service": "Servizi provvisori della nave"}
var data := {"version": 1, "scope": "current_playable_prototype", "nodes": {}, "recipes": [], "used_by": {}, "planned": []}

# Query actual payment methods on an isolated model, never on a running campaign.
class ServiceProbe extends "res://scripts/systems/ship_state.gd":
	var quoted: Dictionary = {}
	func _pay(cost: Dictionary) -> bool:
		quoted = cost.duplicate()
		return true

func _initialize() -> void:
	run.call_deferred()

func node(id: String, title: String, category: String) -> void:
	data.nodes[id] = {"name": title, "category": category, "icon": Icons.path(id).trim_prefix("res://")}

func recipe(id: String, title: String, group: String, station: String, inputs: Dictionary, outputs: Dictionary, seconds: float = 0, energy: Dictionary = {}, notes: String = "") -> void:
	var icon_id: String = outputs.keys()[0] if not outputs.is_empty() else (inputs.keys()[0] if not inputs.is_empty() else "")
	data.recipes.append({"id": id, "name": title, "group": group, "station": station, "status": "implemented", "icon": Icons.path(icon_id).trim_prefix("res://"), "inputs": inputs.duplicate(), "outputs": outputs.duplicate(), "seconds": seconds, "energy": energy.duplicate(), "notes": notes})

func build() -> void:
	# The arcade wallet is local to one expedition. Never expose its purchases
	# as production orders in the classic campaign.
	data.arcade = {
		"currency":"blue_diamond", "icon":Icons.path("blue_diamond").trim_prefix("res://"),
		"tutorial":{"planet":"Cenere","required_banked_blue":OcraTutorial.BLUE_GOAL,
			"spends_gems":false,"next_planet":"Ocra","can_return_after_departure":false},
		"goal":Rush.GOAL, "ocra_story_goal":Rush.Expedition.GOAL, "study_cost":Rush.STUDY_COST, "upgrade_prices":Rush.COSTS,
		"station":"Laboratorio di bordo", "tools":{}, "gem_economy":Rush.Gems.catalogue(),
		"ingredients":{"action_only":true,"bank_at_hatch":true,"items":Rush.INGREDIENTS,
			"overload":{"icon":Icons.path(Rush.MODE_ICONS[Rush.OVERLOAD]).trim_prefix("res://"),
				"source":"discharging_fungus","shared_magazine":true,"output":Rush.FUNGUS_PIECE,
				"count":Rush.ElectricFungi.YIELD_PER_CAP,"output_icon":Icons.path(Rush.FUNGUS_PIECE).trim_prefix("res://")}},
		"blob_coral":{"icon":Icons.path("blob_coral").trim_prefix("res://"),
			"split_depth":Rush.Blobs.SPLITS,"size":Rush.Blobs.SIZES,"speed":Rush.Blobs.SPEEDS,
			"grace_seconds":Rush.Blobs.SPLIT_GRACE,"max_gems_per_family":1},
		"blob_thief":{"icon":Icons.path("blob_thief").trim_prefix("res://"),
			"levels":Rush.Blobs.Thief.LEVELS,"range":Rush.Blobs.Thief.RANGE,
			"heal_delay":Rush.Blobs.Thief.HEAL_DELAY,"heal_time":Rush.Blobs.Thief.HEAL_TIME},
		"blob_egg":{"icon":Icons.path("blob_egg").trim_prefix("res://"),
			"egg":Icons.path("spider_egg").trim_prefix("res://"),
			"spider":Icons.path("spider_pepe").trim_prefix("res://"),
			"bite":Rush.Spider.DAMAGE,"warning":Rush.Spider.WARNING,"rest":Rush.Spider.REST},
		"blob_electric":{"icon":Icons.path("blob_electric").trim_prefix("res://"),
			"range":Rush.Blobs.ELECTRIC_RANGE,"windup":Rush.Blobs.WINDUP,"lock":Rush.Blobs.LOCK},
		"blob_fissure":{"icon":Icons.path("blob_fissure").trim_prefix("res://"),
			"profiles":Rush.Blobs.PROFILES,"warning_seconds":Rush.Blobs.FORM_SECONDS,
			"max_residents":1},
		"air_seconds":Rush.AIR_SECONDS, "air_warning":Rush.AIR_WARNING,
		"heart_bonus":{"icon":Icons.path("arcade_heart").trim_prefix("res://"),
			"per_expedition":1,"restore":Rush.HEART_HEAL,"cap":Rush.MAX_HEARTS},
		"belt":{"slots":Rush.Belt.SIZE,"recipes":[],"max_recall":1,
			"cloak_seconds":Rush.Belt.CLOAK_SECONDS,"recall_seconds":Rush.Belt.RECALL_SECONDS},
		"cargo_prices":Rush.CARGO_COSTS,"slots_max":Rush.CARGO_COSTS.size()+1,
		"jetpack_refill_seconds":Rush.JETPACK_REFILL,"echofin_rate":Rush.ECHOFIN_RATE,
		"jetpack_restart_fraction":Rush.RESTART_FUEL,
		"ladder_blocks":Rush.LADDER_LIMITS,"full_shaft_level":Rush.LADDER_LIMITS.size(),
		"bomb_radius_m":Rush.BUBBLE_RADIUS,"bomb_step_m":Rush.BOMB_STEP,
		"intake_reach_m":Rush.Intake.REACH,"intake_cone_deg":Rush.Intake.ARC,
		"intake_rate_percent_s":[Rush.Intake.EDGE_RATE,Rush.Intake.NEAR_RATE],
		"pressure_margin_m":Rush.PRESSURE_MARGIN,
		"gas_conversion_cost":Rush.GAS_COST,"gas_recipes":[],
		"gas_vial_capacity":Rush.FULL_VIAL,"gas_reflow_seconds":Rush.Burrow.GasPocket.MIX_SECONDS,
		"blue_cube":{"blue_cost":Rush.CUBE_COST,"range_m":Rush.ARC_RANGE,"refund":0,
			"icon":Icons.path("blue_cube").trim_prefix("res://")},
		"lake_access":{
			"Ocra":{"ray":2,"companion":"luccivola"},
			"Viridia":{"filter":2,"companion":"sporello"},
			"Nox":{"ray":2,"companion":"luccivola"},
		},
	}
	for tool in Rush.TOOLS:
		data.arcade.tools[tool] = {"name":Rush.TOOLS[tool],"icon":Icons.path(Rush.TOOL_ICONS[tool]).trim_prefix("res://")}
	for key in Rush.Belt.RECIPES:
		var supply: Dictionary = Rush.Belt.RECIPES[key]
		data.arcade.belt.recipes.append({"name":supply.name,"cost":supply.cost,"quantity":1,
			"output":supply.icon,"icon":Icons.path(supply.icon).trim_prefix("res://"),"effect":supply.effect})
	for color in ["green","violet"]:
		data.arcade.gas_recipes.append({"tool":"gas_intake","input":"gas_bubble_"+color,
			"input_percent":Rush.FULL_VIAL,"cost":Rush.GAS_COST,"output":"gas_bomb_"+color,"quantity":1})
	data.runtime_flags = {"natural_gas_pockets": Site.HazardLayout.gas_pockets_enabled, "gas_industry_supply": "natural_gas" if Site.HazardLayout.gas_pockets_enabled else "paused_without_natural_gas", "greenhouse_supply": "ship_or_lab_cable_unlimited_else_local_lab_or_converter"}
	data.greenhouse_cabling = {"ship_ports": Network.SHIP_ENERGY_PORTS.map(func(cell: Vector2i): return [cell.x, cell.y]), "distance_limit": false, "cost_per_cell": Industry.load_data().conduit_cost.energy.duplicate(), "lab_port": "bottom_left", "storage": "shared_ship_battery", "placement": "mouse_cardinal_drag", "aboveground": true}
	data.solar_generation = {
		"available_before_first_lab": true, "footprint_metres": [Buildings.SIZES.solar_panel.x, Buildings.SIZES.solar_panel.y],
		"placement": "outdoor_supported", "kwh_per_second_per_panel": Buildings.Solar.RATE,
		"cable": "automatic_free_unlimited_to_ship", "additive": true,
		"storage": "shared_ship_battery_capped", "night_cycle": false
	}
	var yields := {"1": 0, "2": 0, "3": 0}
	for roll in range(100):
		yields[str(Gear.yield_for_roll(roll))] += 1
	data.raw_extraction = {"pieces_percent": yields, "common_rock_cargo": false, "material": "same_as_mined_ore", "pickup": "physical_fragments_robbie_magnet"}
	data.raw_extraction.pure_blocks = {"mining_strength": Site.Geology.PURE_VEIN_COST, "ore_units": Site.Geology.PURE_VEIN_YIELD, "max_physical_bundles": 3, "finite": true}
	data.automatic_logistics = {
		"variant": "explorer", "production": "head_project_missing_components",
		"project_order": "strict_placement_fifo", "blocked_head": "pause_queue_show_concrete_reason",
		"cancel_head": "advance_queue", "queue": "fifo_per_station",
		"reuse_before_production": ["ready_stock", "already_paid_output_including_manual_orders"],
		"batch_rounding": "missing_quantity_up_to_existing_recipe_batches",
		"minimum_stock": false, "speculative_production": false,
		"computer": ["queue_status", "stock", "optional_manual_orders"],
		"component_sources": ["ship_workshop", "field_laboratory"],
		"delivery": "physical_worker", "construction": "worker_on_site", "controlled_robbie": "manual"
	}
	var site := Site.new()
	for kind: String in Site.COST:
		var id: String = site.resource_yield(kind)
		if not id.is_empty():
			node(id, Cargo.NAMES[id], "raw")
	for id: String in Fluids.KINDS:
		node(id, Fluids.KINDS[id].name, "reservoir")
	for id: String in Components.COMPONENT_IDS:
		node(id, Cargo.NAMES[id], "component")
	node("bomb", "Bomba", "consumable")
	node("ship_energy", "Energia nave [kWh]", "energy")
	node("local_energy", "Energia locale [kWh]", "energy")
	node("stored_water", "Acqua nel serbatoio", "utility")
	node("ladder", "Scala", "infrastructure")
	var industry := Industry.load_data()
	data.hydraulics = {"water_only": true, "water_tank_capacity": industry.water_tank_capacity, "greenhouse_capacity": industry.greenhouse_capacity, "ship_tank_capacity_each": 40, "ship_tanks": 2, "open_ends_spill": false, "greenhouse_power": data.runtime_flags.greenhouse_supply}
	for id: String in industry.smelting:
		var entry: Dictionary = industry.smelting[id]
		node(id, Cargo.NAMES[id], "semifinished")
		recipe("smelt_" + id, entry.name_it, "refining", "Fornace", entry.cost, {id: 1}, entry.seconds, {"local_energy": float(entry.power) * float(entry.seconds)}, "Fornace collegata a un convertitore gas tramite cavo; ritirare il prodotto.")
	for id: String in Components.RECIPE_IDS:
		var entry := Components.recipe(id)
		recipe("fabricate_" + id, entry.name_it, "production", "Laboratorio di bordo o da campo", entry.cost, {entry.output: entry.amount}, entry.seconds, {"ship_energy": entry.energy}, "Dopo il primo laboratorio da campo." if entry.advanced else ("Scorte bombe: massimo 4." if id == "bomb" else "Disponibile dal laboratorio iniziale della nave."))
	for id: String in Components.STRUCTURE_IDS:
		node(id, Buildings.NAMES[id], "structure")
		var size: Vector2i = Buildings.SIZES.get(id, Vector2i.ONE)
		var seconds := Buildings.build_seconds(id)
		var unlock := "Disponibile dall'inizio." if id in ["laboratory", "solar_panel"] else "Sbloccato dopo il primo laboratorio da campo."
		if id == "solar_panel":
			unlock += " Solo all'aperto su appoggio stabile; cavo automatico gratuito verso la nave, senza limite di distanza o laboratorio richiesto."
		recipe("assemble_" + id, Buildings.NAMES[id], "assembly", "Sul posto", Components.assembly_cost(id), {id: 1}, seconds, {"ship_energy": Buildings.power_draw({"id": id, "state": "building"}) * seconds}, "%d x %d m; componenti nel carico accessibile. %s" % [size.x, size.y, unlock])
		data.recipes.back().available_before_first_lab = id in ["laboratory", "solar_panel"]
		var repair_id := "repaired_" + id
		node(repair_id, "Ripristino: " + Buildings.NAMES[id], "state")
		recipe("repair_" + id, "Ripara " + Buildings.NAMES[id], "repair", "Installazione danneggiata", Buildings.repair_cost({"id": id}), {repair_id: 1}, 0, {}, "Costo: meta' del montaggio, arrotondata per eccesso per ciascun componente.")
	recipe("place_ladder", "Posa scala", "infrastructure", "Sul posto", {}, {"ladder": 1}, 0, {}, "Posa e rimozione immediate e gratuite; restano i vincoli geometrici.")
	for kind: String in ["water", "gas", "energy"]:
		var id := kind + "_conduit"
		node(id, {"water": "Tubo acqua", "gas": "Tubo gas", "energy": "Cavo energia"}[kind], "infrastructure")
		recipe("place_" + id, data.nodes[id].name, "infrastructure", "Sul posto", industry.conduit_cost[kind], {id: 1}, 0, {}, "Acqua: posa e rimozione gratuite, sullo sfondo senza collisioni; angoli e giunzioni automatici. Un'estremita' libera non versa acqua." if kind == "water" else "Costo per segmento di 1 m; posa immediata, non una lavorazione in laboratorio.")
	node("valve", "Valvola blu", "infrastructure")
	recipe("place_valve", "Monta valvola blu", "infrastructure", "Dentro una cella di roccia", {}, {"valve": 1}, 0, {}, "Gratuita dall'inizio, con acqua in una cella ortogonalmente adiacente. Roccia e acqua restano intatte; quattro facce collegabili, senza tool, perforazione o orientamento.")
	var conversion: Dictionary = industry.converter
	recipe("convert_gas", "Converti gas in energia locale", "utilities", "Convertitore gas", {"gas": 1}, {"local_energy": conversion.kwh_per_gas}, 1.0 / float(conversion.gas_per_second), {}, "Processo continuo: gas da una falda collegata con tubi; accumulo massimo %.0f kWh. Non ricarica automaticamente la nave." % conversion.capacity)
	recipe("generate_solar_energy", "Genera energia solare", "utilities", Buildings.NAMES.solar_panel, {}, {"ship_energy": float(data.solar_generation.kwh_per_second_per_panel) * 60.0}, 60.0, {}, "Produzione continua di ogni pannello attivo, abilitato e integro: 6 kWh/min (0.1 kWh/s), senza ciclo notte. I pannelli si sommano e caricano la batteria condivisa fino alla sua capienza; l'eccesso non si accumula. Cavo automatico gratuito verso la nave, senza limite di distanza; nessun componente cavo o consumo operativo aggiuntivo.")
	recipe("pump_water", "Recupera acqua", "utilities", "Pompa acqua", {"water": 1}, {"stored_water": 1}, 1.0 / WaterCircuit.PUMP_RATE, {"ship_energy": Buildings.power_draw({"id": "pump", "state": "active"}) / WaterCircuit.PUMP_RATE}, "Pompa 1 x 1 m montata su un tubo terminale o rettilineo, senza pavimento, angoli o giunzioni. Nessun limite di distanza dal laboratorio o dalla nave per posa, montaggio e funzionamento; richiede comunque un laboratorio operativo e consuma la batteria condivisa. On/off e direzione con clic destro. Buffer %.0f u, portata massima %.2f u/s e sollevamento %.0f m; consegna soltanto a contenitori, serbatoi nave o serre con spazio." % [WaterCircuit.capacity(), WaterCircuit.PUMP_RATE, WaterCircuit.MAX_LIFT])
	recipe("gravity_water", "Trasferisci acqua per gravita'", "utilities", "Valvola e contenitore collegati", {"water": 1}, {"stored_water": 1}, 1.0 / WaterCircuit.PASSIVE_RATE, {}, "Portata passiva massima %.2f u/s, mai sopra il livello della fonte. Solo acqua verso destinazioni finite: contenitore %.0f u, serra %.0f u, due serbatoi nave da 40 u. Estremita' libere e destinazioni piene non disperdono acqua." % [WaterCircuit.PASSIVE_RATE, industry.water_tank_capacity, industry.greenhouse_capacity])
	recipe("vent_gas", "Rimuovi gas pericoloso", "utilities", "Ventilatore gas", {"gas": 1}, {}, 1.0 / Buildings.FAN_RATE, {"ship_energy": Buildings.power_draw({"id": "fan", "state": "active"}) / Buildings.FAN_RATE}, "Rimuove il gas dall'ambiente: non produce carburante o energia.")
	for id: String in Industry.CROP_IDS:
		var crop: Dictionary = industry.crops[id]
		node(id, crop.name_it, "food")
		node("seed_" + id, "Semi di " + crop.name_it.to_lower(), "seed")
		recipe("grow_" + id, crop.name_it, "agriculture", "Serra", {"seed_" + id: 1, "stored_water": crop.water}, {id: crop["yield"], "seed_" + id: crop.seeds}, crop.seconds, {"ship_energy": float(crop.power) * float(crop.seconds)}, ("Nave: 3 semi di patata iniziali. " if id == "potato" else "Semi trovati nelle capsule dei pianeti. ") + "Acqua dal buffer locale di 4 u; crescita e pioggia soltanto con consumo reale. Cavo rosso continuo verso nave o laboratorio operativo, senza limite di distanza: addebito alla batteria condivisa. Restano il laboratorio locale automatico e il convertitore cablato come alternative, mai doppio addebito.")
	var ship := Ship.new()
	for module: Resource in Modules.all():
		for level in range(1, module.max_level):
			ship.modules[module.module_id] = level
			var id: String = "module_" + module.module_id + "_" + str(level + 1)
			node(id, module.display_name + " L" + str(level + 1), "upgrade")
			recipe("upgrade_" + id, "%s %d > %d" % [module.display_name, level, level + 1], "upgrade", "Officina della nave", ship.upgrade_cost(module.module_id), {id: 1}, 0, {}, module.description + (" Richiede il primo laboratorio da campo." if module.module_id in ["drill", "drone"] else ""))
	for level in range(1, Buildings.MAX_LAB_LEVEL):
		var id := "laboratory_level_" + str(level + 1)
		node(id, "Laboratorio L" + str(level + 1), "upgrade")
		recipe("upgrade_" + id, "Laboratorio %d > %d" % [level, level + 1], "upgrade", "Laboratorio di bordo o da campo", Buildings.upgrade_cost({"level": level}), {id: 1}, 0, {}, "Potenzia la singola postazione. Il laboratorio di bordo richiede prima il primo laboratorio da campo.")
	var service := ServiceProbe.new()
	service.hull = 0
	service.repair()
	node("hull_integrity", "Integrita' scafo", "state")
	recipe("repair_hull", "Ripara scafo", "repair", "Officina della nave", service.quoted, {"hull_integrity": service.hull}, 0, {}, "Il recupero e' limitato dall'integrita' massima.")
	service.fuel = 0
	service.refuel()
	node("ship_fuel", "Carburante nave", "utility")
	recipe("refuel_ship", "Rifornisci nave", "service", "Officina della nave", service.quoted, {"ship_fuel": service.fuel}, 0, {}, "Ricetta provvisoria del prototipo: il petrolio non viene ancora usato per il carburante.")
	service.energy = 0
	service.recharge()
	recipe("recharge_ship", "Ricarica batteria nave", "service", "Officina della nave", {}, {"ship_energy": service.energy}, 0, {}, "Ricarica di emergenza gratuita da +15 kWh, limitata dalla capienza della batteria. Resta disponibile accanto ai pannelli solari costruibili; non e' la loro produzione continua.")
	var gear := Gear.new()
	gear.repair_ship = true
	node("repaired_ship_workshop", "Officina di bordo riparata", "state")
	recipe("repair_ship_workshop", "Ripara officina di bordo", "repair", "Officina danneggiata", gear.repair_cost(), {"repaired_ship_workshop": 1})
	gear.free()
	data.planned = [
		{"id": "tool_fabrication", "name": "Fabbricazione dei singoli tool", "status": "planned", "note": "Ricette e costi da definire. Pulse, Scanner e Jetpack sono iniziali; Risonatore e Plasma si ottengono dal Banco strumenti."},
		{"id": "scanner_upgrades", "name": "Potenziamenti acquistabili dello scanner", "status": "planned", "note": "Proposta approvata: raggi 4/5/6/7 m e tracce solo sull'onda / 3 / 7 / 12 s. Acquisto e nuova curva non ancora implementati: oggi la persistenza e' 2 + 0.7 s per livello."},
		{"id": "oil_processing", "name": "Lavorazione del petrolio", "status": "planned", "note": "Petrolio e acido sono pericoli fisici, non ingredienti di ricette attuali. Nessun costo futuro inventato."},
		{"id": "onboard_encyclopedia", "name": "Enciclopedia del computer di bordo", "status": "planned", "note": "Usare gli stessi dati generati per cercare ingredienti, prodotti, stazioni, sblocchi e impieghi. La schermata nel gioco non esiste ancora."}
	]
	data.planned.append({"id": "fluid_mixing", "name": "Miscele e altri fluidi trasportati", "status": "planned", "note": "Il circuito attuale trasporta solo acqua. Miscele, reazioni e trasporto di gas, petrolio o acido nei serbatoi restano futuri; nessuna conversione implicita."})
	data.planned.append({"id": "construction_volumes", "name": "Pavimenti e volumi costruibili", "status": "planned", "note": "Possibilita' di creare appoggi e passaggi dopo scavi estesi; decisioni rinviate dal giocatore."})
	data.planned.append({"id": "additional_robbie", "name": "Fabbricazione di altri Robbie", "status": "planned", "note": "Futura squadra con incarichi e carichi separati. Il ciclo automatico attuale usa solo Robbie assistente dell'umano; costi, sblocchi e ricette degli ulteriori robot non sono ancora definiti."})
	data.planned.append({"id": "water_filters", "name": "Filtri per purificare l'acqua", "status": "planned", "note": "Fondamentali per le coltivazioni: le serre richiederanno acqua adatta all'irrigazione, non soltanto una quantita' disponibile; l'acqua contaminata dovra' essere filtrata. Modulo separato dalla pompa e collegato ai tubi prima dell'utilizzo o dello stoccaggio. Contaminanti, soglie di qualita', ricette, consumi e manutenzione da definire; nessuna purificazione attiva nel runtime attuale."})
	for entry: Dictionary in data.recipes:
		for id: String in entry.inputs.keys() + entry.energy.keys():
			if not data.used_by.has(id):
				data.used_by[id] = []
			if entry.id not in data.used_by[id]:
				data.used_by[id].append(entry.id)

func amount_text(stock: Dictionary) -> String:
	var parts: Array[String] = []
	for id: String in stock:
		parts.append("%s %s" % [number_text(float(stock[id])), data.nodes[id].name])
	return " + ".join(parts) if not parts.is_empty() else "Nessuno"

func number_text(value: float) -> String:
	return str(int(value)) if value == floor(value) else String.num(value, 3)

func markdown() -> String:
	var lines: Array[String] = ["# Mappa di produzione di RocketMan", "", "Questa e' la mappa del prototipo giocabile: cosa raccogliere, cosa trasformare e cosa costruire. Le proposte future sono separate dalle ricette realmente disponibili.", "", "Documento generato dai cataloghi e dalle funzioni di costo del gioco. Non modificare a mano le tabelle: aggiornare le fonti e rigenerare. [Dati strutturati per la futura guida delle ricette](../../design/generated/production-map.json).", "", "## La catena principale", "", "```text", "Materie prime -> Componenti -> Strutture, consumabili e potenziamenti", "        |             ^", "        +-> Semilavorati (facoltativi) --+", "```", "", "**Materie prime:** ferro, rame, diamanti, quarzo e cobalto. **Semilavorati intermedi:** lingotti di rame e vetro. I componenti strutturali ed elettronici sono i semilavorati versatili per il montaggio, impilabili (4 pezzi per unita' di carico). Terra e pietra comuni non entrano nel carico o nelle ricette.", "",
		"Il laboratorio di bordo e' gia' funzionante e parte senza scorte minerali. Dal 13 novembre nella modalita umano posare una sagoma e' un ordine completo: Robbie raccoglie e scarica alla nave, fa preparare i componenti mancanti del primo progetto, consegna e monta. Nella variante Robbie pilotabile ordini, ritiro e montaggio restano manuali. Il requisito di ordinare prima i semilavorati del 12 novembre e' superato per l'umano. Non si trasportano cubi di stanze gia' scelte. Le scale sono gratuite e immediate.", "", "## Il primo laboratorio", "",
		"I pannelli solari sono disponibili gia' prima del primo laboratorio da campo: occupano **2 x 1 m all'aperto**, su appoggio stabile, e costano **2 componenti strutturali + 1 elettronico**. Ogni pannello operativo produce continuamente **6 kWh/min (0.1 kWh/s)** senza ciclo notte. Un cavo automatico gratuito lo collega alla nave senza limite di distanza; non serve una rete industriale o un laboratorio. Le produzioni si sommano nella batteria condivisa, senza superarne la capienza. La ricarica gratuita di emergenza da **+15 kWh** rimane disponibile.", "",
		"Scava i depositi iniziali di **8 ferro + 3 rame + 1 cristallo**, prepara una stanza supportata di **4 x 3 m** e posa il progetto del laboratorio. Robbie scarica i minerali alla nave e fa preparare solo i componenti mancanti: da scorte vuote, **2 lotti strutturali + 1 elettronico**, ottenendo **4 strutturali + 2 elettronici**. Poi ritira i componenti pronti, li consegna e monta mentre continui a scavare. Non serve tornare al computer per ordinare. Nella variante Robbie pilotabile ordini, ritiri e monti manualmente i componenti.", "",
		"Dopo il primo laboratorio da campo si sbloccano luci, pompe, ventilatori, fornaci, convertitori, serre e contenitori acqua, oltre alle ricette avanzate dei due componenti. Il contenitore occupa 2 x 2 m, costa 2 componenti strutturali + 1 elettronico e conserva fino a 32 u senza consumo operativo. I consumi della rete si aggiungono all'energia specifica riportata nelle tabelle."]
	lines.append_array(["", "## Ordini e logistica automatica", "",
		"I progetti seguono una FIFO stretta nell'ordine originale di posa, anche dopo salvataggio/caricamento. Si preparano soltanto i componenti mancanti del primo: si contano prima scorte pronte e uscite gia pagate, comprese quelle di ordini manuali, poi si arrotonda il residuo ai lotti delle ricette esistenti. Nessuna scorta minima o produzione speculativa per progetti successivi. Se il primo e' bloccato, tutta la coda attende e mostra il motivo concreto, per esempio ferro mancante, botola chiusa, uscita piena o energia assente. Non si saltano progetti: sbloccare o annullare il primo fa avanzare la coda.", "",
		"Clic destro su un laboratorio apre il computer per controllare coda e scorte o anticipare facoltativamente ordini manuali: scegli ricetta e lotti, controlla ingredienti hai/servono, durata ed energia, poi ordina. Gli ordini riservano subito ingredienti ed energia una sola volta e vengono lavorati in sequenza per postazione; laboratori distinti procedono indipendentemente. Questa coda di produzione e' distinta dalla FIFO dei progetti. La coda pagata resta nei salvataggi e si ferma senza energia o con uscita piena, senza perdere materiali.", "",
		"Nella modalita umano Robbie raccoglie i frammenti e torna fisicamente alla nave quando il carico e' pieno o la raccolta si interrompe brevemente. Ritira i componenti pronti dalla nave o dai laboratori sotterranei, consegna al primo cantiere e resta sul posto durante il montaggio, prima di passare al successivo. Non occorrono ordini di scarico o prelievo. Ricette, costi, tempi, energia, capienze e accesso fisico restano vincolanti. Nella variante Robbie pilotabile ordini, trasporto e montaggio restano manuali.", "", "## Raccolta dalla roccia", "", "I depositi dispersi producono pezzi dello stesso minerale: **1 pezzo nel %d%%**, **2 pezzi nel %d%%**, **3 pezzi nel %d%%** dei casi. I nuovi filoni puri sono regioni irregolari solide e finite: ogni blocco richiede **10 punti di scavo** e rende **12 unita**, rappresentate da un massimo di tre frammenti fisici. La raccolta parziale conserva la quantita restante al suolo e nei salvataggi. Terra e pietra non producono carico." % [data.raw_extraction.pieces_percent["1"], data.raw_extraction.pieces_percent["2"], data.raw_extraction.pieces_percent["3"]], "", "Su Ocra rame e ferro si trovano subito a sinistra della scala della nave; tre blocchi di cristallo sono presenti poco oltre sullo stesso percorso, oltre ai diamanti a destra. Non serve attraversare una falda o raggiungere il sottosuolo profondo per il primo laboratorio. Questi depositi iniziali restano piu' teneri dei filoni puri."])
	for group: String in GROUPS:
		if group == "refining" and not Site.HazardLayout.gas_pockets_enabled:
			lines.append_array(["", "**Playtest: sacche di gas sospese.** Nei nuovi mondi non c'e' gas naturale, quindi convertitori e fornaci attendono alimentazione. Le serre usano invece la batteria nave tramite il laboratorio operativo locale, con addebito reale; il convertitore collegato resta una fonte alternativa. Le pompe usano la rete del laboratorio; valvole blu e tubi acqua sono gratuiti e non consumano energia."])
		lines.append_array(["", "## " + GROUPS[group], "", "| Icona | Operazione | Dove | Ingredienti | Risultato | Tempo base | Energia | Condizioni |", "| --- | --- | --- | --- | --- | --- | --- | --- |"])
		for entry: Dictionary in data.recipes:
			if entry.group != group:
				continue
			lines.append("| <img src=\"../../%s\" width=\"24\" height=\"24\" alt=\"\"> | %s | %s | %s | %s | %s s | %s | %s |" % [entry.icon, entry.name, entry.station, amount_text(entry.inputs), amount_text(entry.outputs), number_text(float(entry.seconds)), amount_text(entry.energy), entry.notes])
	lines.append_array(["", "## A cosa serve ogni materiale", "", "Indice inverso: le tabelle sopra contengono i costi; questo elenco indica dove viene utilizzata ogni risorsa.", ""])
	for id: String in data.used_by:
		var uses: Array[String] = []
		for recipe_id: String in data.used_by[id]:
			var entry: Dictionary = data.recipes.filter(func(item): return item.id == recipe_id)[0]
			uses.append(entry.name)
		lines.append("- <img src=\"../../%s\" width=\"24\" height=\"24\" alt=\"\"> **%s:** %s." % [data.nodes[id].icon, data.nodes[id].name, "; ".join(uses)])
	lines.append_array(["", "## Vincoli importanti", "",
		"- Il tempo dei lotti e' riferito a un laboratorio L1; i livelli superiori accelerano la produzione. Ingredienti ed energia del lotto si pagano all'avvio; output e avanzamento non si perdono chiudendo il menu.",
		"- Il montaggio consuma i componenti reali consegnati sul posto. Il totale informativo del deposito non e' un pagamento a distanza. Robbie deve raggiungere fisicamente il cantiere e rimanere presente durante il proprio lavoro; sicurezza ed energia restano obbligatorie. Le strutture richiedono pavimento, tranne le pompe montate su tubi.",
		"- La fornace usa energia locale del convertitore, non direttamente la batteria della nave. La serra puo' collegarsi con cavi rossi alla nave o a un laboratorio operativo, senza limite di lunghezza. Le due prese nave sono sotto le valvole blu; la presa laboratorio/serra e' in basso a sinistra. Ogni metro di cavo costa 1 elettronico. Restano alimentazione locale automatica e convertitore cablato: si addebita una sola fonte effettiva. Il buffer della serra contiene fino a 4 u; pioggia e crescita richiedono acqua realmente consumata.",
		"- Tubi e cavi costruiti restano visibili in penombra, senza illuminare rocce e minerali. I tubi acqua hanno un bordo piu' spesso; il movimento interno indica soltanto trasferimenti effettivi, non il solo rotore acceso della pompa.",
		"- I contenitori conservano fino a 32 u e non richiedono energia operativa. I due serbatoi acqua della nave hanno porte blu permanenti, capienza di 40 u ciascuno e conservano l'acqua durante viaggi e salvataggi. Togliere un tubo interrompe il flusso senza perdere acqua; non esistono scarichi liberi.",
		"- Il laboratorio e i dispositivi alimentati dalla nave continuano a consumare durante l'uso: l'energia di montaggio non e' il loro intero costo di vita.",
		"- I pannelli solari generano energia soltanto dopo il montaggio, se attivi, abilitati e integri. Non sono macchine del convertitore gas: alimentano direttamente la batteria nave, con produzione additiva e accumulo limitato alla capienza. Il loro cavo automatico e' gratuito, senza limite di distanza; i cavi industriali posati a mano mantengono il costo per segmento.",
		"- Le riparazioni elencate sono riparazioni di installazioni/scafo. La manutenzione di tuta e Robbie e il riposo non sono nuove ricette di costruzione.", "", "## Da progettare o completare", ""])
	for entry: Dictionary in data.planned:
		lines.append("- **%s:** %s" % [entry.name, entry.note])
	lines.append_array(["", "## Come tenere aggiornata la mappa", "", "```powershell", "godot --headless --path . -s res://tools/design/build-production-map.gd", "godot --headless --path . -s res://tools/design/build-production-map.gd -- --check", "```", "", "Il comando genera questo documento e il JSON della mappa. `--check` fallisce se uno dei due e' assente o non aggiornato. Le fonti sono `prototype_components.json`, `prototype_industry.json`, i cataloghi dei moduli e i metodi di costo di strutture, nave, condotti e riparazioni. Le proposte e le note editoriali si aggiornano nel generatore.", "", "**Computer di bordo, prossimo passo:** ricerca per nome; viste 'come si produce' e 'a cosa serve'; catena degli ingredienti; stazioni richieste; materiali posseduti/mancanti. Il documento di sviluppo mostra tutto, ma la futura vista del giocatore dovra' distinguere ricette note, sbloccate e ancora da scoprire.", ""])
	var arcade := data.arcade as Dictionary
	var costs := PackedStringArray()
	for cost in arcade.upgrade_prices:
		costs.append(str(cost))
	var section: Array[String] = [
		"## Spedizioni arcade", "",
		"All’inizio della spedizione l’astronauta esce dalla nave. I blob aspettano la prima azione. I blocchi metallici beige sotto la nave formano una piattaforma continua indistruttibile. Scava e costruisci scale ai lati della piattaforma. Solo Cenere ha una scala laterale per il tutorial.", "",
		"Nel tutorial su Cenere, Robbie guida la raccolta di %d diamanti blu fisici e il rientro a bordo. La ricarica rende disponibile la partenza per Ocra senza scalare i diamanti dal saldo. Dopo il decollo Cenere non è più visitabile nella spedizione." % arcade.tutorial.required_banked_blue, "",
		"Su Cenere e nella spedizione di storia su Ocra jetpack e scatto sono disattivati. Su Ocra si usano raggio di livello 1, granate normali e scale. Il raccogli gas è disattivato. La mappa contiene quattro gallerie asciutte, brecce da aprire con le granate e pozzi da risalire. La ricarica richiede %d diamanti blu." % preload("res://arcade/ocra_expedition.gd").GOAL, "",
		"Le sacche facoltative di Ocra contengono vene di diamanti blu. Le nuove sacche ospitano Blob Rossi. La [mappa annotata](ocra-mappa-zone.png) identifica le zone da A a Q. Su Ocra la piattaforma della nave è continua e le scale si costruiscono ai lati. Su Cenere una scala laterale è già montata.", "",
		"Parte delle vene di Ocra è sepolta sotto terreno scavabile. Nelle zone J, K e O si trovano anche nove diamanti blu liberi.", "",
		"Ogni mappa di spedizione libera nasconde tre animali. Il Biosonar segnala solo le specie già incontrate. Avvicinati con la visuale libera per registrare la scoperta nell’album permanente, consultabile in pausa. Se Luccivola fugge, segui la scia luminosa.", "",
		"Su Ocra, Viridia e Nox i contatori registrano pezzi fisici. Premi Esc per vedere valore e rarità di ciascuna gemma. Il saldo e i prezzi sono espressi in diamanti blu equivalenti. Il laboratorio accetta tutti i colori. I conteggi per colore e i progressi verso i %d diamanti blu restano invariati. Saldo, ricerche e potenziamenti valgono per la spedizione corrente." % arcade.goal, "",
		"Una granata normale colpisce anche il pilota entro il raggio di scavo più mezzo metro, con visuale libera prima dello scoppio. Il danno varia da un quarto di cuore a un cuore in base alla distanza. Il pilota perde il %d%% dei diamanti fisici in viaggio, almeno uno se presenti e fino a %d pezzi. Rimbalzano lontano dalla granata e si recuperano dopo %.1f secondi. Su Cenere il danno massimo è mezzo cuore e si perde al massimo un diamante." % [roundi(Rush.BOMB_SPILL_FRACTION*100.),Rush.BOMB_SPILL_LIMIT,Rush.BOMB_PICKUP_DELAY], "",
		"### Ingredienti raccoglibili", "",
		"Nascono solo da azioni del giocatore. Nessun ingrediente è già presente sulla mappa. Si raccolgono come i diamanti e si depositano al portello, separati dal saldo e dalle bolle. Alla morte si perdono quelli in viaggio. Le ricette che li consumano restano da definire.", "",
		"<img src=\"../../%s\" width=\"24\" alt=\"\"> **Sovraccarico** (6, caricatore condiviso con le bombe normali). Lancia durante la scarica. All’atterraggio ogni fungo colpito entro il raggio e senza ostacoli produce <img src=\"../../%s\" width=\"24\" alt=\"\"> **%d %s**." % [arcade.ingredients.overload.icon,arcade.ingredients.overload.output_icon,arcade.ingredients.overload.count,arcade.ingredients.items[arcade.ingredients.overload.output].to_lower()], "",
		"### Diamanti dei blob", "",
		"Ogni famiglia di blob ha il %d%% di probabilità di portare una gemma, anche alla rinascita. Il colore del premio è indipendente dalla specie. Il pianeta determina i pesi del colore. La seguente tabella mostra la distribuzione di Ocra, incluse le nascite senza premio." % roundi(arcade.gem_economy.gem_chance*100.), "",
		"| Diamante | Rarità | Valore in blu | Peso su %d | Probabilità per nascita | Vene ogni 100 celle idonee | Gemme per vena |" % arcade.gem_economy.weight_sum,
		"| --- | --- | ---: | ---: | ---: | ---: | ---: |"]
	for gem: Dictionary in arcade.gem_economy.tiers:
		section.append("| %s | %s | %d | %d | %s%% | %s | %s |" % [gem.name,gem.rarity,gem.value,gem.weight,
			("%.2f"%(gem.chance*100.)).replace(".",","),gem.get("veins_per_100","—"),gem.get("pieces","—")])
	section.append_array(["", "Distribuzione per pianeta quando il Blob contiene un diamante. I pianeti futuri sono parametrizzati in anticipo.", "",
		"| Pianeta | Blu | Verde | Rosso | Viola | Giallo |", "| --- | ---: | ---: | ---: | ---: | ---: |"])
	for planet in arcade.gem_economy.planet_weights:
		var weights: Array = arcade.gem_economy.planet_weights[planet]
		section.append("| %s | %d%% | %d%% | %d%% | %d%% | %d%% |" % ([planet]+weights))
	section.append_array(["",
		"Ogni colore estraibile rende in media %d diamanti blu ogni 100 celle ordinarie del sottosuolo. Le quote si arrotondano sul totale del pianeta e includono le vene iniziali. Le gemme libere sono %d nella prima galleria e %d per ogni scia. [Simula la resa delle spedizioni](arcade.html#gemme)." % [arcade.gem_economy.value_per_100_per_ore,arcade.gem_economy.starter,arcade.gem_economy.trail], "",
		"Tieni premuto Maiusc e punta una cella libera e asciutta entro la portata del raggio. Il tratteggio azzurro indica dove puoi costruire. Usa il clic sinistro per posare un cubo alla volta. Sul controller usa LT e X. Lo scatto si attiva con Ctrl o RB.", "",
		"Ogni cubo costa %d diamante blu. Il laboratorio usa prima il valore degli altri colori. Il mirino mostra quanti blu restano disponibili. Puoi chiudere un foro o costruire una passerella. Distruggere il cubo non restituisce diamanti e non assegna punti. Il totale raccolto per la missione resta invariato." % arcade.blue_cube.blue_cost, "",
		"Il vortice indica un nucleo vuoto. Gli animali pacifici offrono abilità extra.", "",
		"<img src=\"../../%s\" width=\"24\" alt=\"\"> **Elettrico** · Entro %.1f metri carica un raggio." % [arcade.blob_electric.icon,arcade.blob_electric.range], "",
		"<img src=\"../../%s\" width=\"24\" alt=\"\"> **Tana** · La specie e il tempo di riposo variano secondo i pesi del pianeta. Puoi colpire il blob appena spunta. Impiega %.1f secondi a uscire, gonfiarsi e rimbalzare prima di attaccare. Puoi ostruire la tana con un cubo azzurro." % [arcade.blob_fissure.icon,arcade.blob_fissure.warning_seconds], "",
		"<img src=\"../../%s\" width=\"24\" alt=\"\"> **Corallo** · Al colpo si divide in due. Il sorteggio vale per la famiglia intera. Segui il piccolo che eredita la gemma. La libera quando viene sconfitto senza potersi dividere ancora. [Tipi di blob](ocra-blob.md)." % arcade.blob_coral.icon, "",
		"<img src=\"../../%s\" width=\"24\" alt=\"\"> **Blob Egg** · L’uovo si rompe a terra. Pepe corre su pareti e soffitti. Schiva il salto quando gli occhi rossi si illuminano. Il morso costa ¼ di cuore." % arcade.blob_egg.icon, "",
		"<img src=\"../../%s\" width=\"24\" alt=\"\"> **Blob Ladro** · Tre colpi ravvicinati liberano la bolla rubata. Recuperala con un posto libero per conservare la creatura o il gas." % arcade.blob_thief.icon, "",
		"Premi E al portello per salire a bordo. Quando il portello si chiude, gli animali in bolla vengono depositati gratuitamente e si apre il laboratorio. Studiare una specie costa %d diamanti blu e rivela la sua abilità. Cambiare squadra è gratuito. Premi Esc o scegli Torna alla spedizione per uscire. Solo i compagni selezionati ti seguono e attivano i loro bonus." % arcade.study_cost, "",
		"Per entrare nel lago di Echofin su Ocra e Nox, scava la roccia compatta con il raggio di livello 2 oppure porta Luccivola alle radici sul lato opposto. Su Viridia entrambe le cortine di spore si aprono con il filtro di livello 2 oppure con Sporello in squadra. Sporello protegge anche dalle nubi naturali. Acidi e attacchi dei blob restano pericolosi.", "",
		"Hai tre cuori divisi in quarti. Un piccolo di Corallo toglie ¼ di cuore, un adulto o uno sputo acido ½ cuore, una scarica elettrica un cuore. Catturare animali lascia invariata la salute.", "",
		"<img src=\"../../%s\" width=\"24\" alt=\"\"> **Cuore bonus** · Uno per mappa. Toccalo per recuperare fino a un cuore. A salute piena resta sul posto. Una volta consumato torna solo in una nuova spedizione." % arcade.heart_bonus.icon, "",
		"Il casco ha %d secondi di aria in acqua e acido. Robbie avvisa al %d%%. A zero perdi un cuore e poi un altro ogni tre secondi. Porta il casco sopra il pelo del liquido per ricaricare la riserva. Sotto le cascate puoi respirare." % [arcade.air_seconds, roundi(arcade.air_warning*100)], "",
		"Ogni impulso si ferma sulla prima parete. Tieni premuto per scavare uno strato alla volta. Il raggio base rompe la pietra in due impulsi. Ai livelli 2, 3 e 4 rompe anche la roccia compatta a strati grigio-azzurri in tre, due e un impulso rispettivamente. La breccia ramata con frammenti chiari richiede una bomba. I nuclei neri e lucidi sono indistruttibili.", "",
		"Gas e acido colorano la tuta e intasano il jetpack. Al 100% di contaminazione il consumo aumenta del 65% e la velocità di salita cala del 20%. Puoi lavarti sotto la cascata. La nave pulisce gratis la tuta a ogni rientro e ripristina la spinta e il consumo normali senza modificare i cuori.", "",
		"Il jetpack si ricarica ovunque quando non dà spinta, anche in aria, sulle scale e mentre nuoti. I tempi per livello sono %.1f / %.1f / %.1f / %.1f secondi. Echofin in squadra prolunga il volo e aumenta la velocità di ricarica del %d%%. A serbatoio vuoto tieni Spazio o A per ripartire alla prima tacca (%d%%). In acqua o acido la spinta riprende dopo l’emersione." % [arcade.jetpack_refill_seconds[0],arcade.jetpack_refill_seconds[1],arcade.jetpack_refill_seconds[2],arcade.jetpack_refill_seconds[3],roundi((arcade.echofin_rate-1.)*100.),roundi(100.*arcade.jetpack_restart_fraction)], "",
		"Premi L per prolungare gratis la scala dal fondo del pozzo asciutto. A ogni pressione aggiungi fino a %d, %d o %d blocchi. Il livello %d copre tutto il tratto. La scala laterale di Cenere resta protetta per il tutorial." % [arcade.ladder_blocks[0],arcade.ladder_blocks[1],arcade.ladder_blocks[2],arcade.full_shaft_level], "",
		"Clicca le icone o premi 1 per il raggio, 2 per la bomba normale, 3 per l’aspiratore, 4 per la bomba verde e 5 per la viola. B segue l’ordine scelto a bordo. Con il lanciabombe tieni premuto il clic sinistro, mira e rilascia per lanciare. Le bombe normali esplodono con Q, anche in volo. Il raggio di scavo parte da %.2f m e cresce di %.2f m per livello." % [arcade.bomb_radius_m,arcade.bomb_step_m], "",
		"Le bombe normali fanno sobbalzare gli oggetti vicini al rimbalzo. Allo scoppio la spinta arriva fino a %.1f m oltre il raggio di scavo. La roccia fa da riparo." % arcade.pressure_margin_m, "",
		"Con l’aspiratore tieni premuto il clic sinistro e segui la nube. Lo strumento riconosce il colore e riempie la bolla sulla tuta senza consumare bombe. La portata passa da %.2f a %.2f, %.2f e %.2f metri." % arcade.intake_reach_m, "",
		"Il cono si amplia da %d° a %d°, %d° e %d°. Da vicino raccogli più in fretta. Puoi aspirare in sicurezza finché resti fuori dalla nube. Solo il contatto del corpo con il gas naturale sporca la tuta durante la raccolta. Il filtro riduce la contaminazione e Sporello protegge dalle nubi naturali." % arcade.intake_cone_deg, "",
		"Puoi completare una bolla con gas dello stesso colore anche a carico pieno. Al 100% rilascia e premi di nuovo per riempire un’altra bolla se hai posto. Il gas in eccesso resta nella nube. Alla nave i depositi dello stesso colore si sommano tra i viaggi. Il laboratorio conserva il gas avanzato dopo ogni conversione. Le bombe preparate esplodono all’atterraggio e liberano una nube per quattro secondi. L’aspiratore raccoglie solo gas naturale. Su Viridia una nube viola addormenta il fungo a soffietto fino a tre secondi dopo la sua scomparsa. Le reazioni di creature, materiali e blob restano da scegliere.", "",
		"Una bolla di gas o un animale nuovo occupa un posto. Il carico passa da 1 a %d posti. Al portello confermi diamanti e bolle. Per vincere deposita tutti e tre gli animali e raggiungi %d diamanti blu cumulativi. Se muori riparti dalla nave e perdi le bolle e i diamanti in viaggio. Gli animali persi tornano alla tana. Il mondo e le ricerche restano." % [arcade.slots_max,arcade.goal], ""
	])
	for recipe: Dictionary in arcade.gas_recipes:
		var color := "verde" if recipe.input.ends_with("green") else "viola"
		section.append("- <img src=\"../../%s\" width=\"24\" alt=\"\"> 1 bolla di gas %s al %d%% + %d diamanti blu → <img src=\"../../%s\" width=\"24\" alt=\"\"> 1 bomba a gas %s" % [Icons.path(recipe.input).trim_prefix("res://"),color,recipe.input_percent,recipe.cost,Icons.path(recipe.output).trim_prefix("res://"),color])
	section.append_array(["", "### Cintura", "",
		"Nel laboratorio scegli Cintura. Ogni consumabile occupa il primo dei %d posti liberi, separati dalle bolle. Puoi riporre un oggetto a bordo e riprenderlo gratis. In missione usa Z, X, C oppure clicca le icone sotto le armi. Sul controller tieni premuto RT e premi X, Y o B. Conservi gli oggetti inutilizzati se muori." % arcade.belt.slots,""])
	for item: Dictionary in arcade.belt.recipes:
		section.append("- <img src=\"../../%s\" width=\"24\" alt=\"\"> **%s** · %d diamanti blu. %s" % [item.icon,item.name,item.cost,item.effect])
	section.append_array(["", "Sparare o scattare interrompe il mimetismo. Puoi agganciare un solo Richiamo. Movimento e danni interrompono la preparazione senza consumarlo. Al rientro è il portello a confermare il carico.", "",
		"### Potenziamenti", "", "Prezzi di prova dei potenziamenti al laboratorio di bordo, in diamanti blu per livello.", ""])
	for key in arcade.tools:
		var tool: Dictionary = arcade.tools[key]
		var prices := PackedStringArray(arcade.cargo_prices.map(func(n): return str(n))) if key=="cargo" else costs
		section.append("- <img src=\"../../%s\" width=\"24\" height=\"24\" alt=\"\"> **%s** · %s" % [tool.icon,tool.name," → ".join(prices)])
	section.append_array(["", "## Campagna classica", ""])
	lines = lines.slice(0,6)+section+lines.slice(6)
	return "\n".join(lines)

func run() -> void:
	build()
	var outputs := {JSON_PATH: JSON.stringify(data, "\t", true) + "\n", DOC_PATH: markdown()}
	var check := "--check" in OS.get_cmdline_user_args()
	var failed := false
	for path: String in outputs:
		if check:
			if not FileAccess.file_exists(path) or FileAccess.get_file_as_string(path) != outputs[path]:
				push_error("Mappa di produzione non aggiornata: " + path)
				failed = true
		else:
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
			var file := FileAccess.open(path, FileAccess.WRITE)
			if file == null:
				failed = true
			else:
				file.store_string(outputs[path])
	print("Production map: %d recipes, %d nodes; %s" % [data.recipes.size(), data.nodes.size(), "FAILED" if failed else ("up to date" if check else "generated")])
	quit(1 if failed else 0)
