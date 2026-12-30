# Album di bordo · Tre colpi sul vetro

Proposta editoriale per RocketMan Arcade. Il set minimo comprende **55 figurine uniche in 20 box**. Un box trovato nella roccia dà sempre le stesse carte. Si completa l’album esplorando, senza ripetere una spedizione per tentare un’altra estrazione.

## Fulmen e il set minimo

La scheda P06 e il box B10 restano proposte. Per le prossime carte consultare la [guida di Fulmen](fulmen.md). Il morso giallo del Pippilettrico, il cambio di direzione del Saldatore e le tre pulsazioni dei funghi sono già osservabili nella spedizione. La carica di Corazzap e i fiori sensibili di Miopia Blu si provano nell’editor. Questi spunti non aggiungono carte alle 55 previste. La scoperta di una specie nel registro di bordo è distinta dall’apertura dei box.

## Cosa c’è già

Il [prototipo di apertura](../../arcade/album/opening.gd) contiene sei soggetti, Luccivola, Viridia, Saltabaccello, Elio, Robbie e Nina. L’editor permette di nascondere box da una a quattro carte. Il [gioco](../../arcade/rush.gd) gestisce il trasporto in bolla, il deposito al portello, il Radar di livello 2 e la conversione dei doppioni in diamanti. Oggi due box da tre danno lo stesso terzetto di personaggi.

**Il catalogo e i collocamenti sotto sono proposti.** Conservano le rarità delle sei carte pilota, con testi rivisti. Richiedono identificativi stabili al posto della selezione per formato e coordinate. I 20 box del set escludono i doppioni e quindi non producono diamanti di compensazione. Le aperture di prova restano separate dalla collezione.

Le spedizioni di Cenere, Ocra, Viridia, Ferrum, Fulmen e Nox esistono. Le altre otto destinazioni della [carta stellare](../../arcade/story/stellar_atlas.gd) sono tappe di progetto, anche quando esiste una prova isolata, come per la torcia di Ombra. La Terra del menu e Abisso dell’editor sono due ricordi fuori rotta. Non richiedono un viaggio dedicato.

## Come si legge l’album

Ogni carta ha un posto fisso. Prima del ritrovamento la pagina mostra solo numero e categoria. Al deposito del box si registrano le carte, anche se il giocatore interrompe l’apertura. Dal riepilogo si può rileggere il testo e vedere su quale pianeta è stato trovato il box. La provenienza racconta dove un astronauta ha lasciato la figurina, mentre il soggetto può riguardare un’altra tappa.

Elio, Robbie e Nina hanno due carte ciascuno. Per leggerne la piccola storia si segue l’ordine **C01 → C02 → C03 → C04 → C05 → C06**. Il primo indizio è un suono. Il secondo è un gesto. L’ultimo spiega quando rispondere. Il gioco dei fari e le strettoie di Robbie vengono dal [diario di spedizione](diario.html) e restano idee per la campagna. Nessuna carta è necessaria per superare una scena.

Nel catalogo la colonna **Testo sulla carta** contiene la frase da stampare. Le rarità sono Comune, Non comune, Rara, Molto rara e Rarissima. Misurano la difficoltà del ritrovamento. Ogni esemplare ha una posizione certa.

## Catalogo

### Personaggi · 6 carte

| ID | Categoria | Titolo | Testo sulla carta | Rarità | Box |
|---|---|---|---|---|---|
| C01 | Personaggio | Robbie | Senti due colpi? Lascia una pausa. A casa di Elio si bussa così. | Non comune | B10 |
| C02 | Personaggio | Elio | Bussavo al vetro della cucina. Due colpi vicini, poi aspettavo Nina. | Molto rara | B15 |
| C03 | Personaggio | Elio · Il bosco capovolto | Per vedere gli alberi di Nina, guarda sotto il tavolo. | Molto rara | B16 |
| C04 | Personaggio | Robbie · A misura di robot | Vedi una leva oltre la grata? A me basta un blocco per passare. | Molto rara | B17 |
| C05 | Personaggio | Nina | Quando papà fa due colpi, alzo la mano. Guarda il vetro. | Rarissima | B19 |
| C06 | Personaggio | Nina · Il terzo colpo | Due colpi, una pausa. Ora tocca a te. Batti una volta sola. | Rarissima | B20 |

### Pianeti · 16 carte

