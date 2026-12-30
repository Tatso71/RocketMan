# Dalla carta stellare al primo passo

## Il pilota senza casco

![Studio 3D cartoon del pilota di fronte, di spalle e in primo piano](astronauta.png)

**Proposta visiva per le scene a bordo.** Un giovane pilota con un ciuffo ribelle, lentiggini e un sorriso un po’ spavaldo. Testa grande, guanti e scarponi esagerati. Nella cabina pressurizzata possiamo leggere la sua reazione alle battute di Robbie. Prima di aprire il portello indossa il casco. In gioco resta il modello con casco.

[![Copertina panoramica di RocketMan](rocketman-wide.png)](rocketman-wide.png)

[Copertina verticale](rocketman-poster.png). Il raggio colpisce la roccia e libera i diamanti. Le cartucce verde e fucsia sul fucile sono una scelta grafica per la copertina.

## Apertura e passaggio al gioco

**Giocabile.** La [regia](../../arcade/story/director.gd) apre nello spazio profondo. La didascalia appare in basso a destra, poi si apre il wormhole. Solo dopo l’uscita della nave la camera scopre Cenere e, sullo sfondo, il piccolo disco ambrato di Ocra. Segue il portello del primo livello. Spazio, Invio, Esc, A o Start saltano la scena. Ricominciare una spedizione non ripete l’apertura.

**K** apre l’editor durante il prologo o sul pianeta. Da una spedizione, **Esc** chiude l’editor e riprende la stessa partita. La freccia in alto a destra e **K** riducono o riaprono il pannello durante l’anteprima. La timeline rimane visibile sopra le sei take numerate. Clicca sul nome di una sequenza per aprire la relativa scheda e portare il cursore all’inizio. Clicca su una barra per scegliere la scheda e il fotogramma. Trascina il corpo di una barra per spostare la sequenza, oppure tira uno dei bordi per cambiarne la durata. Il secondo di arrivo della Sfera coincide con la fine dell’apertura del wormhole. La panoramica può essere ritardata dopo l’ingresso della Sfera.

| Scheda | Controlli |
| --- | --- |
| Scritta in basso a destra | Inizio e durata della scritta, camera nello spazio prima del wormhole |
| Wormhole | Inizio, durata totale, durata e curva di apertura e chiusura |
| Ingresso della Sfera | Momento di arrivo, durata dell’uscita e numero di giri completi. La Sfera viene espulsa dal wormhole a destra, raggiunge il terzo sinistro dell’inquadratura e frena. Compie due giri completi in 0,7 s nel montaggio iniziale, poi si assesta nell’orientamento di arrivo. La rotazione lenta riparte molto gradualmente sullo stesso asse e nello stesso verso dell’uscita, e prosegue durante l’inquadratura. |
| Testo dopo la Sfera | Didascalia facoltativa, voce, ritardo dopo l’assestamento e durata. La barra ha due bordi trascinabili. |
| Panoramica | Durata della rotazione della camera, angolo e sosta finale |
| Verso Cenere | Attesa, durata del volo e inclinazione della camera verso il basso. La Sfera parte dal punto d’arresto verso il centro di Cenere e si rimpicciolisce già negli ultimi 5 secondi della panoramica. Parte da ferma e accelera lungo la curva. La Sfera e Cenere ricevono la luce dallo stesso sole. I motori della Sfera sono spenti nella cutscene. La camera inizia a inclinarsi nella take 06. |

Il wormhole rimane aperto per il tempo che avanza tra apertura e chiusura. La chiusura ha un risucchio con un colpo finale. La Sfera esce quando il portale è completamente aperto. **+ Battuta** aggiunge un sottotitolo indipendente al fotogramma corrente. Le battute sono numerate B01, B02 e così via. Clicca sulla barra per scegliere chi parla e scrivere il testo. Trascina il centro per spostarla o un bordo per cambiarne la durata. In scena la voce di Robbie è in azzurro e quella del Pilota in avorio. Se due battute si sovrappongono, appare la più recente. **Ripeti sequenza** riproduce in ciclo la take o la battuta selezionata. **Ripeti prologo** riproduce tutto. La **barra spaziatrice** fa Play/Pausa dal fotogramma corrente.

