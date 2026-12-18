# Dalla carta stellare al primo passo

## Il pilota senza casco

![Studio 3D cartoon del pilota di fronte, di spalle e in primo piano](astronauta.png)

**Proposta visiva per le scene a bordo.** Un giovane pilota con un ciuffo ribelle, lentiggini e un sorriso un po’ spavaldo. Testa grande, guanti e scarponi esagerati. Nella cabina pressurizzata possiamo leggere la sua reazione alle battute di Robbie. Prima di aprire il portello indossa il casco. In gioco resta il modello con casco.

[![Copertina panoramica di RocketMan](rocketman-wide.png)](rocketman-wide.png)

[Copertina verticale](rocketman-poster.png). Il raggio colpisce la roccia e libera i diamanti. Le cartucce verde e fucsia sul fucile sono una scelta grafica per la copertina.

## Apertura e passaggio al gioco

**Giocabile.** La [regia](../../arcade/story/director.gd) apre nello spazio profondo. La didascalia appare in basso a destra, poi si apre il wormhole. Solo dopo l’uscita della nave la camera scopre la Luna e il piccolo pianeta blu. Segue il portello del primo livello. Spazio, Invio, Esc, A o Start saltano la scena. Ricominciare una spedizione non ripete l’apertura.

**K** apre l’editor durante il prologo o sul pianeta. Da una spedizione, **Esc** chiude l’editor e riprende la stessa partita. La freccia in alto a destra e **K** riducono o riaprono il pannello durante l’anteprima. La timeline rimane visibile sopra le sei take numerate. Clicca sul nome di una sequenza per aprire la relativa scheda e portare il cursore all’inizio. Clicca su una barra per scegliere la scheda e il fotogramma. Trascina il corpo di una barra per spostare la sequenza, oppure tira uno dei bordi per cambiarne la durata. Il secondo di arrivo della Sfera coincide con la fine dell’apertura del wormhole. La panoramica può essere ritardata dopo l’ingresso della Sfera.

| Scheda | Controlli |
| --- | --- |
| Scritta in basso a destra | Inizio e durata della scritta, camera nello spazio prima del wormhole |
| Wormhole | Inizio, durata totale, durata e curva di apertura e chiusura |
| Ingresso della Sfera | Momento di arrivo, durata dell’uscita e numero di giri completi. La Sfera viene espulsa dal wormhole a destra, raggiunge il terzo sinistro dell’inquadratura e frena. Compie due giri completi in 0,7 s nel montaggio iniziale, poi si assesta nell’orientamento di arrivo. La rotazione lenta riparte molto gradualmente sullo stesso asse e nello stesso verso dell’uscita, e prosegue durante l’inquadratura. |
| Testo dopo la Sfera | Didascalia facoltativa, voce, ritardo dopo l’assestamento e durata. La barra ha due bordi trascinabili. |
| Panoramica | Durata della rotazione della camera, angolo e sosta finale |
| Verso la Luna | Attesa, durata del volo e inclinazione della camera verso il basso. La Sfera parte dal punto d’arresto verso il centro della Luna e si rimpicciolisce già negli ultimi 5 secondi della panoramica. Parte da ferma e accelera lungo la curva. La Sfera e la Luna ricevono la luce dallo stesso sole. I motori della Sfera sono spenti nella cutscene. La camera inizia a inclinarsi nella take 06. |

Il wormhole rimane aperto per il tempo che avanza tra apertura e chiusura. La chiusura ha un risucchio con un colpo finale. La Sfera esce quando il portale è completamente aperto. **+ Battuta** aggiunge un sottotitolo indipendente al fotogramma corrente. Le battute sono numerate B01, B02 e così via. Clicca sulla barra per scegliere chi parla e scrivere il testo. Trascina il centro per spostarla o un bordo per cambiarne la durata. In scena la voce di Robbie è in azzurro e quella del Pilota in avorio. Se due battute si sovrappongono, appare la più recente. **Ripeti sequenza** riproduce in ciclo la take o la battuta selezionata. **Ripeti prologo** riproduce tutto. La **barra spaziatrice** fa Play/Pausa dal fotogramma corrente.