I primi quattordici titoli corrispondono alle destinazioni della carta. Gli indizi sulle rotte indicano la distanza della singola tratta in giorni luce.

| ID | Categoria | Titolo | Testo sulla carta | Rarità | Box |
|---|---|---|---|---|---|
| P01 | Pianeta | Cenere | Porta otto diamanti blu al portello per la prima ricarica. | Comune | B01 |
| P02 | Pianeta | Ocra | Per i cento blu cerca le vene sotto il pavimento delle gallerie. | Comune | B03 |
| P03 | Pianeta | Viridia | Sotto le felci guarda in alto. Una goccia rosa tradisce la Liana. | Comune | B04 |
| P04 | Pianeta | Ferrum | Da Ocra servono quattro giorni luce. Controlla la capacità prima di partire. | Comune | B07 |
| P05 | Pianeta | Nox | Per attraversare le spore porta Sporello o monta il filtro II. | Non comune | B08 |
| P06 | Pianeta | Fulmen | Anche da Ferrum puoi arrivare qui con un salto da quattro. | Comune | B10 |
| P07 | Pianeta | Brina | Cerca gli anelli senza lune. Da qui a Duna bastano quattro giorni luce. | Comune | B11 |
| P08 | Pianeta | Pelagia | Per raggiungere il mondo d’acqua passa da Nox. Tieni cinque giorni luce di autonomia. | Non comune | B12 |
| P09 | Pianeta | Vulcania | Segui le caldere accese. Da qui a Prismara il salto è di cinque giorni luce. | Non comune | B13 |
| P10 | Pianeta | Duna | Per arrivare a Concordia con capacità cinque, parti da qui. | Rara | B14 |
| P11 | Pianeta | Nimbo | Se la batteria si ferma a cinque, entra da Brina. Da Concordia ne servono sei. | Rara | B15 |
| P12 | Pianeta | Prismara | Cerca la via per Vulcania. È l’unica rotta per tornare indietro. | Rara | B16 |
| P13 | Pianeta | Concordia | Per Ombra ripassa da Nimbo. Prepara due salti da sei. | Rara | B17 |
| P14 | Pianeta | Ombra | Segui l’alone viola oltre Nimbo. Punta la torcia ai piedi delle rocce. | Molto rara | B19 |
| P15 | Pianeta | Terra | Guarda la sfera azzurra all’avvio. Cerca l’Italia tra le nuvole. | Molto rara | B18 |
| P16 | Pianeta | Abisso | Nelle profondità sommerse, aspetta che le punte rientrino prima di nuotare. | Rara | B19 |

### Fauna · 4 carte

| ID | Categoria | Titolo | Testo sulla carta | Rarità | Box |
|---|---|---|---|---|---|
| F01 | Fauna | Luccivola | Su Ocra segui la sua scia. Su Viridia portala alle radici del lago. | Non comune | B03 |
| F02 | Fauna | Echofin | Cerca nel lago di Viridia. Con lui il jetpack resta acceso più a lungo. | Non comune | B05 |
| F03 | Fauna | Mossback | Portalo da Ferrum. Le bombe scavano più lontano, quindi arretra. | Comune | B06 |
| F04 | Fauna | Sporello | Su Nox attraversa la nube con lui. Tieni i piedi fuori dall’acido. | Non comune | B08 |

### Mostri · 18 carte

La categoria comprende anche i pericoli autoctoni dell’[album degli incontri](../../arcade/encounter_album.gd). Le cascate di lava restano un elemento ambientale. Trovare una figurina lascia invariato il registro delle scoperte del Radar.