Il montaggio iniziale include sei take, la didascalia dopo la Sfera e le otto battute italiane. **Salva** memorizza le modifiche locali in `user://prologue.cfg` e lascia aperto l’editor. **Avvia gioco** passa all’atterraggio. Avvia il gioco con `-- --edit-intro` per aprire direttamente l’editor.

La Sfera è una monoposto con piedi laterali retrattili. Dopo il contatto dei piedini lo scafo si abbassa lungo gli ammortizzatori, finché il portello dà direttamente sulla piattaforma. Per la ripresa di Cenere usiamo una camera prospettica a 42° verticali e un’orbita circolare di raggio 22.000 km con parametro gravitazionale ipotetico di 398.600 km³/s². Cenere ha raggio 6.000 km e periodo di rotazione di 24 ore. Per Ocra sullo sfondo assumiamo 3.200 km di raggio e 110.000 km di distanza. La panoramica della camera scopre entrambi.

**Esc** salta la cutscene e passa direttamente al gioco. Nell’editor, il pulsante **Cutscene** apre il catalogo. Per ora è disponibile il prologo. Cambiando scena nell’editor mantieni le modifiche della sessione e la posizione del cursore.

La traccia narrativa e la simulazione si alternano. Per aggiungere una scena, registrala in `scenes` con una chiave per il titolo tradotto e lo script della scena. Lo script estende `CanvasLayer` ed emette `finished` al termine. La scena entra automaticamente nell’elenco. Per inserirla anche nella trama, chiama `request_story` con il suo identificativo. La regia accoda ogni scena una volta, aspetta la fine delle transizioni e sospende la partita fino al segnale finished o al salto. Conserva la stessa istanza della spedizione.

**Traduzione.** I nuovi testi usano chiavi comuni in [italiano](../../arcade/story/text/it.tres) e [inglese](../../arcade/story/text/en.tres). Per aggiungere una lingua, duplicare la tabella italiana, cambiare locale, tradurre solo i valori conservando i segnaposto e registrarla in [TABLES](../../arcade/story/text.gd). Per provare l’inglese aggiungere -- --lang=en al comando di avvio. Il resto di Arcade è ancora in italiano.

## Prima spedizione su Cenere

Cenere è il pianeta morto più vicino a RMB 71. La radiazione stellare ha lasciato una superficie arida, senza atmosfera né biosfera. Sotto i crateri rimangono diamanti blu e anomalie energetiche come il Blob Rosso. Durante il primo atterraggio la nave consuma lo scudo termico. Dopo il decollo il computer esclude un secondo atterraggio. Questa è la motivazione narrativa del viaggio di sola andata, senza conto alla rovescia durante il tutorial.

Nel prologo Robbie identifica Cenere durante la panoramica. Parla del Sole senza conoscerne il nome. Ocra si vede in lontananza, senza etichetta. Quando il pilota chiede se sono al sicuro, Robbie risponde «Il pianeta è morto. La gravità sta benissimo.» La Sfera inizia a perdere quota.

### Carta stellare in preparazione

La stella **RMB 71** prende il nome da un catalogo fittizio di bordo. È l’origine delle coordinate locali della carta, con X verso destra e Y verso l’alto. Nell’anteprima sono visibili due possibili wormhole, WH-01 (−258, +195) e WH-02 (+262, +195). In partita appaiono come anomalie deboli. Sono punti di prova senza rotte, costi o interazioni.

**TODO narrativo.** Quando il pilota scoprirà come tornare a casa, rivelare le coordinate della destinazione corretta. La scelta del varco e la sequenza di ritorno restano da definire.


La carta 2D usa orbite ellittiche come riferimento visivo del sistema solare. Cenere è il punto di partenza e le rotte si aprono a V verso le destinazioni successive. Il Sole è un riferimento grafico. Le distanze delle rotte sono espresse in giorni luce fra sistemi. La fascia superiore mostra l’autonomia disponibile rispetto alle sei unità massime. Le tratte raggiungibili sono verdi. Selezionando un pianeta si apre una scheda accanto al suo disco con descrizione e completamento. Una linea tratteggiata collega il pianeta alla scheda semitrasparente. Il costo della tratta resta visibile sulla carta. Un clic esterno la chiude. Il tasto VAI conferma una partenza consentita e il simulatore consente di aggiungere una tappa quando la batteria lo permette.

