extends SceneTree

const Icons = preload("res://scripts/data/item_icon_catalog.gd")
const Rush = preload("res://arcade/rush.gd")
const OcraTutorial = preload("res://arcade/ocra_tutorial.gd")
const JSON_PATH := "res://design/generated/production-map.json"
const DOC_PATH := "res://docs/design/mappa-produzione.md"
var data := {"version": 2, "scope": "arcade"}

func _initialize() -> void:
	run.call_deferred()

func build() -> void:
	data.arcade = {
		"local_orbit_cost":0, "currency":"blue_diamond", "icon":Icons.path("blue_diamond").trim_prefix("res://"),
		"tutorial":{"planet":"Cenere","required_banked_blue":OcraTutorial.BLUE_GOAL,
			"spends_gems":false,"next_planet":"Ocra","can_return_after_departure":true,"required_on_first_visit_only":true},
		"goal":Rush.GOAL, "ocra_story_goal":Rush.Expedition.GOAL, "study_cost":Rush.STUDY_COST, "upgrade_prices":Rush.COSTS,
		"station":"Laboratorio di bordo", "tools":{}, "gem_economy":Rush.Gems.catalogue(),
		"ingredients":{"action_only":false,"bank_at_hatch":true,"items":Rush.INGREDIENTS,
			"spider_slime":{"planet":"Concordia","source":"silk_egg","action":"shoot_three_times","per_nest":1,"output_icon":Icons.path("spider_slime").trim_prefix("res://")},
			"spider_heart":{"planet":"Concordia","source":"mammafilo","action":"kill_feeding_spiderling","per_kill":1,"max_per_nest":5,"output_icon":Icons.path("spider_heart").trim_prefix("res://")},
			"bat_wing":{"planet":"Fulmen","source":"pippilettrico","action":"bomb","per_kill":1,"min":0,"max_per_colony":{"5":1,"10":2},"output_icon":Icons.path("bat_wing").trim_prefix("res://")},
			"iron_ash":{"planet":"Ferrum","source":"cirripede","min":1,"max":3,"output_icon":Icons.path("iron_ash").trim_prefix("res://")},
			"earth_shard":{"planet":"Vulcania","source":"lapilli_disgustosi","action":"guarded_pickup","count":1,"per_nest":1,"output_icon":Icons.path("earth_shard").trim_prefix("res://")},
			"ember_core":{"planet":"Vulcania","source":"scaldino","count":1,"output_icon":Icons.path("ember_core").trim_prefix("res://")},
			"lava_egg":{"planet":"Vulcania","source":"bombardino","count":1,"output_icon":Icons.path("lava_egg").trim_prefix("res://")},
			"sticky_tongue":{"planet":"Duna","source":"lingualunga","count":1,"output_icon":Icons.path("sticky_tongue").trim_prefix("res://")},
			"mother_gem":{"planet":"Duna","source":"gemmivoro","count":1,"output_icon":Icons.path("mother_gem").trim_prefix("res://")},
			"worm_tooth":{"planet":"Duna","source":"verme","count":1,"output_icon":Icons.path("worm_tooth").trim_prefix("res://")},
			"electric_scale":{"planet":"Fulmen","source":"corazzap","count":1,"output_icon":Icons.path("electric_scale").trim_prefix("res://")},
			"scream_drop":{"planet":"Ferrum","source":"rimbombo","count":1,"output_icon":Icons.path("scream_drop").trim_prefix("res://")},
			"fairy_wing_piece":{"planet":"Viridia","source":"soffialia","count":1,"output_icon":Icons.path("fairy_wing_piece").trim_prefix("res://")},
			"pod_shell":{"planet":"Viridia","source":"saltabaccello","count":2,"output_icon":Icons.path("pod_shell").trim_prefix("res://")},
			"overload":{"icon":Icons.path(Rush.MODE_ICONS[Rush.OVERLOAD]).trim_prefix("res://"),
				"source":"discharging_fungus","planet":Rush.ElectricFungi.HOME,"shared_magazine":true,"output":Rush.FUNGUS_PIECE,
				"count":Rush.ElectricFungi.YIELD_PER_CAP,"output_icon":Icons.path(Rush.FUNGUS_PIECE).trim_prefix("res://")}},
		"blob_coral":{"icon":Icons.path("blob_coral").trim_prefix("res://"),
			"split_depth":Rush.Blobs.SPLITS,"size":Rush.Blobs.SIZES,"speed":Rush.Blobs.SPEEDS,
			"grace_seconds":Rush.Blobs.SPLIT_GRACE,"max_gems_per_family":1},
		"blob_thief":{"icon":Icons.path("blob_thief").trim_prefix("res://"),
			"source":"editor","max_per_map":1,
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
		"robbie":{"prices":Rush.COSTS,"range_m":1.0,"delay_seconds":[2.5,1.75,1.0]},
		"belt":{"unlock":Rush.Belt.SLOT_COST,"upgrades":Rush.Belt.UPGRADE_COST,"slots":Rush.Belt.SIZE,"recipes":[],"max_recall":1,"recall_charges":Rush.Belt.MAX_CHARGES,
			"cloak_seconds":Rush.Belt.CLOAK_SECONDS,"recall_seconds":Rush.Belt.RECALL_SECONDS},
		"team_prices":Rush.TEAM_COSTS,"cargo_prices":Rush.CARGO_COSTS,"slots_max":Rush.CARGO_COSTS.size()+1,
		"permanent_addons":{"jetpack":{"planet":"Fulmen","on_contact":true,"bubble":false,"belt_slot":false,"prices":Rush.Belt.JETPACK_COSTS}},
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
			"Nox":{"filter":2,"companion":"sporello"},
			"Abisso":{"ray":2,"companion":"luccivola"},
		},
	}
	for tool in ["ray","bomb","vacuum"]:
		data.arcade.tools[tool] = {"name":Rush.TOOLS[tool],"icon":Icons.path(Rush.TOOL_ICONS[tool]).trim_prefix("res://")}
	var belt := Rush.Belt.new()
	for key in Rush.Belt.RECIPES:
		if Rush.Belt.permanent(key):
			continue
		var supply: Dictionary = Rush.Belt.RECIPES[key]
		var prices := Rush.Belt.upgrade_prices(key)
		var descriptions := []
		for level in range(1,prices.size()+2):
			descriptions.append(belt.description(key,level))
		data.arcade.belt.recipes.append({"name":supply.name,"source":"level","refill_cost":supply.cost,"quantity":1,"levels":descriptions,"prices":prices,
			"output":supply.icon,"icon":Icons.path(supply.icon).trim_prefix("res://"),"effect":supply.effect})
	for color in ["green","violet"]:
		data.arcade.gas_recipes.append({"tool":"gas_intake","input":"gas_bubble_"+color,
			"input_percent":Rush.FULL_VIAL,"cost":Rush.GAS_COST,"output":"gas_bomb_"+color,"quantity":1})