| ID | Categoria | Titolo | Testo sulla carta | Rarità | Box |
|---|---|---|---|---|---|
| M01 | Mostro | Blob Rosso | Quando si appiattisce sta per saltare. Spostati sotto il suo arco. | Comune | B02 |
| M02 | Mostro | Liana affamata | Schiva il morso. Hai un secondo per colpire la testa abbassata. | Non comune | B05 |
| M03 | Mostro | Blob Verde | Mettiti dietro una cascata. Lo sputo acido si ferma nell’acqua. | Comune | B09 |
| M04 | Mostro | Agave infame | Il diamante tra le foglie è un’esca. Passa senza toccarlo. | Comune | B09 |
| M05 | Mostro | Blob Corallo | Se ha la vita stretta si divide ancora. Aspetta il salto del secondo pezzo. | Comune | B10 |
| M06 | Mostro | Blob Viola | Lascia una scia di nebbia. Aspetta che si diradi prima di seguirlo. | Comune | B11 |
| M07 | Mostro | Blob Egg | Quando scoppia, segui l’uovo con lo sguardo. Pepe uscirà dove cade. | Non comune | B12 |
| M08 | Mostro | Pepe | Controlla anche il soffitto. Quando gli occhi si accendono, scansati. | Non comune | B12 |
| M09 | Mostro | Sputaspine | Cerca riparo quando vibra. Avvicinati mentre ricrescono gli aculei. | Comune | B13 |
| M10 | Mostro | Scorpiondino | Una pietra trema al suono del sonaglio? Allontanati dalla tana. | Non comune | B13 |
| M11 | Mostro | Blob Ladro | Un anello rosa alle spalle? Voltati prima che il Ladro appaia. | Non comune | B14 |
| M12 | Mostro | Saltabaccello | I colpi rimbalzano sul guscio. Spara quando si apre in volo. | Rara | B15 |
| M13 | Mostro | Blob Elettrico | Aspetta che blocchi la mira, poi salta o riparati dietro la roccia. | Rara | B20 |
| M14 | Mostro | Soffialia | Se spari alla foglia ripiegata sul tronco, preparati a schivare il polline. | Rara | B16 |
| M15 | Mostro | Fungo a soffietto | Prima di passare getta una bomba viola. La nube lo addormenta. | Rara | B17 |
| M16 | Mostro | Spuntoni di fondale | Nuota sopra le punte. Scendi solo dopo che si ritraggono. | Rara | B18 |
| M17 | Mostro | Cristallo baionetta | Aspetta anche la terza punta. Poi attraversa la fila di quarzi. | Rara | B19 |
| M18 | Mostro | Fungo elettrico | Conta tre pulsazioni. Allontanati dal filo tra i cappelli prima della scarica. | Molto rara | B20 |

<a id="ferrum"></a>

### Ferrum · Due figurine proposte oltre il set base