Il montaggio iniziale include sei take, la didascalia dopo la Sfera e le sei battute italiane. **Salva** memorizza le modifiche locali in `user://prologue.cfg` e lascia aperto l’editor. **Avvia gioco** passa all’atterraggio. Avvia il gioco con `-- --edit-intro` per aprire direttamente l’editor.

La Sfera è una monoposto con piedi laterali retrattili. Dopo il contatto dei piedini lo scafo si abbassa lungo gli ammortizzatori, finché il portello dà direttamente sulla piattaforma. Per la ripresa della Luna usiamo una camera prospettica a 42° verticali e un’orbita circolare di raggio 22.000 km con parametro gravitazionale ipotetico di 398.600 km³/s². La Luna ha raggio 6.000 km e periodo di rotazione di 24 ore. Per il corpo blu assumiamo 3.200 km di raggio e 110.000 km di distanza. La panoramica della camera scopre entrambi.

**Esc** salta la cutscene e passa direttamente al gioco. Nell’editor, il pulsante **Cutscene** apre il catalogo. Per ora è disponibile il prologo. Cambiando scena nell’editor mantieni le modifiche della sessione e la posizione del cursore.

La traccia narrativa e la simulazione si alternano. Per aggiungere una scena, registrala in `scenes` con una chiave per il titolo tradotto e lo script della scena. Lo script estende `CanvasLayer` ed emette `finished` al termine. La scena entra automaticamente nell’elenco. Per inserirla anche nella trama, chiama `request_story` con il suo identificativo. La regia accoda ogni scena una volta, aspetta la fine delle transizioni e sospende la partita fino al segnale finished o al salto. Conserva la stessa istanza della spedizione.

**Traduzione.** I nuovi testi usano chiavi comuni in [italiano](../../arcade/story/text/it.tres) e [inglese](../../arcade/story/text/en.tres). Per aggiungere una lingua, duplicare la tabella italiana, cambiare locale, tradurre solo i valori conservando i segnaposto e registrarla in [TABLES](../../arcade/story/text.gd). Per provare l’inglese aggiungere -- --lang=en al comando di avvio. Il resto di Arcade è ancora in italiano.

## Prima spedizione sulla Luna

**Giocabile.** La Luna del prologo è un avamposto di 19 blocchi di larghezza con due gallerie asciutte. Robbie assegna un ordine per volta. Si scende dalla scala della nave, si scavano i due blocchi segnati e si costruiscono tre tratti nel pozzo per salire alla galleria superiore. Il compito richiede anche la salita effettiva. Jetpack e scatto sono disattivati sulla Luna. Nella galleria superiore si incontra un solo Blob Rosso, senza fenditura né rinascita. Si usa il raggio contro di lui e si apre la breccia lanciando e detonando una bomba normale. Dietro la breccia ci sono diamanti blu e un cuore.

Gli avvisi di pericolo precedono gli ordini. Gli ordini di Robbie appaiono in un pannello olografico blu con il ritratto a pixel del robot. Font e testo ciano riprendono quelli della voce di Robbie nelle cutscene. Quando comunica o proietta un aiuto visivo, l’occhio si apre in un cerchio; normalmente resta socchiuso. Al completamento il bordo del pannello diventa verde e il pannello esce a sinistra. Il nuovo ordine entra da sinistra e Robbie celebra con due giri sul posto, rallentando. Robbie indica i tre cuori all’arrivo e, al primo danno, spiega che la nave completa solo il cuore parziale. Nella nave il pannello mostra la ricarica effettiva o un esempio come 1,5 → 2. I cuori vuoti restano vuoti e ferirsi non è un requisito del tutorial.

**Campo prova.** La Luna del tutorial ha una propria veste visiva, distinta dai canyon, dalle piante e dalla geologia delle mappe normali. Roccia grigio perla, sfondo ardesia, orizzonte basso con pochi rilievi e cielo essenziale. La stessa superficie pallida con crateri in rilievo appare nel prologo, durante il decollo e nell’icona d’origine della carta stellare. La rotta verso Ocra parte dalla Luna.