La carta mostra anche i mondi futuri, fra cui Brina ghiacciata, Vulcania lavica e Ombra, nome provvisorio del mondo oscuro al margine. Le nuove distanze sono proposte di bilanciamento in `arcade/story/stellar_atlas.gd`. Il viaggio narrativo iniziale resta diretto da Cenere a Ocra.

**Colori della carta.** La distanza grafica dal Sole determina la luce e la palette di base. I mondi interni sono caldi e aridi, quelli temperati più verdi, quelli esterni tendono al ghiaccio e al buio. Cenere conserva la roccia grigia senza atmosfera. Nox mantiene le acque profonde in penombra e Vulcania conserva le caldere calde grazie al calore interno. Brina resta ghiacciata e Ombra quasi invisibile. Questa scelta riguarda la vista della carta e lascia invariati i biomi giocabili e i pericoli. Le distanze delle rotte restano valori separati.

Ferrum mostra una superficie metallica grigio ferro con ossidazioni brune. Pelagia è rappresentato come un gigante gassoso giallo, con turbini di gas dorati. Le due palette conservano questi caratteri anche quando la distanza suggerisce un clima diverso.

[Ferrum](ferrum.md) è una delle due tappe giocabili dopo Ocra. Ocra nella storia usa il percorso semplificato senza jetpack e senza aspiratore. La scena `arcade/ocra_story.tscn` permette di provarlo direttamente.

**Giocabile.** Su Cenere il tutorial si svolge in un avamposto di 19 blocchi di larghezza con due gallerie asciutte. Robbie assegna un ordine per volta. Si scende dalla scala della nave, si scavano i due blocchi segnati e si costruiscono tre tratti nel pozzo per salire alla galleria superiore. Il compito richiede anche la salita effettiva. Jetpack e scatto sono disattivati su Cenere. Nella galleria superiore si incontra un solo Blob Rosso, senza fenditura né rinascita. Si usa il raggio contro di lui e si apre la breccia lanciando e detonando una bomba normale. Dietro la breccia ci sono diamanti blu e un cuore.

Gli avvisi di pericolo precedono gli ordini. Gli ordini di Robbie appaiono in un pannello olografico blu con il ritratto a pixel del robot. Font e testo ciano riprendono quelli della voce di Robbie nelle cutscene. Quando comunica o proietta un aiuto visivo, l’occhio si apre in un cerchio; normalmente resta socchiuso. Al completamento il bordo del pannello diventa verde e il pannello esce a sinistra. Il nuovo ordine entra da sinistra e Robbie celebra con due giri sul posto, rallentando. Robbie indica i tre cuori all’arrivo e, al primo danno, spiega che la nave completa solo il cuore parziale. Nella nave il pannello mostra la ricarica effettiva o un esempio come 1,5 → 2. I cuori vuoti restano vuoti e ferirsi non è un requisito del tutorial.

**Campo prova.** Cenere ha una propria veste visiva, distinta dai canyon, dalle piante e dalla geologia delle mappe normali. Tre piani 3D in parallasse formano una distesa di dune basse color blu ardesia. Il sole radente illumina le creste e i pochi massi semisepolti proiettano ombre lunghe sulla cenere increspata. Una fascia irregolare di pietre e detriti raccorda le dune al terreno calpestabile e lascia libere la scala e la piattaforma. Dalla superficie si vede il sole. Ocra torna visibile nello spazio durante il decollo. La stessa superficie pallida con crateri in rilievo appare nel prologo, durante il decollo e nell’icona d’origine della carta stellare. La rotta verso Ocra parte da Cenere.

**Proiezioni di Robbie.** Nel tutorial Robbie vola autonomamente verso una posizione da cui vede il bersaglio. Proietta appena arriva, anche se il giocatore si muove. Le sagome azzurre traslucide mostrano il percorso, i blocchi da scavare e i tre tratti della scala che salgono dal fondo. I tratti reali sostituiscono le sagome. Durante le azioni e gli avvisi prioritari la proiezione si sospende.