func markdown() -> String:
	var arcade := data.arcade as Dictionary
	var costs := PackedStringArray()
	for cost in arcade.upgrade_prices:
		costs.append(str(cost))
	var section: Array[String] = [
		"# Mappa di produzione di RocketMan", "",
		"## Spedizioni arcade", "",
		"All’inizio della spedizione l’astronauta esce dalla nave. I blob aspettano la prima azione. I blocchi metallici beige sotto la nave formano una piattaforma continua indistruttibile. Scava e costruisci scale ai lati della piattaforma. Solo Cenere ha una scala laterale per il tutorial.", "",
		"Nel tutorial su Cenere, Robbie guida la raccolta di %d diamanti blu fisici e il rientro a bordo. La ricarica rende disponibile la partenza per Ocra senza scalare i diamanti dal saldo. Il tutorial è obbligatorio solo alla prima visita. Al ritorno su Cenere puoi ripartire liberamente." % arcade.tutorial.required_banked_blue, "",
		"Su Cenere il jetpack è disattivato. Su Ocra si parte senza jetpack. Su Ocra si usano raggio di livello 1, granate normali e scale. Il raccogli gas è disattivato. La mappa contiene quattro gallerie asciutte, brecce da aprire con le granate e pozzi da risalire. L’obiettivo di Ocra richiede il deposito di %d diamanti blu. Puoi viaggiare anche con obiettivi incompleti sulle tratte alla portata della batteria. Decollare e riatterrare sullo stesso pianeta non consuma batteria. I progressi restano sul pianeta durante la sessione." % preload("res://arcade/ocra_expedition.gd").GOAL, "",
		"Le sacche facoltative di Ocra contengono vene di diamanti blu. Le nuove sacche ospitano Blob Rossi. La [mappa annotata](ocra-mappa-zone.png) identifica le zone da A a Q. Su Ocra la piattaforma della nave è continua e le scale si costruiscono ai lati. Su Cenere una scala laterale è già montata.", "",
		"Parte delle vene di Ocra è sepolta sotto terreno scavabile. Nelle zone J, K e O si trovano anche nove diamanti blu liberi.", "",
		"Cenere e Fulmen non ospitano compagni locali. Su Ocra nella storia Luccivola si unisce gratis al primo deposito della creatura. Viridia ospita Echofin, Ferrum ospita Mossback e Nox ospita Sporello. Solo le creature locali contano per il relativo obiettivo. La squadra ha tre posti. Il Radar segnala solo le specie già incontrate. Avvicinati con la visuale libera per registrare la scoperta nell’album permanente, consultabile a bordo in Ordine armi. Se Luccivola fugge, segui la scia luminosa.", "",
		"Su Ocra, Ferrum, Viridia, Fulmen e Nox i contatori registrano pezzi fisici. Apri Ordine armi a bordo per vedere valore e rarità di ciascuna gemma. Fuori dalla nave Esc apre solo la pausa e le impostazioni audio. Il saldo e i prezzi sono espressi in diamanti blu equivalenti. Il laboratorio accetta tutti i colori. I conteggi per colore e i progressi verso i %d diamanti blu restano invariati. Le creature depositate, lo studio delle specie e la squadra seguono la nave tra pianeti durante la partita. Le catture in bolla restano provvisorie fino al deposito." % arcade.goal, "",
		"Una granata normale colpisce anche il pilota entro il raggio di scavo più mezzo metro, con visuale libera prima dello scoppio. Il danno varia da un quarto di cuore a un cuore in base alla distanza. Il pilota perde il %d%% dei diamanti fisici in viaggio, almeno uno se presenti e fino a %d pezzi. Rimbalzano lontano dalla granata e si recuperano dopo %.1f secondi. Su Cenere il danno massimo è mezzo cuore e si perde al massimo un diamante." % [roundi(Rush.BOMB_SPILL_FRACTION*100.),Rush.BOMB_SPILL_LIMIT,Rush.BOMB_PICKUP_DELAY], "",
		"### Ingredienti raccoglibili", "",
		"**Pacchetti di figurine** · In editor scegli Pacchetti di figurine e posa da 1 a 4 figurine in una roccia scavabile senza vena. Un altro pennello cambia la quantità. Togli pacchetto libera la roccia. Il Radar equipaggiato dal livello 2 segnala fino a tre box vicini. Ogni box occupa una bolla di Robbie. Alla nave i box si aprono in sequenza. Le carte restano nella sessione. Ogni doppione aggiunge al saldo un diamante del colore della sua rarità, senza avanzare la missione. Valori provvisori. In `arcade/album/viridia_trial.tscn` il Radar parte già attivo.", "",
		"<img src=\"../../%s\" width=\"24\" alt=\"\"> **Ali di pipistrello** · Su Fulmen ogni Pippilettrico eliminato con una bomba lascia un’ala finché la colonia esaurisce la quantità impostata in editor. Da 0 a 1 per 5 individui, da 0 a 2 per 10. Più esplosioni condividono la stessa riserva. Le due colonie pubblicate hanno dieci individui e due ali ciascuna. La riserva si ripristina tornando dopo un atterraggio su un altro pianeta." % arcade.ingredients.bat_wing.output_icon, "",
		"<img src=\"../../%s\" width=\"24\" alt=\"\"> **Scheggia di madre terra** · A Vulcania i Lapilli disgustosi custodiscono una scheggia sotto lo sperone. Schiva la sortita e toccala con un posto libero per la bolla. Il magnete non la sposta. I Lapilli inferociti puntano alla bolla. Il raggio li disperde a gruppi, la bomba per 3 secondi. Due Schegge occupano un solo posto anche con più bolle disponibili. Ogni gruppo può riprendersi solo la propria Scheggia. Se il contatore scende da 2 a 1, l’altro gruppo continua a inseguirti. Al deposito spariscono soltanto gli stormi delle Schegge consegnate. [Sequenza illustrata](atlante-fauna.html#Vulcania-due-nidi). Gli altri ingredienti nascono dalle azioni del giocatore." % arcade.ingredients.earth_shard.output_icon,
		"<img src=\"../../%s\" width=\"24\" alt=\"\"> **Bava di ragno** · Tre colpi al bozzolo bianco di Concordia liberano un ingrediente da riportare in bolla, gas urticante e venti ragnetti." % arcade.ingredients.spider_slime.output_icon,
		"<img src=\"../../%s\" width=\"24\" alt=\"\"> **Cuore di mamma ragno** · Su Concordia, ogni piccolo abbattuto durante il pasto su Mammafilo lascia un cuore. Fino a cinque per nido, da riportare in bolla." % arcade.ingredients.spider_heart.output_icon,
		"Gli ingredienti si depositano al portello, in una bolla per tipo, separati dal saldo. Alla morte si perdono quelli in viaggio. Nel design ogni pericolo autoctono è esclusivo di un pianeta e può fornire un ingrediente per bombe speciali. Su Ocra sono previste le spine dello Sputaspine e la gemma del pungiglione dello Scorpiondino, ottenibile uccidendolo con una bomba a gas al posto della nube verde petrolio. Su Ferrum la bomba al gas X spegne il cirripede. Il gas resta da scegliere e nelle prove si usa il verde. Colpisci il guscio annerito con il raggio per ottenere da 1 a 3 unità di Cenere di ferro. Nella prova di Ferrum, la bocca di Rimbombo pulsa nella tana. Tre rumori ravvicinati accendono i tagli e innescano l’urlo. Dopo 3 secondi di silenzio i tagli si spengono uno alla volta a intervalli di 1,2 secondi. Rimbombo lascia una Goccia d’urlo solo se colpito nei 0,4 secondi di stordimento dopo l’urlo, quando tutte le venature sono spente. Su Viridia il Saltabaccello eliminato a guscio aperto lascia due gusci di baccello. Su Viridia la Soffialia lascia un Pezzo d’ala fatato. È previsto il Succo di liana affamata, da ottenere con un metodo di uccisione ancora da definire. Per l’Agave infame è previsto solo un diamante giallo, ancora da bilanciare. Le ricette miste sono ancora da definire. Nella [prova di Fulmen](fulmen.md#corazzap) Corazzap lascia una Scaglia dura elettrica. Il gas X resta da scegliere e solo nella prova dedicata funziona la bomba verde. Saldatore Pazzo e Miopia Blu non rilasciano ingredienti. Su Duna il [Verme antipatico](duna.md#verme-antipatico) lascia un Dente di verme antipatico alla morte. Il [Gemmivoro](duna.md#gemmivoro) lascia una Gemma madre bianca. Attendi che si dissipi la nube di acido prima di raccoglierla. Lingualunga lascia una Lingua appiccicosa fuxia da portare alla nave in bolla. Nella prova di Duna il gas verde provvisorio annerisce la [Spora di morte](duna.md#spora-di-morte) e converte ogni spora ancora attaccata in un diamante (50% blu, 25% rossi, 25% viola, con arrotondamento e sorteggio dei pareggi). Il gas definitivo resta da scegliere. Su Vulcania Scaldino lascia un Nucleo ardente da trasportare in bolla. Ogni Bombardino abbattuto lascia un Uovo di lava da portare alla nave in bolla. La raccolta dei funghi elettrici richiederà una bomba speciale da definire. La prima dovrà essere ottenibile senza frammenti di fungo elettrico. Sovraccarico è la soluzione provvisoria. Le bombe a gas di base restano disponibili senza ingredienti autoctoni.", "",
		"<img src=\"../../%s\" width=\"24\" alt=\"\"> **Sovraccarico** (6, caricatore condiviso con le bombe normali). Solo su %s, lancia durante la scarica. All’atterraggio ogni fungo colpito entro il raggio e senza ostacoli produce <img src=\"../../%s\" width=\"24\" alt=\"\"> **%d %s**." % [arcade.ingredients.overload.icon,arcade.ingredients.overload.planet,arcade.ingredients.overload.output_icon,arcade.ingredients.overload.count,arcade.ingredients.items[arcade.ingredients.overload.output].to_lower()], "",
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
		"Monta Crea blocchi sulla cintura. Su Cenere e nella spedizione iniziale di Ocra la costruzione è disattivata. Tieni premuto Maiusc e punta una cella libera e asciutta entro la portata del raggio. Il tratteggio azzurro indica dove puoi costruire. Usa il clic sinistro per posare un cubo alla volta. Sul controller usa LT e X. Lo scatto si attiva con Ctrl o RB.", "",
		"Ogni cubo costa %d diamante blu. Il laboratorio usa prima il valore degli altri colori. Il mirino mostra quanti blu restano disponibili. Puoi chiudere un foro o costruire una passerella. Distruggere il cubo non restituisce diamanti e non assegna punti. Il totale raccolto per la missione resta invariato." % arcade.blue_cube.blue_cost, "",
		"Il vortice indica un nucleo vuoto. Gli animali pacifici offrono abilità extra.", "",
		"<img src=\"../../%s\" width=\"24\" alt=\"\"> **Elettrico** · Entro %.1f metri carica un raggio." % [arcade.blob_electric.icon,arcade.blob_electric.range], "",
		"<img src=\"../../%s\" width=\"24\" alt=\"\"> **Tana** · La specie e il tempo di riposo variano secondo i pesi del pianeta. Puoi colpire il blob appena spunta. Impiega %.1f secondi a uscire, gonfiarsi e rimbalzare prima di attaccare. Puoi ostruire la tana con un cubo azzurro." % [arcade.blob_fissure.icon,arcade.blob_fissure.warning_seconds], "",
		"<img src=\"../../%s\" width=\"24\" alt=\"\"> **Corallo** · Al colpo si divide in due. Il sorteggio vale per la famiglia intera. Segui il piccolo che eredita la gemma. La libera quando viene sconfitto senza potersi dividere ancora. [Tipi di blob](ocra-blob.md)." % arcade.blob_coral.icon, "",
		"<img src=\"../../%s\" width=\"24\" alt=\"\"> **Blob Egg** · L’uovo si rompe a terra. Pepe corre su pareti e soffitti. Schiva il salto quando gli occhi rossi si illuminano. Il morso costa ¼ di cuore." % arcade.blob_egg.icon, "",
		"<img src=\"../../%s\" width=\"24\" alt=\"\"> **Blob Ladro** · Presente solo dove piazzato nell’editor, al massimo uno per mappa. Tre colpi ravvicinati liberano la bolla rubata. Recuperala con un posto libero per riportare alla nave la creatura, il gadget o il gas." % arcade.blob_thief.icon, "",
		"Premi E al portello per salire a bordo. Quando il portello si chiude, gli animali in bolla vengono depositati gratuitamente e si apre il laboratorio. Studiare una specie costa %d diamanti blu e rivela la sua abilità. Cambiare squadra è gratuito. Premi Esc o scegli Torna alla spedizione per uscire. Solo i compagni selezionati ti seguono e attivano i loro bonus." % arcade.study_cost, "",
		"Per entrare nel lago di Echofin su Viridia, scava la roccia compatta con il raggio di livello 2 oppure porta Luccivola alle radici sul lato opposto. Su Nox entrambe le cortine di spore si aprono con il filtro di livello 2 oppure con Sporello in squadra. Sporello protegge anche dalle nubi naturali. Acidi e attacchi dei blob restano pericolosi.", "",
		"Hai tre cuori divisi in quarti. Un piccolo di Corallo toglie ¼ di cuore, un adulto o uno sputo acido ½ cuore, una scarica elettrica un cuore. Catturare animali lascia invariata la salute.", "",
		"<img src=\"../../%s\" width=\"24\" alt=\"\"> **Cuore bonus** · Uno per mappa. Toccalo per recuperare fino a un cuore. A salute piena resta sul posto. Una volta consumato torna solo in una nuova spedizione." % arcade.heart_bonus.icon, "",
		"Il casco ha %d secondi di aria in acqua e acido. Robbie avvisa al %d%%. A zero perdi un cuore e poi un altro ogni tre secondi. Porta il casco sopra il pelo del liquido per ricaricare la riserva. Sotto le cascate puoi respirare." % [arcade.air_seconds, roundi(arcade.air_warning*100)], "",
		"Ogni impulso si ferma sulla prima parete. Tieni premuto per scavare uno strato alla volta. Il raggio base rompe la pietra in due impulsi. Ai livelli 2, 3 e 4 rompe anche la roccia compatta a strati grigio-azzurri in tre, due e un impulso rispettivamente. La breccia ramata con frammenti chiari richiede una bomba. I nuclei neri e lucidi sono indistruttibili.", "",
		"Gas e acido colorano la tuta e intasano il jetpack. Al 100% di contaminazione il consumo aumenta del 65% e la velocità di salita cala del 20%. Puoi lavarti sotto la cascata. La nave pulisce gratis la tuta a ogni rientro e ripristina la spinta e il consumo normali senza modificare i cuori.", "",
		"Il jetpack si ricarica ovunque quando non dà spinta, anche in aria, sulle scale e mentre nuoti. I tempi per livello sono %.1f / %.1f / %.1f / %.1f secondi. Echofin in squadra prolunga il volo e aumenta la velocità di ricarica del %d%%. A serbatoio vuoto tieni Spazio o A per ripartire alla prima tacca (%d%%). In acqua o acido la spinta riprende dopo l’emersione." % [arcade.jetpack_refill_seconds[0],arcade.jetpack_refill_seconds[1],arcade.jetpack_refill_seconds[2],arcade.jetpack_refill_seconds[3],roundi((arcade.echofin_rate-1.)*100.),roundi(100.*arcade.jetpack_restart_fraction)], "",
		"Premi L per prolungare gratis la scala dal fondo del pozzo asciutto. A ogni pressione aggiungi fino a %d, %d o %d blocchi. Il livello %d copre tutto il tratto. La scala laterale di Cenere resta protetta per il tutorial." % [arcade.ladder_blocks[0],arcade.ladder_blocks[1],arcade.ladder_blocks[2],arcade.full_shaft_level], "",
		"Clicca le icone o premi 1 per il raggio, 2 per la bomba normale, 3 per l’aspiratore, 4 per la bomba verde e 5 per la viola. B segue l’ordine scelto a bordo. Con il lanciabombe tieni premuto il clic sinistro, mira e rilascia per lanciare. Le bombe normali esplodono con Q, anche in volo. Il raggio di scavo parte da %.2f m e cresce di %.2f m per livello." % [arcade.bomb_radius_m,arcade.bomb_step_m], "",
		"Le bombe normali fanno sobbalzare gli oggetti vicini al rimbalzo. Allo scoppio la spinta arriva fino a %.1f m oltre il raggio di scavo. La roccia fa da riparo." % arcade.pressure_margin_m, "",
		"Con l’aspiratore tieni premuto il clic sinistro e segui la nube. Lo strumento riconosce il colore e riempie la bolla trasportata da Robbie senza consumare bombe. La portata passa da %.2f a %.2f, %.2f e %.2f metri." % arcade.intake_reach_m, "",
		"Il cono si amplia da %d° a %d°, %d° e %d°. Da vicino raccogli più in fretta. Puoi aspirare in sicurezza finché resti fuori dalla nube. Solo il contatto del corpo con il gas naturale sporca la tuta durante la raccolta. Il filtro riduce la contaminazione e Sporello protegge dalle nubi naturali." % arcade.intake_cone_deg, "",
		"Puoi completare una bolla con gas dello stesso colore anche a carico pieno. Al 100% rilascia e premi di nuovo per riempire un’altra bolla se hai posto. Il gas in eccesso resta nella nube. Alla nave i depositi dello stesso colore si sommano tra i viaggi. Il laboratorio conserva il gas avanzato dopo ogni conversione. Le bombe preparate esplodono all’atterraggio e liberano una nube per quattro secondi. L’aspiratore raccoglie solo gas naturale. Su Nox una nube viola addormenta il fungo a soffietto fino a tre secondi dopo la sua scomparsa. Le reazioni di creature, materiali e blob restano da scegliere.", "",
		"Ogni creatura appena raccolta, gadget, bolla di gas o tipo di ingrediente occupa un posto. La prima bolla è gratuita. A bordo seleziona le bolle in alto per sbloccare la seconda con %d diamanti blu equivalenti e la terza con %d. Puoi trasportare fino a %d carichi insieme. La squadra parte con un posto libero. Sblocca gli altri due dalla sezione Squadra per %d e %d diamanti blu equivalenti. I compagni volano liberi e non occupano bolle. Al portello confermi diamanti e bolle. Per vincere deposita tutti gli animali del sito e raggiungi %d diamanti blu cumulativi. Se muori riparti dalla nave e perdi le bolle e i diamanti in viaggio. Gli animali persi tornano alla tana. Il mondo e le ricerche restano." % [arcade.cargo_prices[0],arcade.cargo_prices[1],arcade.slots_max,arcade.team_prices[0],arcade.team_prices[1],arcade.goal], ""
	])
	for recipe: Dictionary in arcade.gas_recipes:
		var color := "verde" if recipe.input.ends_with("green") else "viola"
		section.append("- <img src=\"../../%s\" width=\"24\" alt=\"\"> 1 bolla di gas %s al %d%% + %d diamanti blu → <img src=\"../../%s\" width=\"24\" alt=\"\"> 1 bomba a gas %s" % [Icons.path(recipe.input).trim_prefix("res://"),color,recipe.input_percent,recipe.cost,Icons.path(recipe.output).trim_prefix("res://"),color])
	section.append_array(["", "### Gadgets", "",
		"Le tre posizioni sono separate dalle bolle. La prima è libera. Le altre costano %d e %d diamanti blu equivalenti. Seleziona una posizione per aprire il popup. Ogni livello può contenere zero o più gadget. Nell’editor si posizionano in Gadgets, al massimo uno per tipo per livello. Ogni gadget occupa una bolla fino al deposito alla nave. Solo i gadget consegnati appaiono nella lista di bordo. Il jetpack di Fulmen si trova nel bunker di acciaio a 47 m di profondità. È un add-on permanente. Si installa al contatto senza bolla o slot e rimane attivo fra pianeti nella sessione. Tieni premuto il salto in aria per volare. Se perdi la bolla alla morte, il gadget torna nel livello. Monta, Smonta e Sposta sono gratuiti e conservano livello e cariche. La sostituzione ripone il gadget precedente a bordo. La lista scorre con due dita, rotella, barra laterale o comandi direzionali. In missione usa Z, X, C oppure RT con X, Y o B." % [arcade.belt.unlock[1],arcade.belt.unlock[2]], "",
		"Il + verde apre la conferma del livello successivo. Il jetpack ha un terzo potenziamento da 15 diamanti blu equivalenti. I primi due potenziamenti costano %d e %d diamanti blu equivalenti e restano acquisiti tra pianeti durante la partita." % arcade.belt.upgrades,""])
	for item: Dictionary in arcade.belt.recipes:
		var refill := "Ricarica per %d diamanti blu."%item.refill_cost if item.refill_cost else "Riutilizzabile."
		section.append("- <img src=\"../../%s\" width=\"24\" alt=\"\"> **%s** · %s %s Livelli · %s" % [item.icon,item.name,refill,item.effect," → ".join(item.levels)])
	section.append_array(["", "Sparare o scattare interrompe il mimetismo. Il Teletrasporto nave ha tre cariche al primo deposito. Seleziona uno slot e scegli Monta. Riporlo o spostarlo conserva le cariche. Movimento e danni interrompono la preparazione senza consumare cariche. Al rientro il portello conferma il carico. A zero cariche seleziona Ricarica teletrasporto nel popup per acquistare una ricarica completa al prezzo indicato. Il pagamento in diamanti gialli è una proposta.", "",
		"### Potenziamenti", "", "Sulla plancia scegli il + di uno strumento. Robbie può richiamare un diamante sciolto entro un metro, a visuale libera. Dal livello 2 la pausa tra i richiami passa da 2,5 a 1,75 e poi a 1 secondo. I livelli costano 5, 10 e 15 diamanti blu equivalenti. La conferma mostra il beneficio e il costo in diamanti blu equivalenti. Creature permette di studiare e scegliere i compagni. Laboratorio ingredienti mostra la scorta depositata. Fabbrica bombe usa le boccette verdi e fucsia. La boccetta gialla è solo illustrativa.", ""])
	for key in arcade.tools:
		var tool: Dictionary = arcade.tools[key]
		var prices := PackedStringArray(arcade.cargo_prices.map(func(n): return str(n))) if key=="cargo" else costs
		section.append("- <img src=\"../../%s\" width=\"24\" height=\"24\" alt=\"\"> **%s** · %s" % [tool.icon,tool.name," → ".join(prices)])
	return "\n".join(section)+"\n"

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
	print("Mappa di produzione Arcade · ", "errore" if failed else ("verificata" if check else "generata"))
	quit(1 if failed else 0)
