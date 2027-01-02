# RocketMan Specifica di contenuti e sistemi

**Generazione audio.** Per i nuovi effetti sonori usare [Stable Audio 3.0 · Small SFX](https://huggingface.co/spaces/stabilityai/stable-audio-3). Per la musica usare [ACE-Step 1.5](https://huggingface.co/spaces/ACE-Music/Ace-Step-v1.5).

[Guida tecnica alle tane dei Blob sui nuovi pianeti](../technical/tane-blob.md) · Grafica, ancoraggio e collaudo.

[Album di bordo · Catalogo delle figurine e distribuzione dei pacchetti](album-figurine.md) · Proposta per la collezione senza doppioni, con gli indizi e il piano di posa per pianeta.

[Prototipo grafico del Saltabaccello](carte/index.html) · Clicca o trascina la carta per girarla. Nel gioco i pacchetti viaggiano nelle bolle di Robbie e si aprono a bordo. La prova su Viridia comprende sei carte distinte e un doppione.

[Elementi ambientali](atlante-fauna.html#ambiente) · Bolle di gas, sacche di liquidi, cascate pulisci-tuta e cascate di lava possono comparire su ogni mondo. Le creature amiche aiutano Elio. I blob e Pepe sono pericoli generici. I pericoli autoctoni attaccano, feriscono o fuggono. Non aiutano Elio a muoversi, scavare o raggiungere risorse. Ogni [pericolo autoctono](atlante-fauna.html#pericoli) è legato nel design a un pianeta. Le ricompense effettive sono elencate nella [mappa della produzione](mappa-produzione.md#ingredienti-raccoglibili). La lava può comparire su più mondi e non ha un ingrediente esclusivo. [TODO sulle scoperte di Robbie](arcade-miscele.md#robbie).

**Carta stellare in sviluppo.** Cenere, Ocra, Ferrum, Viridia, Fulmen, Nox e Duna hanno livelli giocabili. La foresta di micelio con i funghi luminosi è ora su Nox. Per provarla usa Maiusc + clic su Nox oppure il launcher. Il vecchio fondale sommerso rimane nell’editor come Abisso. Viridia ha una prima zona esplorabile nella Foresta delle radici. Sulla carta `!` indica che manca il livello, `!!` che mancano sia livello sia musica. La nota barrata indica che manca solo la musica.

## Da Cenere a Duna

| Tappa | Livello pubblicato | Da ricordare |
| --- | --- | --- |
| [Cenere](ocra-volo.md#prima-spedizione-su-cenere) | Tutorial di Robbie, due gallerie asciutte | Deposita 8 diamanti blu fisici per partire la prima volta. |
| [Ocra](ocra-gas-e-pericoli.md) | Luccivola, 3 Scorpiondini, 2 Agavi infami e 2 Sputaspine | Obiettivo di 100 blu. Si può ripartire prima. |
| [Viridia](viridia-proposta.md) | Echofin, Liana affamata, Saltabaccello e Soffialia | Il Bocciolo pendulo è flora innocua. Cerca la goccia per distinguere la Liana. |
| [Ferrum](ferrum.md) | Mossback e Cristallo baionetta | Rimbombo e Cirripede sono disponibili nelle prove e nell’editor. |
| [Fulmen](fulmen.md) | 9 Saldatori, 2 colonie e 4 reti di funghi elettrici | Jetpack permanente nel bunker. Corazzap e Miopia Blu sono disponibili nelle prove e nell’editor. |
| [Duna](duna.md) | Gallerie fino a 45 m, due accessi dalla superficie e cinque pericoli autoctoni | Da Fulmen servono 5 tacche. In Pericoli autoctoni puoi modificare i getti e piazzare il Verme, il Gemmivoro, la Spora di morte, Lingualunga e la Pulce degli alberghi. |

Da Ocra scegli **Viridia o Ferrum**. Entrambe le rotte convergono su Fulmen. [Consulta i costi](ocra-volo.md#carta-stellare-e-batteria-galattica) · [Esplora le gallerie](arcade.html#atlante) · [Apri le immagini di Fulmen](atlante-fauna.html#Fulmen)

**Tre colpi sul vetro** · [Diario di spedizione](diario.html) · [Diario in PDF](Diario-di-spedizione.pdf)

[Ferrum · Guida agli incontri](ferrum.md) · [Ferrum · Atlante illustrato](atlante-fauna.html#Ferrum-pericoli)

[Mondi e creature · Viridia](atlante-fauna.html#Viridia) · [Tutta la grafica](atlante-fauna.html#overview) · [Pericoli autoctoni](atlante-fauna.html#pericoli)

[Concordia · Guida alla sandbox](concordia.md) · [Mammafilo in immagini](atlante-fauna.html#Concordia-pericoli)

[Duna · Stato e lista di lavoro](duna.md) · [Cinque pericoli di Duna in Godot](atlante-fauna.html#Duna-pericoli)
[Vulcania · Stato e lista di lavoro](vulcania.md) · [Caldera tiepida](atlante-fauna.html#Vulcania) · [Calore e scale](atlante-fauna.html#Vulcania-calore) · [Falso Geode](atlante-fauna.html#Vulcania-pericoli) · [Bombardino](atlante-fauna.html#Vulcania-bombardino) · [Scaldino](atlante-fauna.html#Vulcania-scaldino) · [Lapilli disgustosi](atlante-fauna.html#Vulcania-lapilli) · [Due nidi, una bolla](atlante-fauna.html#Vulcania-due-nidi) · [Sacca di lava](atlante-fauna.html#Vulcania-lava) · [Lastre A e B](atlante-fauna.html#Vulcania-lastre)

[Scorpiondino · Foto e guida al combattimento](atlante-fauna.html#Ocra-scorpione) · [Ocra · Diamanti e ritorni](ocra-gas-e-pericoli.md#tornare-su-ocra) · [Ricompense dei pericoli di Ocra](ocra-gas-e-pericoli.md#ricompense-di-ocra)

## TODO · Astronave

- [ ] **Elio 3D.** Ripartire dalla [tavola low poly](../../art/elio-concordia/concept-low-poly.png) con il volto originale e braccia separate per la mira. Confrontare silhouette, visibilità del volto e animazioni alla scala di gioco prima di decidere se sostituire il modello attuale.

- [x] **Prototipo 3D della Sfera in Blender.** [Modello](../../art/sfera-concordia/sfera.blend) · [Studio di atterraggio](../../art/sfera-concordia/atterraggio.blend) · [Fotogrammi](../../art/sfera-concordia/sequenza.png). Il gioco usa ancora la nave precedente. Vedi il [riferimento di Concordia](sfera-riferimento-concordia.png) per la resa 3D della nave atterrata. Riprendere lo scafo sferico avorio con pannelli sottili, il grande oblò bombato verde acqua con riflessi e cornice dorata, i piedi arancioni snodati e l’antenna luminosa.

## TODO · Mappa stellare e storia

- [ ] **Aurora, la figlia di Elio.** Creare il personaggio e la sua proiezione olografica. Animarla in corsa davanti a Robbie.

- [ ] **Base orbitante abbandonata.** Qui il giocatore userà Robbie per la prima volta.

- [ ] **Blackout nella stazione orbitante.** Far mancare la luce a intervalli durante l’esplorazione della base abbandonata.

- [ ] **Collegare la base orbitante abbandonata alla storia.** L’anello spezzato è già visibile sulla carta stellare tra Viridia e Vulcania. Definire come Elio potrà raggiungerlo a metà gioco e quali indizi sulla storia troverà a bordo. La base sarà esplorabile come un pianeta, con muri indistruttibili e scale.

## TODO · Collezione di reperti archeologici

- [ ] Nascondere su ogni pianeta reperti rari come easter egg, intrappolati da secoli nei blocchi indistruttibili del sottosuolo.
- [ ] Con l’ultimo potenziamento dell’assorbitore, permettere a Elio di estrarli spendendo diamanti gialli e di aggiungerli alla collezione. Costo da definire.

## TODO · Potenziamenti

- [ ] **Jetpack avanzato** — Doppio Spazio. Alla prima pressione Elio decolla, alla seconda il jetpack ruota di 90° e lo spinge in avanti a razzo.

## TODO · Interfaccia

- [ ] **Carica del jetpack.** Decidere se mostrare la carica residua nell’interfaccia fissa di gioco (HUD) o con una barra di energia sopra Elio.

- [ ] **Album di bordo.** Aggiungere il pulsante «Album» nel menu dell’astronave per consultare le figurine raccolte.

- [ ] **Impulso del Radar.** A un livello da decidere, emettere cerchi concentrici. Evidenziare temporaneamente ogni roccia con un contenuto nascosto quando il fronte dell’onda la raggiunge.

- [ ] **Radar potenziato.** Mostrare più cerchietti contemporaneamente, uno per bersaglio, ciascuno con direzione e distanza. Definire quanti bersagli seguire per livello. Nel prototipo il Radar segnala già fino a tre box dal livello 2.
- [ ] **Radar.** Definire per ogni livello di potenziamento quali bersagli rileva, quali informazioni mostra e quali scoperte richiede. Decidere anche da quale livello segnala i pacchetti di figurine nascosti nelle rocce.

- [x] **Torcia del fucile.** La scheda in plancia indica la torcia sopra la canna. Il gadget passivo ne aumenta la portata.

## TODO · Bombe al gas X

Definire il gas adatto a ciascun pericolo, sostituire il verde provvisorio nelle prove e verificare in partita sia il gas corretto sia le bombe non idonee.

- [ ] **Ferrum · Cirripedi** — Spegnere il getto e annerire il guscio. Il raggio sgretola il guscio morto e libera la Cenere di ferro.
- [ ] **Fulmen · Corazzap** — Eliminare il Corazzap e recuperare la Scaglia dura elettrica. Il verde è attivo nella prova dedicata.
- [ ] **Duna · [Spora di morte](duna.md#spora-di-morte)** — Dissolvere le spore volanti raggiunte dalla nube e annerire il fiore, convertendo le spore attaccate in diamanti (50% blu, 25% rossi, 25% viola).

## TODO · Creature e fluidi

- [ ] **Cosa succede agli animali quando entrano in un fluido?** Definire per ogni specie le reazioni ad acqua, acidi e lava, distinguendo immersione e contatto con una colata. Verificare anche la sorte dei premi. Primo caso giocabile su Vulcania, il Bombardino esplode a contatto con la lava e lascia un Uovo di lava galleggiante.
- [ ] **Deflussi di tutti i liquidi.** Rivedere insieme simulazione, resa visiva e collisioni durante lo svuotamento di cavità, in particolare con aperture laterali, salti di quota e più uscite.

## TODO · Concordia

- [x] [Ragnetti bianchi multipli](concordia.md#ragnetti-bianchi-multipli)

## TODO · Creature generiche

- [ ] **Ragnatela trappola.** Elio resta intrappolato nella ragnatela. Per liberarlo, il giocatore preme alternativamente destra e sinistra.

- [ ] **Insetti mangiascale.** Creare insetti che si nutrono delle scale.

- [ ] **Insetti volanti attirati da una pozione.** Elio può usare una pozione per attirare gli insetti e farsi seguire dove vuole.

- [ ] **Mostro disarmante.** Creare una creatura che ruba il fucile a Elio e lo lancia via.

- [ ] **Gas sulla tuta.** Alcuni nemici ignorano Elio se la tuta è sporca di un particolare gas. Prima prova su Viridia: con il gas verde sulla tuta, il Saltabaccello resta nella tana anche quando Elio si avvicina.

Il Verme delle rocce è ora il [Verme antipatico di Duna](duna.md#verme-antipatico).

## TODO · Creature amiche

- [ ] **Grafica coerente per ogni specie.** Confrontare fianco a fianco ritratto nell’atlante, scheda del catalogo, album e modello in gioco. Partire da [Luccivola](../../design/preview/index.html?atlante=Ocra#species_luccivola). Sostituire il segnaposto marrone con un occhio solo con la creatura verde dalle ali azzurre traslucide e dalle antenne luminose dell’[atlante](atlante-fauna.html#Ocra). Verificare che si riconosca anche in miniatura. Annotare le specie ancora senza grafica definitiva.
- [ ] **Comportamento per specie.** Descrivere in ogni scheda dove vive, come si muove, dove si ferma, cosa la spaventa e come avvicinarsi. Una specie volante può tornare al posatoio, una terricola seguire il bordo di una piattaforma, una timida affacciarsi da un rifugio. Prevedere come cambia il percorso se Elio scava o costruisce.
- [ ] **Prima prova proposta per Luccivola.** Sorvola un breve tratto della prima galleria di Ocra e si posa. Al primo rumore di scavo si ritrae lasciando una scia luminosa. Dopo pochi secondi torna a portata di Elio anche se lo scavo continua. Distruggere il posatoio durante la fuga e verificare che ne scelga un altro raggiungibile nella stessa galleria. Se manca un appoggio deve poter restare in volo a portata di mano.

## Direzione visiva dei pianeti

[Ombra · Torcia del fucile e cristalli](ombra.md) · [Concept di superficie e sottosuolo](atlante-fauna.html#Ombra)

Ogni scheda porta il nome del pianeta. La panoramica raccoglie le schermate di gioco e le illustrazioni di riferimento. Seleziona un’immagine per aprirla nella scheda del pianeta. I comandi e le creature raffigurati nelle illustrazioni sono indicativi. Su Cenere, Ocra, Viridia, Ferrum, Fulmen e Nox la stessa vista include il sottosuolo ripreso nel gioco. Le mappe degli habitat e i ritratti descrivono gli incontri previsti. Gadget e ritrovamenti verranno definiti per ciascun mondo.

**Paesaggi incontaminati.** Rocce, piante, ghiaccio e fenomeni atmosferici raccontano il pianeta. Su Fulmen i resti della spedizione precedente raccontano perché il campo è stato abbandonato. Conservare le parabole rotte, le rotaie e il bunker tra le rocce. I fari sono strutture orbitali. Anche su Pelagia le riserve d’acqua sono cavità naturali.

**Cascate dinamiche.** Ogni getto visibile deve avere una sorgente raggiungibile nel livello. La colonna d’acqua si ferma sul primo blocco solido, scende quando lo scavi e si accorcia se costruisci un ripiano. Il getto lava la tuta e intercetta i proiettili acidi. Sul fondale usare roccia, foschia e vegetazione. Rappresentare le sacche finite con una superficie orizzontale.

[Viridia · Set grafico e prima mappa della foresta](viridia-proposta.md)

[Elio · Checklist dopo il cambio di personaggio](elio-verifiche.md)

[Elio · Volto in gioco](elio-volto-visiera-concept.png) · Capelli sale e pepe, barba corta e torcia sul fucile. Dietro la visiera Elio batte le palpebre a riposo, si concentra quando spara e reagisce con sorpresa, dolore o gioia.

[Elio · Tuta bianca e jetpack a bombola singola](arcade.html#elio)

[Liquidi nell’editor · Pennelli, simulazione e catalogo](../technical/liquidi-editor.md)

[Capacità del personaggio illustrate e proposta per l’editor delle mappe](capacita-personaggio.html)

[Menu iniziale, difficoltà e ripresa della storia](menu-iniziale.md)

La storia giocabile parte da Cenere e prosegue su Ocra. Il diario conserva anche proposte precedenti.

[Schede di lavoro](manuale-lavoro.html) · [Schede in PDF](Manuale-di-lavoro.pdf) · [Racconto completo](casa.html)

[![RocketMan su Ocra](rocketman-wide.png)](rocketman-wide.png)

[Copertina verticale](rocketman-poster.png) · [Il pilota senza casco e la Sfera](ocra-volo.md)

Apri la [guida interattiva al game design Arcade](arcade.html) direttamente dal progetto. Raccoglie atlante, creature, blob, [simulatore delle gemme](arcade.html#gemme), potenziamenti, pericoli e proposte. Funziona offline. Per riallineare la pagina al gioco esegui `godot --headless --path . -s res://tools/design/build-arcade-guide.gd` e ripeti con `-- --check` per verificare i dati.

Per le spedizioni arcade consulta [Tipi di blob e attacchi](ocra-blob.md), [Gas, bolle e pericoli](ocra-gas-e-pericoli.md) e [Animali e poteri](ocra-poteri.md). Il [catalogo di gas e miscele](arcade-miscele.md) distingue gli effetti giocabili da 12 gas e 24 combinazioni da sperimentare. La sezione [Ingredienti raccoglibili](arcade-miscele.md#ingredienti-raccoglibili) descrive come produrre e depositare i pezzetti di funghi elettrici maledetti. Consulta anche l’[atlante](arcade.html#atlante) e le [ricette proposte per la cintura](arcade.html#pozioni). La [prova di volo](arcade.html#volo) illustra il [progetto del Designer](ocra-volo.md) ed è separata dalle spedizioni. La simulazione dei costi nella guida lascia invariati i prezzi di gioco.

La [mappa di produzione](mappa-produzione.md) e i [dati strutturati](../../design/generated/production-map.json) descrivono diamanti, ingredienti, ricette e potenziamenti delle spedizioni Arcade.

## Archivio di progettazione

Le sezioni successive documentano la vecchia campagna industriale e proposte di design. Le indicazioni sul prototipo e le sue schermate si riferiscono alla versione storica.

Versione 1.0 del 24 ottobre 2026. Destinatario: AI incaricata di implementare il gioco. I cataloghi definiscono il progetto completo; non attestano che le funzionalità siano già presenti nel runtime. Le quantità sono valori iniziali di bilanciamento.

## Ordine di lettura per l AI

1. Leggere [manifest.json](../../design/v1/manifest.json) e [contratto di implementazione](ai-implementation-contract.md).
2. Caricare [rules.json](../../design/v1/rules.json): unità, stato iniziale, cubi, logistica, cura, livelli, caverne, creature e viaggio.
3. Caricare i cataloghi richiesti dalla feature. Risolvere i riferimenti per ID; non ricostruire regole dai nomi visibili.
4. Seguire `implementation.feature_order` in [implementation.json](../../design/v1/implementation.json), preservando le funzionalità esistenti.
5. Dopo una modifica eseguire generatore e validatore. Non sostituire i dati di progetto con i riepiloghi generati.

```powershell
node tools/design/build.mjs
node tools/design/validate.mjs
```

## Decisioni stabilite con il giocatore

| Sistema | Decisione |
| --- | --- |
| Universo | 12 pianeti persistenti, con difficoltà progressiva e rami che si incontrano |
| Moduli | Nel prototipo attuale: componenti lavorati in laboratorio, poi montaggio in uno spazio X per Y gia scavato; vecchi cubi conservati solo nei cataloghi storici |
| Scale | Costruzione e rimozione immediate e gratuite, senza officina, laboratorio, Robbie o energia |
| Personaggio | 30 livelli, esperienza da scoperte e capacità passive; cura e tuta distinte |
| Astronave | 10 livelli di sviluppo, tre piani iniziali, upgrade interni e moduli esterni visibili |
| Robbie | Cura, batterie, segnale, accessori e trasporti automatici su percorsi esplorati |
| Creature | 36 specie originali senza combattimenti; massimo 3 compagni sbloccati gradualmente |
| Sopravvivenza | Intermedia; soccorso e carico recuperabile senza scadenza |
| Valute | Cristalli da scoperte e giacimenti finiti; upgrade senza obbligo di commercio |
| Grafica | Alieni amichevoli e simpatici, resa 3D sfaccettata come [Space Digger](../../refs/Space_Digger.png) |

## Cataloghi autorevoli

| File JSON | Contenuto | Vista leggibile |
| --- | --- | --- |
| [resources.json](../../design/v1/resources.json) | 38 risorse grezze e 38 materiali lavorati; fonti, strumenti, icone e materiali | [Risorse](resources.md) |
| [recipes.json](../../design/v1/recipes.json) | 85 ricette con quantità, postazione, ricerca, energia e durata | [Ricette](recipes.md) |
| [modules.json](../../design/v1/modules.json) | 40 moduli e infrastrutture; ingombri, cubi, porte, consumi e funzioni | [Moduli](modules.md) |
| [planets.json](../../design/v1/planets.json) | 12 pianeti, risorse, pericoli, budget e obiettivi di rilievo | [Pianeti](planets.md) |
| [research.json](../../design/v1/research.json) | 18 nodi di ricerca, visite e rilievi distinti | [Progressione](research.md) |
| [upgrades.json](../../design/v1/upgrades.json) | 52 percorsi, 137 acquisti di livello; personaggio, nave, Robbie e strutture | [Upgrade](upgrades.md) |
| [currencies.json](../../design/v1/currencies.json) | Diamanti blu e 11 nuclei accordati | [Economia](upgrades.md) |
| [creatures.json](../../design/v1/creatures.json) | 36 specie, fiducia, habitat, cure, compatibilità e aiuti | [Creature](creatures.md) |
| [hazards.json](../../design/v1/hazards.json) | 26 pericoli con segnali, effetti, contromisure e recupero | [Pericoli](hazards.md) |
| [services.json](../../design/v1/services.json) | 11 operazioni di cura, manutenzione e rifornimento | [Cura](care-and-caves.md) |
| [tools.json](../../design/v1/tools.json) | Estrattore, scanner, raccolta, plasma e risonatore | Catalogo interattivo |
| [items.json](../../design/v1/items.json) | Culla di stasi riutilizzabile | Catalogo interattivo |
| [progression.json](../../design/v1/progression.json) | Prime azioni, fasi, dipendenze, ritorni e completamento | [Progressione](research.md) |
| [balance.json](../../design/v1/balance.json) | Fabbisogno grezzo, scorte garantite e costruzioni di riferimento | Rapporto di verifica |
| [gui.json](../../design/v1/gui.json) | Schermate, stati, messaggi, input, accessibilità e pianificatore | [Interfaccia](interface.md) |
| [implementation.json](../../design/v1/implementation.json) | Ordine delle feature, migrazioni e verifiche | [Contratto](ai-implementation-contract.md) |

## Asset e anteprima

- [Anteprima interattiva](../../design/preview/index.html): flussi di costruzione, navigazione, inventario e cura; cataloghi filtrabili e catene degli ingredienti. Funziona anche senza server.
- [Manifest degli asset](../../assets/design/manifest.json): 289 icone SVG, 76 superfici periodiche SVG e 76 risorse `StandardMaterial3D` per Godot.
- [Tavola delle 36 creature](../../assets/design/concepts/creatures-36-alien.png): reference di produzione 3D, nell’ordine del catalogo.
- [Schema dei cataloghi](../../design/catalog.schema.json): contratto JSON Schema dell’oggetto aggregato.
- [Rapporto di verifica](validation-report.json): riferimenti, raggiungibilità e copertura delle valute.
- [Controllo anteprima](preview-check-report.json): 401 esecuzioni di schermate, stati e schede con DOM simulato; verifica visiva nel browser non eseguita perché il protocollo dei file locali è bloccato dalla policy.
- [Controllo materiali Godot](material-check-report.json): importazione e caricamento dei 76 materiali e delle relative texture con Godot 4.6.3 in un progetto temporaneo isolato.

Le icone e le superfici sono asset originali utilizzabili nel prototipo. I materiali Godot collegano le superfici SVG e i parametri metallicità e ruvidità. La tavola 3D è una reference: modelli animati, rig e mappe PBR definitive restano attività di produzione.

Integrazione runtime: il tutorial fino al laboratorio su Ocra legge `progression.json:ocra_tutorial`. Per aggiungere compiti di Robbie, messaggi e condizioni vedere [la guida di authoring](../technical/robbie-tutorial-authoring.md). Sono attivi produzione a lotti dei componenti e montaggio locale; fabbricazione e trasporto dei cubi appartengono al prototipo precedente. Questo non implica l'implementazione di tutti i moduli proposti o dei 12 pianeti.

## Risultati di verifica e limiti

Il validatore controlla che pianeti, ricerche, risorse, stazioni e rilievi siano raggiungibili considerando prerequisiti e disponibilità degli ingredienti. Controlla inoltre quantità, riferimenti, menu di costruzione, file degli asset e bilancio delle valute. I 7.120 diamanti blu garantiti coprono i 3.840 richiesti da tutte le ricerche e tutti i livelli di upgrade del catalogo.

La verifica di raggiungibilità è qualitativa: non simula una partita, il tempo di scavo, i consumi di ossigeno o la resa numerica di ogni giacimento. Questi aspetti hanno obiettivi espliciti nei cataloghi e richiedono prove del gioco. L’anteprima GUI non è una scena Godot e non modifica salvataggi.

Il bilancio dei materiali espande le ricette per una costruzione di ciascun modulo, gli habitat necessari a ospitare tutte le specie, tre culle e tutti gli upgrade acquistati una volta. Le scorte garantite coprono questa base con una riserva; carburante, cibo, medicine ripetute e costruzioni aggiuntive richiedono raccolta o coltivazione ulteriore. I materiali comuni ricorrono anche sui pianeti successivi per ridurre i viaggi obbligati verso l’inizio.

## Animazione delle creature che si interrano

Per le prossime creature usare come riferimenti Lingualunga su Duna e il [Bombardino su Vulcania](vulcania.md). La creatura cerca appoggio, alterna le spinte delle zampe e sposta il peso avanti e indietro. A ogni spinta affonda un po’ di più e solleva polvere e pietrisco dal lato che ha scavato. Lasciare un breve assestamento fra le spinte e far coprire il corpo dal terreno. A riposo il movimento si ferma. Alla riemersione la creatura si dà una spinta e scuote via il terriccio. Verificare alla scala di gioco che siano leggibili il gesto, il contatto col terreno e il momento in cui entra in protezione.

## Energia delle creature

Su tutti i pianeti le barre delle creature usano una tacca rosa per punto vita, anche quando il danno lascia mezza tacca. Il verde pulsante indica la sola parte in recupero. Al completamento del punto la tacca torna rosa. Il Blob Ladro e Soffialia mantengono in rosa anche le frazioni già recuperate se la cura si interrompe. Il Bombardino mostra la cura sottoterra. Lingualunga nasconde la barra quando si mimetizza e il Verme antipatico quando rientra nella roccia.