Il [Cristallo baionetta](ferrum.md#cristallo-baionetta) ha già la carta **M17** nel box **B19**. Le due nuove schede porterebbero il catalogo a **57 soggetti**. Rarità e box restano da assegnare. I conteggi dei 20 box qui sotto riguardano il set base. Le immagini mostrano i modelli di gioco come riferimento per le illustrazioni.

| ID proposto | Soggetto | Indizio sul fronte |
|---|---|---|
| M19 | [Rimbombo](ferrum-rimbombo.png) | Tre tacche accese? Riparati. Quando l’urlo finisce e le venature si spengono, hai 0,4 secondi per colpire. |
| M20 | [Cirripede](ferrum-cirripede.png) | Guarda il foro. Appena il vapore si stacca, puoi attraversare la nuvola senza scottarti. |

Le tre forme del Cirripede condividono la stessa carta. [Guida agli incontri di Ferrum](ferrum.md)

### Armi · 5 carte

| ID | Categoria | Titolo | Testo sulla carta | Rarità | Box |
|---|---|---|---|---|---|
| A01 | Arma | Raggio | Per aprire la roccia compatta insisti sullo stesso blocco. | Comune | B07 |
| A02 | Arma | Bomba normale | Apri la breccia da lontano. Lo scoppio può farti perdere diamanti. | Comune | B11 |
| A03 | Arma | Bomba a gas verde | Al laboratorio bastano una boccetta verde piena e due diamanti blu. | Non comune | B14 |
| A04 | Arma | Bomba a gas viola | Su Nox mira vicino al fungo. La nube si ferma contro le pareti. | Rara | B15 |
| A05 | Arma | Bomba da sovraccarico | Lanciala mentre i funghi scaricano. Solo quelli vicini all’impatto esplodono. | Molto rara | B18 |

### Segreti · 6 carte

| ID | Categoria | Titolo | Testo sulla carta | Rarità | Box |
|---|---|---|---|---|---|
| S01 | Segreto | Il cuore a metà | Rientra con un cuore ferito. Il portello completa la frazione rimasta. | Comune | B09 |
| S02 | Segreto | Il bocciolo pendulo | Su Viridia osserva i fiori immobili da vicino. La bava rosa appartiene alla Liana. | Non comune | B14 |
| S03 | Segreto | La vena nascosta | Scava sotto la terra tenera di Ocra. Alcune vene sono due blocchi più in basso. | Rara | B16 |
| S04 | Segreto | La finestra | Cerca il vetro della cucina nei ricordi di Elio. Conta le pause tra i colpi. | Molto rara | B17 |
| S05 | Segreto | Il cristallo timido | Su Ombra avvicinati al bagliore viola, poi arretra per vedere tornare le punte. | Molto rara | B18 |
| S06 | Segreto | Il segnale che cambia | Confronta due segnali del faro. Scegli quello che cambia quando rispondi. | Rarissima | B20 |

## Dove si trovano i box

La distanza è la somma minima dei giorni luce **da Cenere** sulla rete attuale, con tutte le tratte accessibili. Per esempio, Cenere → Ocra → Viridia → Fulmen → Duna → Brina costa 3 + 3 + 4 + 5 + 4 = 19. La capacità necessaria per il salto più lungo è 5. Il numero del box serve a identificarlo, non impone un ordine di visita.

Un box da una carta insegna a osservare un dettaglio. Due carte premiano una deviazione breve. Tre richiedono un’azione in più, come trovare la via di ritorno o schivare una scarica. Quattro premiano le diramazioni più lontane. Nelle zone finali le rarissime sono concentrate nei due box di Ombra. Le ubicazioni sono indicazioni per chi costruisce il livello, da provare sul terreno prima della posa.

| Box | Mondo | Distanza | Carte | ID in ordine di apertura | Collocazione proposta e prova |
|---|---|---:|---:|---|---|
| B01 | Cenere | 0 | 1 | P01 | Parete laterale accanto alla prima scala, dopo la lezione di scavo. Lascia libero il percorso di Robbie. |
| B02 | Ocra | 3 | 1 | M01 | Prima galleria, in roccia friabile visibile dal piede della scala. |
| B03 | Ocra | 3 | 2 | P02, F01 | Nicchia asciutta oltre la prima breccia. Si torna al pozzo senza jetpack. |
| B04 | Viridia | 6 | 1 | P03 | Prima terrazza, tra le radici, prima della zona di morso della Liana. |
| B05 | Viridia | 6 | 2 | M02, F02 | Giardino basso, parete asciutta a lato della cascata, visibile avvicinandosi al lago. |
| B06 | Ferrum | 7 | 1 | F03 | Primo ripiano sotto la nave. Il bordo della roccia sporge lungo la discesa. |
| B07 | Ferrum | 7 | 2 | P04, A01 | Sul lato asciutto dell’ingresso al lago, raggiungibile prima di aprire il varco. |
| B08 | Nox | 20 | 2 | P05, F04 | Prima della cortina di spore. Una breve galleria laterale aggira il fungo. |
| B09 | Nox | 20 | 3 | M03, M04, S01 | Sotto la galleria del micelio. Attraversa la rete durante la pausa e scava dal riparo. |
| B10 | Fulmen | 10 | 3 | P06, M05, C01 | Dietro una parete laterale della prima stazione. Raggiungi una nicchia protetta fra due scariche. |
| B11 | Brina | 19 | 3 | P07, M06, A02 | Sotto una terrazza di ghiaccio. Apri un accesso laterale e prepara la scala di risalita. |
| B12 | Pelagia | 25 | 3 | P08, M07, M08 | Sponda asciutta oltre un sifone corto. Una sacca d’aria consente di ripartire. |
| B13 | Vulcania | 15 | 3 | P09, M09, M10 | Alcova dietro la prima colata intermittente. C’è spazio per aspettare il secondo intervallo. |
| B14 | Duna | 15 | 4 | P10, M11, A03, S02 | Parete della galleria inferiore. Due pozzi sfalsati obbligano a scegliere dove calare la scala. |
| B15 | Nimbo | 24 | 4 | P11, M12, A04, C02 | Terrazza esterna sotto il punto di arrivo. Raggiungila da un passaggio interno riparato. |
| B16 | Prismara | 20 | 4 | P12, M14, S03, C03 | Sotto il basamento del faro. Una parete scavabile sul retro premia il giro completo della struttura. |
| B17 | Concordia | 20 | 4 | P13, M15, S04, C04 | Pianerottolo laterale della scala della stazione. Cerca il passaggio basso e scava dal lato di Elio. |
| B18 | Concordia | 20 | 4 | P15, M16, A05, S05 | Archivio sotto il pianerottolo. Una seconda discesa conduce al ricordo della Terra e all’indizio per Ombra. |
| B19 | Ombra | 30 | 4 | P14, P16, M17, C05 | Galleria buia oltre il primo cristallo timido. Aspetta che si ritragga e illumina la parete alle sue spalle. |
| B20 | Ombra | 30 | 4 | M13, M18, S06, C06 | Fondo del ramo più lungo, oltre due gomiti e un pozzo. Un riflesso radente guida l’ultimo scavo. |

### Riepilogo verificabile

| Formato | Box | Quantità | Figurine |
|---|---|---:|---:|
| 1 carta | B01, B02, B04, B06 | 4 | 4 |
| 2 carte | B03, B05, B07, B08 | 4 | 8 |
| 3 carte | B09–B13 | 5 | 15 |
| 4 carte | B14–B20 | 7 | 28 |
| Totale | B01–B20 | 20 | 55 |

- Per categoria si contano 6 personaggi, 16 pianeti, 4 carte fauna, 18 mostri, 5 armi e 6 segreti.
- Per rarità si contano 16 comuni, 14 non comuni, 13 rare, 9 molto rare e 3 rarissime.
- Sui sei mondi con spedizioni già giocabili si potrebbero posare B01–B10, per 18 figurine. Le altre 37 dipendono dai livelli futuri. Fino alla loro pubblicazione il contatore dovrebbe distinguere le carte ottenibili da quelle previste.

## Regole di consegna e prove

1. **Ritrovamento.** Un solo box per cella scavabile, senza sovrapporlo a una vena o a un oggetto. Una piccola linguetta metallica nella crepa suggerisce dove scavare anche senza Radar. Con Radar II montato si può cercare il box. La selezione delle carte non cambia spostando la roccia nell’editor.
2. **Recupero.** Un box occupa una bolla indipendentemente dal formato. Con carico pieno resta sul terreno. Prova a liberare due box con una bomba avendo un solo posto. Dopo il primo deposito devi poter recuperare il secondo.
3. **Perdita.** Se il Ladro fugge o Elio muore prima della consegna, lo stesso ID deve rimanere recuperabile una sola volta. Se la roccia è già distrutta, riposiziona il box in un punto libero vicino all’origine. Nessun recupero deve richiedere un gadget facoltativo.
4. **Deposito.** Registra insieme ID del box e ID delle carte al portello prima della prima animazione. Chiudi a metà apertura, torna alla carta stellare e rientra. Le figurine devono restare nell’album, senza un secondo box né accrediti. La persistenza tra sessioni va verificata quando sarà disponibile il salvataggio della campagna.
5. **Completamento.** Apri i box in ordine inverso e usa anche «Apri tutte». Alla fine devono risultare 20 consegne, 55 ID diversi e zero doppioni. Le carte del racconto si leggono nell’ordine C01–C06 anche se Nina arriva prima di Elio.
6. **Flora e album.** Verifica in editor i pennelli della flora autoctona, distinti dai pericoli. Su Viridia osserva da vicino il bocciolo innocuo e confrontalo con la Liana. Su Ombra verifica il ritiro del cristallo. Le carte S02 e S05 suggeriscono come farlo, senza sbloccare gli incontri a distanza. Per ogni nuovo mondo vanno ancora definiti flora, reazioni e gesto di scoperta.

## Riferimenti e scelte di continuità

- Per habitat e poteri prevalgono [assegnazione delle specie](../../arcade/burrow.gd) e [regole della spedizione](../../arcade/rush.gd). La [scheda precedente](ocra-poteri.md) descrive ancora più compagni per sito. Qui ogni specie ha un mondo d’origine e può viaggiare con Elio dopo il deposito.
- I testi dei mostri riprendono [Blob e attacchi](ocra-blob.md), [atlante dei pericoli](atlante-fauna.html#pericoli) e [comportamenti di gioco](../../arcade/hazard.gd). I box non aggiungono ricette, poteri o premi obbligatori.
- La cornice narrativa segue il [menu in orbita](menu-iniziale.md), [Tre colpi sul vetro](diario.html) e [Casa](casa.html). I testi delle carte sono proposte originali per l’album. Le istruzioni sulle tratte seguono la carta attuale e vanno riviste se cambia la rete.