L’obiettivo è riportare a bordo almeno otto diamanti blu fisici. Robbie conferma la ricarica al rientro e termina il tutorial. I diamanti restano nel saldo. Dalla nave si può scegliere di restare oppure decollare. La Sfera risale da Cenere con i motori accesi e si ferma prima di aprire la carta stellare 2D. Il giocatore seleziona Ocra e conferma la partenza. Esc porta direttamente alla carta durante la risalita. In caso di sconfitta ricompare sulla piattaforma una riserva di blu pari a quelli persi, fino alla quota del tutorial.

## Spedizione di storia su Ocra

La seconda tappa comprende quattro gallerie asciutte collegate da pozzi. Le brecce richiedono granate normali e le risalite richiedono scale. Il raggio resta al livello 1. Jetpack, scatto, raccogli gas e costruzione di cubi sono disattivati. L’obiettivo di Ocra richiede il deposito di 100 diamanti blu. Alla sconfitta i diamanti persi vengono ridistribuiti nel livello. Le mappe della modalità libera restano disponibili separatamente.

Nella spedizione ci sono tre [Scorpiondini](atlante-fauna.html#Ocra-scorpione), due [Agavi infami](atlante-fauna.html#Ocra-agave) e due [Sputaspine](atlante-fauna.html#Ocra-sputaspine). Oltre i pozzi ai lati della nave e nella galleria ovest a 10 m, una roccia dura che vibra segnala una tana. Per stanare lo Scorpiondino basta un colpo di raggio base. Mira poi alla punta acquamarina.

Cinque sacche facoltative aggiungono deviazioni laterali e profonde con vene di diamanti. La [mappa annotata](ocra-mappa-zone.png) mostra le zone A–I e i pozzi dove costruire le scale. Si rigenera con `GODOT=/percorso/godot python3 tools/design/render-ocra-map.py` per la versione SVG.

Le zone J–Q aggiungono otto sacche irregolari con Blob Rossi e diamanti. La piattaforma sotto la Sfera è continua. Su Ocra si costruisce una scala ai lati per raggiungere la prima galleria. Nel tutorial la scala di discesa è già montata a sinistra della nave. Si scava la parete con le gemme, poi si costruisce la scala nel pozzo largo un blocco a destra per raggiungere il Blob Rosso.

La progressione prevista apre tre destinazioni dopo Viridia. Pianeti, condizioni di sblocco e tappe successive sono da decidere.

## Carta stellare e batteria galattica

**Decollo ordinario.** Quando non è prevista una scena di trama, scegli **Decolla** dalla nave su Ocra o dal laboratorio. Lo stacco mostra il pianeta grande e centrato. La camera arretra dal primo fotogramma, lentamente all’inizio e poi sempre più velocemente. La Sfera emerge dalla superficie e sale lungo una traiettoria ellittica tangente all’orbita. Il pianeta resta al centro durante la salita e poi si sposta fino a coincidere con la sua icona sulla carta. La Sfera e la sua icona seguono la stessa ellisse e mantengono orientamento, fase e velocità durante il passaggio. La sequenza dura tre secondi. Esc o Start salta alla pianificazione. In questa prova la batteria può essere scarica, il decollo non costa risorse e Indietro riapre il menu di bordo. La carta aperta dalla pausa mostra invece la nave atterrata. Su Cenere, **Decolla · Prova in orbita** permette di rientrare senza completare il tutorial. A ricarica completata il pulsante avvia il decollo narrativo verso Ocra.

**Atterraggio.** Scegli **Vai e orbita** per restare sulla carta o **Vai e atterra** per proseguire automaticamente fino alla superficie. Il trasferimento si raccorda alla traiettoria orbitale. Atterrare e decollare sullo stesso pianeta non consuma carica. La camera si avvicina al pianeta seguendo in senso inverso la transizione orbitale, con il cambio da icona a Sfera 3D sul lato nascosto e il raccordo con la discesa effettiva sulla piattaforma. Se il pianeta è quello attuale, la spedizione rimane la stessa. Esc porta all'atterraggio. La carta riproduce un brano ambient in loop.


**Simulatore giocabile.** Apri **Esc → Cambia pianeta → Carta stellare**. Usa + e −, rotella o pizzico sul trackpad per lo zoom. Trascina lo sfondo per spostarti. Le sagome con il punto interrogativo sono corpi di scenario senza rotte. Scegli una tappa con il mouse o con le frecce e Invio. Il costo in giorni luce si applica a ogni singolo salto. A ogni scalo la batteria torna piena, senza limiti al numero di viaggi. Il livello 1 copre 3 giorni luce. Distanze e livelli superiori sono valori di prova.

| Tratta | Giorni luce | Livello minimo |
| --- | ---: | ---: |
| Cenere ↔ Ocra | 3 | 1 |
| Ocra ↔ Viridia | 3 | 1 |
| Ocra ↔ Ferrum | 4 | 2 |
| Viridia ↔ Fulmen | 4 | 2 |
| Ferrum ↔ Fulmen | 4 | 2 |
| Fulmen ↔ Vulcania o Duna | 5 | 3 |

La tempesta fra Viridia e Nox e la fascia di asteroidi fra Ferrum e Brina impediscono i salti diretti in entrambi i sensi. Da Ocra si passa per Viridia o Ferrum e poi obbligatoriamente per Fulmen. Da lì si raggiungono Nox via Vulcania e Brina via Duna. Fulmen è giocabile nella Valle schermata. Dopo ogni fulmine la corrente scende nelle fratture a 7 m/s e percorre anche le scale costruite da Elio. Se il fronte lo raggiunge mentre è agganciato, anche da fermo, perde mezzo cuore e si stacca. Per evitarlo basta saltare prima del passaggio. Il bagliore residuo è innocuo.

### Fulmen · Campo abbandonato

[Guida alla discesa, incontri e pennelli](fulmen.md) · [Immagini di gioco](atlante-fauna.html#Fulmen)

Sulla mappa si incontrano i Pippilettrici, i tre modelli di Saldatore e le reti di funghi elettrici. Per provare Corazzap e Miopia Blu aggiungili dall’editor. La prima scarica insegna a leggere le scale, il recupero del jetpack resta facoltativo.

**Tempesta di Fulmen.** Il lampo è solo visivo. I tuoni lontani hanno un ritmo indipendente con intervalli casuali di 9–16 secondi. Sottoterra la corrente si sente quando raggiunge la quota di Elio. La scossa sulla scala ha un suono dedicato solo se subisce danno.

**Saldatore Pazzo · Fulmen.** Il carrello scorre su una rotaia fissata allo sfondo, attraversabile da Elio anche in mezzo a una grotta. Nell’editor, scegli la variante tra i pericoli autoctoni e clicca al centro di cinque celle libere in orizzontale. Non serve un soffitto. Il carrello fa avanti e indietro e si ferma a intervalli regolari per saldare, indipendentemente da Elio e dai fulmini. È indistruttibile. Un colpo di raggio inverte la marcia. Durante la carica e lo sparo conserva la traiettoria annunciata e inverte la marcia alla ripartenza. Un raggio continuo vale come un solo colpo. Le linee arancioni indicano la traiettoria fino al primo ostacolo. La carica dura 0,5 s per Dritto e Doppio e 0,8 s per il Pesante. Lo sparo dura 0,52 s. Il contatto solleva schegge dalla roccia e scintille dall’acciaio. Il cannello distingue i tre modelli anche a riposo.

| Modello | Attacco | Danno per sparo |
| --- | --- | --- |
| 01 Dritto | Un raggio verticale | ½ cuore |
| 02 Doppio | Due raggi diagonali divergenti | ½ cuore per raggio, 1 cuore se colpiscono entrambi |
| 03 Pesante | Un fascio largo di energia | 1 cuore |

Ogni raggio conta una sola volta per sparo. Se i due raggi colpiscono nello stesso istante i danni si sommano. Il secondo può colpire anche durante l’invulnerabilità concessa dal primo.

**TODO** Sincronizzare le reazioni delle creature autoctone con le scariche di `arcade/fulmen_storm.gd`. Definire anche come reagisce la flora e come registrarla nell’album.

**Sfondo di Fulmen.** Rocce e cristalli decorativi scorrono su un piano vicino. Campo, montagne e fulmini condividono un unico fondale.

**TODO · Cutscene di Fulmen.** Colpo di scena nella stazione abbandonata. Su Robbie si sblocca un ologramma di Nina, la figlia di Elio. Da definire cosa lo attiva, il contenuto e quanto Elio scopre del [legame tra Nina e Robbie](menu-iniziale.md).

**Campo abbandonato di Fulmen.** Nella [Valle schermata](atlante-fauna.html#Fulmen) la piattaforma di acciaio indistruttibile ha una sola apertura, a destra della nave. Dopo il primo lampo Robbie segnala il diamante viola accanto al primo esploratore, disteso a 4 m di profondità con una mano ancora sul piolo. La scheda «Scendi la scala» rimane aperta fino al primo ripiano, anche se Elio ci arriva lasciandosi cadere. Non serve raccogliere il diamante. Robbie proietta le frecce sulla scala quando resta tempo per scendere prima della prossima scarica.

**Bunker di Fulmen.** Le gallerie asciutte sono collegate da 28 scale di 3 o 4 m. I percorsi si ricongiungono sopra il bunker a 47 m di profondità. Il rivestimento di acciaio lascia un solo varco sul tetto, in corrispondenza della scala. Il secondo esploratore è seduto ai piedi della scala. Il jetpack fluttua dietro la sua schiena. Il teschio di ogni esploratore appare nella visiera quando la corrente percorre la rispettiva scala.

**Pippilettrico.** Nelle gallerie laterali, a 16 m di profondità a ovest e a 32 m a est, due colonie di dieci individui riposano appese all’acciaio. La corrente illumina le venature delle ali. Si svegliano se Elio si avvicina, se spara a un individuo o al soffitto vicino, oppure se esplode una bomba nei pressi del gruppo. Il morso accende di giallo chi attacca e costa un quarto di cuore. I morsi sono intervallati di almeno 1,05 s e le scale restano pericolose. Il raggio colpisce un bersaglio, la bomba può colpirne diversi. Le rocce proteggono dall’esplosione. Ogni vittima di una bomba lascia un’ala finché si esaurisce la riserva della colonia, condivisa tra tutte le esplosioni. Le due colonie iniziali hanno due ali ciascuna. Quando Elio torna su Fulmen dopo essere atterrato su un altro pianeta, ogni colonia torna a riposo al soffitto con il numero di individui e la riserva di ali definiti nell’editor. Entrare nella nave o passare soltanto in orbita lascia le colonie invariate. Se vedono Elio cambiare piano, seguono il varco. Nei pozzi larghi una cella ripiegano le ali e passano in fila. Devono riaprirle prima di preparare un altro morso. Dopo 2,6 s senza contatto visivo i superstiti tornano ai propri posti. Il percorso centrale evita entrambe le colonie.

**Jetpack su Fulmen.** Appena Elio ha il jetpack in vista, Robbie esclama «Un jetpack! Sembra ancora in ottimo stato!». Non compare una missione. Se Elio prosegue, Robbie glielo ricorda ogni 30 secondi su Fulmen. Il jetpack si installa al contatto anche con le bolle piene e resta disponibile fra pianeti senza occupare la cintura. Le scale consentono di tornare alla nave anche senza prenderlo. TODO · Animazione dedicata al ritrovamento. Fucile lanciabombe e aspiratore seguiranno lo stesso modello in futuro.

Cambiare il livello simulato riparte dal pianeta corrente. La prova non cambia la spedizione. Nel sandbox arcade, **Cambia pianeta** consente l’avvio diretto su ciascuna mappa. Il simulatore resta disponibile anche dalla spedizione. Acquisto e persistenza dei potenziamenti della batteria sono ancora da definire.

Nella carta aperta durante una spedizione la Sfera indica il pianeta attuale con i piedini aperti. In volo resta in orbita. Brina conserva gli anelli senza satelliti. Ombra ha un alone viola e Cenere è privo di atmosfera. Le piccole lune di Viridia, Ferrum, Nimbo e Pelagia passano davanti e dietro ai rispettivi pianeti senza proiettare ombre.

## TODO · Rifinitura grafica di tutti i mondi

- [ ] Dopo aver completato la mappa definitiva di ciascun mondo, aggiungere dettagli di contorno coerenti con il bioma. Curare in particolare pareti, bordi delle rocce e attacchi della vegetazione. Verificare in movimento che le decorazioni si distinguano dagli elementi interattivi e lascino leggibili percorsi e pericoli.

## TODO · Musica dei pianeti

- [ ] Comporre e integrare un tema musicale diverso per ogni pianeta.

## Volo pilotato · Proposta futura

La [prova nella guida](arcade.html#volo) permette di valutare i comandi e i tempi del volo assistito.

### Scegli la destinazione nella simulazione

Al computer di bordo, accanto a laboratorio e attrezzatura, apri **Rotta**. La carta stellare mostra i tre pianeti animati. Selezionane uno per vedere ambiente, pericolo caratteristico, difficoltà e condizioni di volo. Ocra è la prima destinazione suggerita. Le tratte oltre la portata della batteria restano visibili ma bloccate.

| Pianeta | Aspetto e rischio a terra | Cosa cambia ai comandi |
| --- | --- | --- |
| Ocra | Canyon dorati, quarzi e lava | Facile. Aria calma e visuale aperta. |
| Viridia | Foreste luminose e funghi a soffietto | Medio. Le spore anticipano una breve corrente laterale. |
| Nox | Acque profonde e spuntoni bioluminescenti | Medio. I fari rivelano la piattaforma nel buio. |

**Conferma di partenza.** Mostra il nome del sito di arrivo, la portata della batteria e cosa lasci indietro. Con le regole attuali, iniziare una nuova spedizione azzera il saldo, gli studi e i potenziamenti. Offri “Resta a bordo” prima del decollo. Se hai depositato tre animali e raggiunto i 50 diamanti blu cumulativi puoi anche continuare a esplorare il pianeta.

## Decolla in 3–4 secondi

Chiudi il portello e tieni premuto **Spazio** o **A sul controller**. I motori vibrano, la polvere si apre sotto i piedi del razzo e il suolo si allontana. Robbie annuncia la destinazione. Attraversando le nuvole, il cielo assume il colore del nuovo pianeta. Il passaggio conserva l’inquadratura laterale.

## Atterra in 8–12 secondi

Il razzo resta verticale. L’ombra mostra dove toccherà terra. Due luci delimitano la piattaforma. Guarda l’allineamento e usa il motore per addolcire gli ultimi metri.

| Azione | Tastiera | Controller previsto |
| --- | --- | --- |
| Spostamento laterale | A/D o frecce | Leva sinistra |
| Freno | Spazio | A |
| Assistenza di Robbie | E | View |

Robbie dà una sola indicazione alla volta, per esempio «Un po’ a sinistra!» oppure «Ora frena!». Il motore al massimo mantiene una discesa lenta. L’assistenza corregge l’avvicinamento fuori bersaglio e completa la manovra anche se lasci i comandi.

| Esito | Condizione di prova | Risposta |
| --- | --- | --- |
| Perfetto | Scarto dal centro entro 1 m e discesa sotto 2 m/s | Ammortizzatori morbidi, particelle dorate e Robbie festeggia. |
| Buono | Entrambi i piedi sulla base e discesa sotto 4 m/s | Piccolo rimbalzo e sbuffo di polvere. |
| Movimentato | Troppo veloce o fuori traiettoria | Robbie corregge gli ultimi metri e il razzo ballonzola sulle zampe. |

In ogni caso conservi cuori e carico. Il portello si apre con la sequenza già presente. I blob aspettano la prima azione dell’astronauta. Per un atterraggio perfetto sperimentare una medaglia personale per pianeta, senza gemme aggiuntive.

## Prove da fare

1. Un nuovo giocatore riesce ad atterrare su Ocra al primo tentativo. Al secondo sa cosa migliorare.
2. Una partenza e una discesa richiedono insieme meno di 20 secondi. Anche sbagliando tutto si arriva al portello.
3. Chi sceglie l’assistenza arriva a destinazione anche con il saldo a zero.
4. Nessuno subisce danni durante il passaggio dalla piattaforma al controllo dell’astronauta. La camera resta stabile.