**Proiezioni di Robbie.** Nel tutorial Robbie vola autonomamente verso una posizione da cui vede il bersaglio. Proietta appena arriva, anche se il giocatore si muove. Le sagome azzurre traslucide mostrano il percorso, i blocchi da scavare e i tre tratti della scala che salgono dal fondo. I tratti reali sostituiscono le sagome. Durante le azioni e gli avvisi prioritari la proiezione si sospende.

L’obiettivo è riportare a bordo almeno otto diamanti blu fisici. Robbie conferma la ricarica al rientro e termina il tutorial. I diamanti restano nel saldo. Dalla nave si può scegliere di restare oppure decollare. La Sfera risale dalla Luna con i motori accesi e si ferma prima di aprire la carta stellare 2D. Il giocatore seleziona Ocra e conferma la partenza. Esc porta direttamente alla carta durante la risalita. In caso di sconfitta ricompare sulla piattaforma una riserva di blu pari a quelli persi, fino alla quota del tutorial.

## Spedizione di storia su Ocra

La seconda tappa comprende quattro gallerie asciutte collegate da pozzi. Le brecce richiedono granate normali e le risalite richiedono scale. Il raggio resta al livello 1. Jetpack, scatto, raccogli gas e costruzione di cubi sono disattivati. La ricarica richiede 50 diamanti blu al rientro. In caso di sconfitta i blu persi ricompaiono vicino alla nave. Le mappe della modalità libera restano disponibili separatamente.

Cinque sacche facoltative aggiungono deviazioni laterali e profonde con vene di diamanti. La [mappa annotata](ocra-mappa-zone.png) mostra le zone A–I e i pozzi dove costruire le scale. Si rigenera con `GODOT=/percorso/godot python3 tools/design/render-ocra-map.py` per la versione SVG.

Le zone J–Q aggiungono otto sacche irregolari con Blob Rossi e diamanti. La piattaforma sotto la Sfera è continua. Su Ocra si costruisce una scala ai lati per raggiungere la prima galleria. Nel tutorial la scala di discesa è già montata a sinistra della nave. Si scava la parete con le gemme, poi si costruisce la scala nel pozzo largo un blocco a destra per raggiungere il Blob Rosso.

La progressione prevista apre tre destinazioni dopo Viridia. Pianeti, condizioni di sblocco e tappe successive sono da decidere.

## Carta stellare e batteria galattica

**Simulatore giocabile.** Apri **Esc → Cambia pianeta → Carta stellare**. Usa + e −, rotella o pizzico sul trackpad per lo zoom. Trascina lo sfondo per spostarti. Le sagome con il punto interrogativo sono corpi di scenario senza rotte. Scegli una tappa con il mouse o con le frecce e Invio. Il costo in giorni luce si applica a ogni singolo salto. A ogni scalo la batteria torna piena, senza limiti al numero di viaggi. Il livello 1 copre 3 giorni luce. Distanze e livelli superiori sono valori di prova.

| Tratta | Giorni luce | Livello minimo |
| --- | ---: | ---: |
| Ocra ↔ Viridia | 3 | 1 |
| Viridia ↔ Nox | 4 | 2 |
| Ocra ↔ Nox | 5 | 3 |

Prova a tornare più volte da Viridia a Ocra. Al livello 1 Nox resta fuori portata. Al livello 2 la raggiungi passando da Viridia. Al livello 3 puoi saltare direttamente da Ocra. Cambiare il livello simulato riparte dal pianeta corrente. La prova non cambia la spedizione. Nel sandbox arcade, **Cambia pianeta** consente l’avvio diretto su ciascuna mappa. Il simulatore resta disponibile anche dalla spedizione. Acquisto e persistenza dei potenziamenti della batteria sono ancora da definire.

## Volo pilotato · Proposta futura

La [prova nella guida](arcade.html#volo) permette di valutare i comandi e i tempi del volo assistito.

## Scegli la destinazione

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
