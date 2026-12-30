# Spedizioni arcade · Gas, bolle e pericoli

[Animali e poteri](ocra-poteri.md) · [Mappe arcade](../../arcade/sites.gd) · [Regole della spedizione](../../arcade/rush.gd) · [Catalogo dei pericoli](hazards.md)

## La scelta al ritorno

Su Ocra, a est della scala, trovi una nube verde. La aspiri per aprirti la strada. Ora hai una bolla, il tuo unico posto è occupato e hai qualche diamante a rischio. Quanto vuoi spingerti oltre prima di metterli al sicuro? Puoi avvicinarti alla nube per completare la bolla o rientrare con una raccolta parziale. Quando hai abbastanza gas puoi investire 2 diamanti blu in una bomba oppure risparmiare per lo studio del prossimo animale.

**Punto di partenza giocabile.** Le spedizioni hanno già scavo, nubi contaminanti, pozze acide, cascate per lavarsi, blob, obiettivi e compagni diversi a seconda della tappa. Un animale nuovo viaggia in bolla fino al portello. Lo studio costa 5 diamanti blu e rivela il potere. Solo i compagni selezionati volano al seguito e conferiscono abilità. Il [README](../../README.md) descrive i comandi e le funzioni disponibili.

**Obiettivo della prova.** Rendere il viaggio di ritorno una scelta breve e interessante. Ogni spedizione deve restare completabile con la capacità iniziale, anche dopo aver usato tutte le bombe a gas.

## Tane dei blob nel prototipo arcade

I blob sono anomalie di energia del pianeta. Il colore e la forma indicano [come attaccano e come affrontarli](ocra-blob.md). Il nucleo anticipa cosa lasceranno.

I blob che incontri all’atterraggio sono già usciti dalle tane. Ogni foro triangolare nella roccia può ospitare una famiglia alla volta.

Ogni blob ha il **50% di probabilità** di contenere una gemma. Tutte le specie usano la distribuzione di colori del pianeta. Quando un Corallo si divide, l’eventuale gemma passa a un solo figlio. Il diamante viene liberato alla sconfitta del portatore finale. Il vortice indica un nucleo vuoto. Rientrare alla nave o morire lascia invariato il contenuto dei blob vivi.

Ogni nascita ha un proprio sorteggio. Ogni famiglia sconfitta assegna 75 punti. Le gemme valgono da 1 a 5 diamanti blu e assegnano 10 punti per diamante blu equivalente. Consulta le [probabilità e le rese](arcade.html#gemme).

La tana riposa per 12 secondi di gioco. Quando l’esploratore è in vista tra 3 e 8 metri e il dislivello resta entro 4,5 metri, si sentono dei rumori e cadono poche schegge. Il blob esce piccolo, si gonfia di colpo e fa due rimbalzi. Durante questi 1,5 secondi resta innocuo. Avvicinarsi troppo o interrompere la visuale annulla la nascita. Il preavviso successivo riparte per intero. Al portello, sulla scala fissa e sotto il getto di una cascata le tane restano inattive. I blob già usciti continuano a muoversi.

Per bloccare una nascita puoi coprire la crepa con un cubo azzurro o allagarla. Per i blob terrestri puoi anche scavare via l’appoggio. Le [mappe](../../arcade/sites.gd) definiscono la tana di ogni blob.

**Prova su Ocra.** Scava a destra della prima scala e sconfiggi il blob verde e il blob viola. Raccogli il gas. Rientra alla nave e ridiscendi. Dall’ingresso della camera osserva la fessura in alto a destra, poi prova a coprirla durante il preavviso.

**Idea futura.** Il Mimetic potrebbe permettere di passare inosservati durante il trasporto. Per provarlo servirà decidere quali azioni interrompono il camuffamento.

## Regole del prototipo giocabile

**Granate e contraccolpo.** Una granata normale colpisce anche il pilota se si trova entro il raggio di scavo più mezzo metro e senza rocce di protezione. Il danno aumenta con la vicinanza, da un quarto di cuore fino a un cuore. Il pilota perde il 20% dei diamanti fisici in viaggio, almeno uno se ne trasporta e al massimo otto. Volano nella direzione opposta all’esplosione e sono recuperabili dopo 0,8 secondi. Su Cenere il danno massimo è mezzo cuore e può cadere al massimo un diamante. Robbie reagisce con «Hey, stai cercando di ucciderti? O di fare fuori me?».

**TODO · Robbie prende in carico i ritrovamenti.** Quando raccogli un gadget, una creatura o un ingrediente, mostra Robbie che aggancia la bolla e conferma con un gesto o una breve battuta che la porterà alla nave. Distingui la raccolta dal deposito al portello.

**TODO · Teletrasporto d’emergenza di livello 1.** Rendere il rientro sempre disponibile, anche in acqua, senza jetpack o a cariche esaurite, per evitare di restare intrappolati. Prima della scelta mostrare il costo. Elio perde tutto il carico in viaggio e tutti i diamanti che porta con sé. Ridistribuire i diamanti nel livello.

Robbie si posiziona sopra la testa di Elio e lo smaterializza con un cono di luce blu. Poi sparisce con un pop e uno sbuffo di fumo. La camera scorre fino alla nave e si ferma. Robbie riappare e rimaterializza Elio con lo stesso cono. Verificare anche la fuga da una pozza chiusa. Il prototipo attuale usa ancora il gadget a cariche con recupero del carico.

**TODO · Teletrasporto alla nave con carico.** Creare un effetto di smaterializzazione ispirato a Star Trek. Fasci verticali di luce e particelle luminose scompongono il pilota e le bolle in viaggio. Al portello le particelle si ricompongono fino a rendere di nuovo visibili il pilota e il carico. Se il richiamo si interrompe, la tuta torna subito visibile.

**TODO · Reazione e statistiche.** Aggiungere un'animazione del pilota scagliato all'indietro, con atterraggio sul sedere e risistemazione. Prevedere la statistica umoristica «Bomba in faccia», contando i colpi subiti dalle proprie granate.

| Fase | Azione e risultato | Feedback |
| --- | --- | --- |
| Scegliere | Seleziona l’aspiratore con B. Il colore dipende dalla nube inquadrata. Le quattro cariche sono riservate alle bombe normali. | L’imbuto si apre e il cono indica la zona raggiungibile. |
| Aspirare | Tieni premuto il fuoco e segui la nube. Lo strumento preleva solo gas naturale in vista. Da vicino riempi la bolla più in fretta. La nube sporca la tuta solo se la tocchi col corpo. | Il vortice prende il colore della nube. La percentuale sulla bolla e sull’aspiratore indica quanto hai raccolto. |
| Trasportare | Ogni gadget, animale appena raccolto o boccetta di gas occupa una bolla. Gli ingredienti dello stesso tipo viaggiano insieme in una sola bolla. Cristalli, compagni già studiati in squadra e bombe pronte hanno contatori propri. | Piccolo riquadro con posti occupati e contenuto. Anche con tutti i posti occupati puoi completare una bolla con gas dello stesso colore. Al 100% la bolla si chiude. Rilascia e premi di nuovo per iniziarne un’altra. Se manca spazio il gas rimane nella nube. |
| Depositare | Entra nella nave. Alla chiusura del portello, il carico e i cristalli passano a bordo e tutti i posti si liberano. Le quantità dello stesso colore si sommano tra più rientri. | Riepilogo di cristalli, animali e gas depositati. Le abilità da studiare restano nascoste. |
| Preparare | Nel laboratorio scegli il colore e conferma. **1 bolla al 100% + 2 diamanti blu → 1 bomba a gas dello stesso colore.** | Il laboratorio indica quanto gas manca. Se il gas o i diamanti blu sono insufficienti, il saldo resta intatto. Il gas avanzato rimane in deposito. |
| Usare | Seleziona la bomba preparata e lanciala. La nube si dissolve in 4 s e non si può aspirare. | Il colore della nube mostra quale gas è stato liberato. |

**Esempio su Ocra.** La prima nube verde contiene il 100% di una bolla. Se raccogli il 60%, il 40% residuo si ridistribuisce. Puoi aspirarlo subito o dopo il rientro. Se raccogli invece un altro 60% di verde con un solo posto, completi la bolla e lasci il 20% nella nube. Il verde e il viola restano separati.

**Completamento.** Cenere richiede 8 blu alla prima visita e Ocra ne richiede 100. Nelle spedizioni libere servono 50 blu equivalenti depositati e tutti i compagni locali consegnati. Su Viridia vive Echofin, su Ferrum Mossback. Fulmen non ha compagni da consegnare. Il totale depositato misura l’obiettivo. Il saldo disponibile paga le spese. Con 48 diamanti blu già confermati e un diamante verde appena raccolto, hai **1 cristallo a rischio** del valore di **2 diamanti blu**. Raggiungi 50/50 al rientro. Spendere 2 diamanti blu in laboratorio dopo il deposito lascia intatto il 50/50.

**Sconfitta.** Alla perdita dell’ultimo cuore il riepilogo indica la causa. Riparti a bordo sullo stesso pianeta. Perdi le bolle in viaggio e i cristalli temporanei raccolti dall’ultimo deposito. I cristalli persi scompaiono definitivamente. Gli animali in viaggio tornano alle tane. A bordo restano i depositi precedenti, gli studi e i potenziamenti. Durante il gioco la GUI mostra sempre quanti cristalli rischi di perdere.

**Potenziamenti.** Il laboratorio mostra il livello attuale e l’effetto dell’acquisto successivo. La prima bolla è gratuita. A bordo seleziona le bolle in alto per sbloccare la seconda con 5 diamanti blu equivalenti e la terza con 10. Il potenziamento dell’aspiratore aumenta la portata da 2 a 2,35, 2,70 e 3,05 metri e allarga il cono da 40° a 44°, 48° e 52°. Il raggio delle bombe normali ha un potenziamento separato. L’Officina riduce i tempi di ricarica. Mossback aumenta il raggio di scavo anche al massimo livello. La [mappa di produzione](mappa-produzione.md) riporta i prezzi di prova.

## TODO · Potenziamenti armi

- [ ] **Raggio · Scarica a catena.** Al livello 1 ogni impulso deve colpire un solo blob. Riservare a un potenziamento la scarica secondaria già attiva nel prototipo, che può raggiungere un secondo blob entro 3,15 m dal primo. La traiettoria verso il secondo bersaglio deve essere libera sia da Elio sia dal primo blob. Livello di sblocco e costo da definire.

## Selezione, mira e lancio

Clicca un’icona o premi **1** per il raggio, **2** per la bomba normale, **3** per l’aspiratore, **4** per la bomba verde e **5** per la viola. Premi **B** per passare allo strumento successivo. Nel laboratorio puoi personalizzare l’ordine del ciclo. La sequenza iniziale è **raggio → lanciabombe → aspiratore → bomba a gas verde → bomba a gas viola**. Le ultime due entrano nel ciclo quando prepari la rispettiva bomba.

Con il raggio tieni premuto il **clic sinistro** o **X sul pad** per scavare a impulsi. Con il lanciabombe e le varianti, tieni premuto lo stesso comando, regola la mira mentre la barretta si riempie e rilascia per lanciare. La bomba descrive un arco e può rimbalzare sul terreno.

- **Normale.** Premi **Q** per farla esplodere, anche mentre è in volo. Puoi aspettare il rimbalzo per raggiungere una parete oltre uno spigolo.
- **Aspiratore.** Tieni premuto il **clic sinistro** o **X sul pad**. Puoi muoverti e usare il jetpack. Il gas entra nella bolla che segue Robbie. Puoi interrompere il flusso per difenderti o cambiare angolo. Sott’acqua l’aspiratore si ferma.

  Al bordo del cono puoi raccogliere circa il 30% al secondo. A distanza ravvicinata puoi arrivare al 55%. Segui il bordo della nube mentre si ritira e ondeggia. Puoi tenere premuto fino al 100% restando fuori. Sporello protegge la tuta e il filtro rallenta la contaminazione.
- **Bomba a gas verde o viola.** Il lancio consuma una bomba preparata. All’atterraggio esplode e libera per quattro secondi una nube che si ferma contro la roccia. L’aspiratore raccoglie solo il gas naturale. Su Nox il gas viola fa afflosciare il fungo a soffietto, anche durante il gonfiore. Gli animali e i blob continuano a muoversi normalmente.

### Movimento al lancio

Il braccio arretra al lancio. Quando una bomba normale rimbalza, gli oggetti vicini sobbalzano. Allo scoppio, il primo mezzo metro oltre il raggio di scavo rientra ancora nella zona di danno per i blob. Nel metro successivo i blob superstiti vengono spinti via. Le pareti presenti al momento dello scoppio riparano anche se poi cedono.

Il colpo sposta diamanti e attacchi dei blob. Gli animali selvatici reagiscono con una spinta più leggera. Le nubi ondeggiano conservando tutto il gas. Il carico segue la tuta e le bolle conservano la percentuale. Il flusso dell’aspiratore attira i diamanti nel cono e può trascinare il blob volante viola verso il giocatore.

### Regole di controllo da provare

| Situazione | Comportamento proposto | Motivo |
| --- | --- | --- |
| Strettoia o scavo in verticale | Un tocco breve posa la bomba ai piedi. Tenere premuto aumenta la gittata fino al massimo, dove la barra resta ferma. | Conservare la precisione dello scavo di una singola cella e dare tempo per mirare. |
| Mira in movimento | Puntatore o levetta destra dirigono il tiro. Un tratteggio mostra l’arco e il primo rimbalzo con la stessa gravità del lancio reale. | Permettere di tirare dietro uno spigolo e prevedere il ritorno della bomba. |
| Urto su roccia | La bomba perde slancio a ogni impatto e si ferma dopo pochi rimbalzi. Un piccolo lampo indica il contatto. Aggiornare l’arco se cambia il terreno. | Evitare rimbalzi infiniti in un pozzo largo una cella o fughe attraverso la roccia. |
| Cambio strumento, pausa o portello | Annullare la carica senza spesa e attendere una nuova pressione. Con Shift e clic la costruzione ha la precedenza. | Evitare lanci alla chiusura del menu o quando si costruisce una passerella. |
| Immersione | Rendere disponibile subito la bomba normale. Far vedere la gittata ridotta nell’acqua. All’emersione ripristinare lo strumento precedente e attendere un nuovo comando. | Conservare l’uscita dai pozzi anche se si entra in acqua con il raggio selezionato. |
| Raccolta e carico pieno | Bloccare il flusso a carico pieno, salvo per completare una bolla del colore giusto. | Lasciare la scelta fra portare gas e tenere spazio per un animale. |
| Ultima bomba a gas | Saltare il colore esaurito fino alla conversione successiva, conservandone la posizione personalizzata. | Evitare selezioni a vuoto e mantenere stabile l’ordine scelto a bordo. |

## Accorgimenti da verificare

**Fonti finite.** Aspirare solo nubi naturali. Escludere acido liquido, scie dei blob, cortine del lago ed effetti delle bombe già usate. Così ogni bolla ha una provenienza chiara. Il filtro di Sporello protegge il portatore lasciando disponibile la nube.

**Risorse dopo una sconfitta.** Verificare che il Radar ritrovi gli animali perduti e che un nuovo incontro eviti di duplicare il premio. Provare più sconfitte consecutive e misurare quanti diamanti blu restano ottenibili sul pianeta. Se la somma dei depositi e dei cristalli ancora disponibili scende sotto 50, segnalarlo come blocco della spedizione. Verificare anche la spesa di diamanti blu per i cubi, così ogni cristallo ha una sola destinazione.

**Popup in stile GdR.** Mostrare una sola scheda breve per evento con icona, nome e conseguenza. Esempi di testo in gioco sono «Gas verde · 1/1», «Carico pieno · Torna alla nave», «Bolla viola −1 · diamanti blu −2 · Bomba viola +1» e «Luccivola è tornata alla tana». Lasciare visibili il personaggio, la mira e gli avvisi di ossigeno. Riservare i dettagli alle schede della nave.

## TODO · Pilotare Robbie nei dungeon

La [scheda delle strettoie](manuale-lavoro.html#strettoie) sviluppa questa proposta per la campagna. Solo Robbie attraversa il condotto. Oltre il passaggio, una presa permette di [giocare con Nina](manuale-lavoro.html#nina). Vedi anche le [prove di richiamo](manuale-lavoro.html#recupero).

- [ ] Dopo un potenziamento di Robbie, permettere al giocatore di passare dall’astronauta al robot e di volare nelle gallerie. Livello e costo da decidere.
- [ ] Creare aree con un unico accesso tra rocce indistruttibili. Il condotto è troppo stretto per l’astronauta. Provare una sezione alta un blocco, percorribile solo da Robbie.
- [ ] Nel primo dungeon di prova, lasciare l’astronauta in una nicchia sicura e far raggiungere a Robbie un interruttore che apre una scorciatoia. Prevedere il richiamo anche se il percorso si chiude. Verificare che prima dello sblocco si possa completare la spedizione.

## Album degli incontri e radar

In pausa, l’album mostra i tipi incontrati, il pianeta della prima scoperta e il totale. Le voci ignote restano coperte. Per registrare un incontro occorre arrivare entro 10 cm dal corpo con visuale libera. Vale anche il contatto quando l’animale entra nella bolla. I blob in formazione e l’uovo ancora chiuso non sbloccano Pepe. Per la lava valgono la bocca e la colata, per i funghi elettrici il cappello. Scavare, scansionare o sparare da lontano non basta. L’album resta sul dispositivo tra vite, pianeti e spedizioni.

Il Radar indica solo animali già incontrati. **Predisposizione per il menu futuro.** Dal livello 2, il codice permette di selezionare una singola voce scoperta, compresi avversari e ostacoli. Mostra fino ai tre esemplari più vicini, con distanza in metri in linea retta. I funghi si contano singolarmente e per la lava si misura la distanza dalla sorgente. La selezione manuale sarà aggiunta nel menu.

## Segnali in gioco

Robbie mostra i suggerimenti e i commenti in un fumetto bianco rettangolare con angoli leggermente arrotondati, collegato alla testa. Durante il dialogo una piccola bocca animata appare sul suo schermo. I task e la loro celebrazione usano il pannello olografico compatto, con il ritratto di Robbie e il testo essenziale. Su Ocra il contatore dei diamanti nel portafoglio indica la raccolta corrente. Su Cenere il pannello rimane aperto. Sugli altri pianeti ogni task si richiude dopo cinque secondi in una linguetta con il progresso, cliccabile per riaprire o richiudere. Più task si impilano verticalmente sotto le armi. Il casco, i cuori e gli strumenti sono in alto a sinistra. Il portafoglio in alto a destra mostra le quantità fisiche dei cinque colori.

La tuta contaminata emette un mantello di fumo verde o fucsia che avvolge il corpo, con nove sprite riutilizzati, volute sfasate, deriva durante la corsa e intensità proporzionata alla contaminazione. Il fumo si contrae nei cunicoli e scompare al lavaggio. La contaminazione è indicata dal bordo colorato del pannello dei cuori, senza barra percentuale. Il malus specifico dell’acido sarà definito in una prova successiva. Robbie alterna battute sulla tuta quando il pilota rimane sporco, con almeno 50 secondi tra una battuta e l’altra. Il primo contatto e le battute successive indicano la fonte di pulizia più vicina in linea retta tra nave e cascate d’acqua. Il radar indica la stessa destinazione. Gli avvisi urgenti hanno priorità.

Robbie annuncia ogni nuova voce una volta. Si prende gioco dell’astronauta anche in pericolo. Al 30% di aria chiede «Mi han detto che per voi umani respirare è abbastanza importante. Che ne dici di riemergere?». La battuta cambia a ogni immersione critica. A zero passa all’allarme diretto.

Il lanciabombe resta color metallo per la bomba normale, riconoscibile dalla miccia. Con una bomba verde o viola la fascia si illumina di verde o fucsia. La scorta di ciascun tipo è sotto la sua icona.

Robbie dà la precedenza all’ossigeno in esaurimento e poi al primo contatto con una sostanza. Riprende la spiegazione delle bolle quando il pericolo è passato. Ricorda i consigli già letti durante la spedizione anche se perdi una vita. Se esaurisci l’aria o tenti di raccogliere qualcosa a carico pieno, torna ad avvisarti.

La cascata pulisce la tuta sul posto. Quando rientri dal portello, la nave la lava gratis e ripristina la spinta normale del jetpack. A bordo recuperi solo la parte mancante del cuore già iniziato. Con 1½ cuori arrivi a 2, con 2 resti a 2. La cascata non cura.

## Effetti da scegliere dopo la prova

Le seguenti idee sono alternative da discutere. Il primo giro serve a valutare raccolta, trasporto, conversione e lancio. Le interazioni nelle tabelle dipendono da una scelta successiva.

| Bersaglio | Verde · Richiama e stimola | Viola · Calma e rallenta |
| --- | --- | --- |
| Rocce | Su una nuova roccia porosa germoglia una pianta elastica che ti fa saltare più in alto. | La pietra ordinaria si ammorbidisce durante la nube. Basta un impulso del raggio base per scavarla. |
| Animali | Luccivola e Mossback si avvicinano alla nube se possono raggiungerla nel loro habitat. | Echofin rallenta la fuga. Per catturarlo devi comunque raggiungerlo con una bolla libera. |
| Blob | I piccoli del Corallo inseguono la nube. Puoi attirarli in una nicchia prima di risalire. | Dimezza la velocità dei blob nella nube e interrompe la carica dell’Elettrico. Il contatto resta pericoloso. |
| Tane | Il richiamo interessa solo i blob già usciti. Anticipare le nascite faciliterebbe la raccolta ripetuta di gemme. | La tana resta inattiva per 15 secondi, abbastanza per rientrare con il carico. |
| Piante e funghi | Interazione con l’agave da definire. | Il gas viola calma il fungo a soffietto. |

Prima prova con una bolla piena sulla via del ritorno. Confrontare il richiamo del Corallo e l’interruzione della scarica elettrica. Le pareti fermano il richiamo. I varchi del lago, la breccia, la base e il nucleo conservano le proprie regole. Su Abisso, dove il gas naturale è solo viola, la cattura deve restare possibile senza esca verde.

## Tornare su Ocra

**Obiettivo di design.** Raccogli più diamanti possibile per finanziare i viaggi verso i pianeti successivi. Alla prima discesa intravedi le gemme dietro la roccia compatta. Quando ottieni il fucile di livello 2 (Raggio II), torna a scavare quelle vene per raggiungere le destinazioni più lontane.

**Oggi in spedizione** la consegna alla nave richiede 100 diamanti blu. La batteria limita i viaggi. I costi futuri e la difficoltà restano da tarare.

- [ ] Distribuire molte pareti di roccia compatta nelle diramazioni. Mostrare una prima tasca vicino alla superficie e riservare le camere più ricche alle gallerie profonde. Verificare che raggio base, bomba ordinaria e scatto non aprano scorciatoie. Il Raggio II rompe la parete in tre impulsi.
- [ ] Lasciare accessibili Luccivola, il primo decollo e lo sblocco del Raggio II con le risorse inizialmente raggiungibili. Garantire la possibilità di rientrare su Ocra. Tarare una tratta successiva perché richieda i filoni del ritorno anche a chi ha ripulito la prima zona.
- [ ] Provare due visite senza contare esche o ricompense casuali. Verificare il saldo a un diamante dalla soglia, il rientro e la persistenza delle vene già svuotate. Prevedere un recupero se si spendono troppe gemme prima del volo.
- [ ] Definire a parte la flora innocua di Ocra, le reazioni, la scoperta nell’album e i pennelli dedicati. Agave infame e Sputaspine appartengono ai pericoli autoctoni.

## Ricompense di Ocra

**In gioco oggi** puoi ottenere una nube verde petrolio colpendo il pungiglione dello Scorpiondino. Le piante si possono aggirare, ma non ancora uccidere. Le icone qui sotto mostrano le ricompense previste per una visita successiva. La prima partenza deve restare possibile senza gas.

| Icona | Pericolo autoctono | Come ottieni la ricompensa | Destinazione |
| --- | --- | --- | --- |
| ![Diamante giallo](../../assets/ui/items/blob_gold.svg) | [Agave infame](atlante-fauna.html#Ocra-agave) | Uccidi la pianta e raccogli un solo diamante giallo. L’esca rimane falsa. | Saldo dei diamanti. Valore da bilanciare. |
| ![Spine](../../assets/ui/items/sputaspine_spines.svg) | [Sputaspine](atlante-fauna.html#Ocra-sputaspine) | Raccogli le spine dopo la morte della pianta, anche se ha appena sparato. | Ingrediente per bombe. Quantità da stabilire. |
| ![Gemma del pungiglione](../../assets/ui/items/scorpiondino_tip.svg) | [Scorpiondino](atlante-fauna.html#Ocra-scorpione) | Se una bomba a gas lo uccide, recuperi la punta integra. Lo Scorpiondino non esplode e non libera gas verde petrolio. | Ingrediente per bombe. Il saldo dei diamanti resta invariato. |

**La scelta di Elio.** Se ti serve gas verde petrolio, mira alla punta con il fucile. Se vuoi la gemma, spendi una bomba a gas. La prima bomba deve poter essere costruita senza la gemma. Restano da scegliere il gas efficace e le ricette che useranno i due ingredienti.

**Lettura visiva.** In Godot il pungiglione è verde petrolio (`#176A70`) con un riflesso acquamarina, come l’icona della gemma. Verificare che si distingua dalle spine dritte d’avorio e dai diamanti anche in galleria, mentre la coda si muove.

**Prove da fare quando la raccolta sarà giocabile**

- Toccare l’esca e tornare sul pianeta dopo aver eliminato l’Agave. Verificare che la stessa pianta non paghi due volte e confrontare il premio con il costo di un viaggio.
- Lasciare che lo Sputaspine spari più volte. Solo la morte deve generare una raccolta, anche durante la ricrescita.
- Colpire lo stesso Scorpiondino con raggio e gas a breve distanza di tempo. Solo il colpo fatale determina l’esito. Controllare che non si ottengano insieme nube e gemma.
- Depositare entrambe le tipologie di ingredienti al portello. Solo il diamante dell’Agave deve aumentare il saldo.

## Pericoli giocabili e proposte

La mappa di spedizione di Ocra contiene sette incontri, tre Scorpiondini, due Agavi infami e due Sputaspine. Nell’editor li trovi in **Pericoli autoctoni**. [Ferrum](ferrum.md) ha tre pericoli autoctoni, il Cristallo baionetta, Rimbombo e il Cirripede. Nox ospita il fungo a soffietto. I funghi elettrici sono esclusivi di Fulmen. Abisso è la mappa dell’editor con gli spuntoni di fondale. Bolle di gas, sacche di liquidi, cascate pulisci-tuta e cascate di lava sono elementi ambientali trasversali. Il getto di Ferrum è un esempio riutilizzabile su altri pianeti. Su [Viridia](viridia-proposta.md) sono presenti i tre pericoli della foresta. Per [Fulmen](fulmen.md) distingui i gruppi già distribuiti dalle prove in editor. Il primo attraversamento deve funzionare con equipaggiamento iniziale e senza gas. I segnali usano forma, movimento e suono per distinguersi anche al buio.

**Ocra · [Agave infame](atlante-fauna.html#Ocra-agave) · Godot · est a 4 m e ovest a 23 m.** L’esca al centro della rosetta usa lo stesso disegno, gli stessi riflessi e la stessa oscillazione dei diamanti gialli veri. Un filo sottilissimo la collega al cuore della pianta.

**Grafica approvata · fotogrammi Godot della prova in superficie**

| Esca fra le gemme vere | Presa |
|---|---|
| ![Esca](agave-esca.png) | ![Presa](agave-presa.png) |
| **Risucchio** | **Sputo** |
| ![Risucchio](agave-risucchio.png) | ![Sputo](agave-sputo.png) |

**Attacco.** Puoi sfiorare le foglie e prendere le gemme vere. Quando tocchi l’esca, due delle sei foglie si incrociano sotto la visiera con uno schiocco. La presa dura mezzo secondo e non si può interrompere. Lo stelo serpeggia sopra il casco e risucchia due quarti di cuore, uno a metà stretta e uno allo sputo. Elio si divincola e scuote la pianta, sollevando polvere e frammenti vegetali. Poi l’agave ti sputa verso il lato da cui sei arrivato. Se una parete blocca lo sputo, la pianta ti libera sul posto.

**Radici dell’Agave.** Le radici tengono insieme i due blocchi in verticale sotto la pianta. Finché è viva, né il fucile né lo scatto né le bombe possono romperli. Alla sua morte ogni blocco recupera la resistenza del proprio materiale. Nel prototipo la pianta non si può ancora uccidere. Per passare, scava di lato o sotto il secondo blocco.

**Riarmo.** Durante la stretta uno stelo arcuato solleva l’esca sopra il casco. Dopo lo sputo la riporta al centro in 0,38 secondi. L’agave si riarma solo dopo il rientro e quando Elio si è allontanato. Il magnete e Robbie ignorano il falso diamante. L’esca non entra nello zaino e non conta per le riparazioni.

![Diamante giallo](../../assets/ui/items/blob_gold.svg) **Diamante giallo · in progetto.** Un solo diamante alla morte, nessun ingrediente. Premio provvisorio da bilanciare. Toccare l’esca fa scattare la trappola e non paga.

- [ ] **TODO · Come eliminare l’Agave e ottenere il diamante giallo?** Valutare una bomba a gas. Confrontare il costo della bomba con il valore del premio. Controllare che i ritorni su Ocra non rendano troppo facile finanziare i viaggi.

**Prova.** Piazza due diamanti veri vicino alla pianta lasciando spazio per raccoglierli senza toccare l’esca. Passa davanti all’agave da entrambi i lati e raccogli le gemme anche con il magnete. Il saldo deve includere solo quelle vere. Prendi l’esca e resta fermo. Verifica un solo morso e saldo invariato. Allontanati e torna davanti alla pianta. Il secondo morso deve aspettare una nuova presa.

**Ocra · [Scorpiondino](atlante-fauna.html#Ocra-scorpione) · Godot · due tane in superficie, una oltre ciascun pozzo ai lati della nave, e una a ovest a 10 m di profondità.** La tana occupa un normale blocco di roccia dura che richiede due colpi di raggio base. Prima del primo colpo ha le stesse dimensioni, la stessa superficie e le stesse venature dei blocchi vicini. Nessuna crepa speciale lo tradisce.

**Come riconoscerlo.** Le placche di arenaria dorata coprono il corpo senza occhi. Le chele si muovono su giunti color bronzo. Cerca il riflesso acquamarina in fondo alla coda segmentata e mira lì. La puntura toglie tre quarti di cuore.

**Editor di Ocra.** Scegli **Pericoli autoctoni → Scorpiondino**. Clicca direttamente sul blocco di **roccia dura**. La cella subito sopra deve essere libera. Per modificare la tana usa prima **Togli pericolo**.

![La coda cerca alla cieca](scorpiondino-sonaglio.jpg)

![Il balzo fuori dalla tana](scorpiondino-uscita.jpg)

![La puntura](scorpiondino-attacco.jpg)

**Due Scorpiondino insieme.** Possono attaccarti nello stesso momento. La prima puntura ti protegge per 1,8 secondi da altri danni. In fuga scelgono tane distinte, solo in rocce integre da due colpi di fucile di livello 1. Se blocchi le uscite e resti vicino e in vista, ciascuno può contrattaccare prima di riprovare la fuga.

**Uscita dalla tana.** Al primo colpo la pietra si incrina e senti il sonaglio. Per 0,35 secondi la coda frusta l’aria alla cieca. La punta verde petrolio è vulnerabile anche in movimento. Poi lo Scorpiondino sfonda la tana in uno spruzzo di schegge e terriccio.

**Combattimento e fuga.** Da vicino hai un secondo dal primo avviso per schivare o colpire la punta. Se lo stani da oltre 2 m, ti insegue appena esce. Prepara il primo affondo in 1,5 secondi, senza contare i salti. Se Elio resta entro 6,7 m, Scorpiondino lo insegue lungo la galleria alla velocità del ragnetto e tenta altre due punture. Segui il sonaglio. Negli ultimi 0,3 s di ogni inseguimento blocca la mira e puoi schivare. Il pungiglione arriva a 2 m. Dopo il terzo affondo cerca una tana. Se alla fine di un affondo Elio dista almeno 6,7 m, la fuga inizia prima.

**Avvertimento.** Entro 2,5 m, se la visuale è libera, la pietra vibra e si sente il sonaglio breve. Il segnale si riattiva oltre 3,5 m. Dopo un secondo di sosta sulla tana la roccia trema e il sonaglio aumenta di volume. Se Elio resta sul blocco per un altro secondo, emerge la coda e parte il normale preavviso di un secondo. Scendere prima che emerga annulla il risveglio.

**Movimento.** Scorpiondino si gira verso Elio e avanza a scatti. Blocca la mira negli ultimi 0,3 s prima della puntura. Puoi passargli alle spalle.

![Gemma del pungiglione](../../assets/ui/items/scorpiondino_tip.svg) **Gemma del pungiglione · in progetto.** Se lo uccidi con una bomba a gas, lo Scorpiondino non esplode e lascia la punta integra come ingrediente. Nessuna nube verde petrolio. Con il raggio ottieni la nube, senza gemma. L’icona riprende il verde petrolio e il riflesso acquamarina del pungiglione già visibile in gioco.

**Prova giocabile · Rotolamento.** Colpisci la corazza con il raggio. Lo Scorpiondino si chiude a palla e rotola nella direzione del colpo. Si ferma contro i muri e cade se manca il terreno. Quando si rialza senti il sonaglio e parte il contrattacco. I colpi sulla corazza non possono interrompere questa risposta. Per eliminarlo mira al pungiglione quando torna visibile. Sul piano, un colpo orizzontale lo spinge di circa 1,9 blocchi. Il rotolamento non genera gas né ingredienti.

![Scorpiondino rotola con la coda raccolta](scorpiondino-rotolamento.png)

**Morte e gas verde petrolio.** Quando colpisci la punta, Scorpiondino raccoglie le zampe, chiude le chele e ripiega la coda. Se viene colpito in volo si chiude a palla e cade ruotando. A terra trema ed esplode dopo almeno 0,72 s dal colpo in una nube verde petrolio di raggio 85 cm. Dodici frammenti di corazza color rame partono a raggiera, ruotano e rimbalzano sulla roccia senza fare danni. La nube resta sul pianeta durante la sessione, si ferma contro la roccia e sporca la tuta. Il contatto consente di attraversarla senza danno diretto. Raccolta e ricette del gas verde petrolio restano da definire.

![La coda avvolta attorno al corpo](scorpiondino-difesa.jpg)

![La nube verde petrolio permanente](scorpiondino-gas.jpg)

- [ ] **TODO · È troppo difficile colpire il pungiglione dello Scorpiondino?** Provare la mira quando esce dalla roccia e quando torna all’attacco dopo il rotolamento. Se troppi colpi finiscono sulla corazza, valutare una variante con barra dell’energia. Decisione aperta.

- [ ] **TODO · Rinascita automatica su Ocra.** Studiare come garantire una fonte continua di gas verde petrolio. Definire quando rinasce Scorpiondino, in quale pietra raggiungibile e quanti esemplari possono convivere. Simulare più cicli di raccolta e ritorno sul pianeta. Verificare che resti possibile trovare gas anche dopo aver eliminato tutti gli esemplari, evitando di saturare la zona di atterraggio e i passaggi obbligati.

**Terreno e mira.** Se scavi sotto le zampe, Scorpiondino cade e riprende la caccia sul piano di atterraggio. Per raggiungerti più in alto cerca un pozzo libero e salta sul bordo, fino a quattro metri di dislivello. Può risalire ai lati della nave. Quando la tana si rompe, balza in 0,24 s sul bordo vicino. Se manca l’appoggio cade. Durante la caccia centra il corpo sui pozzi larghi un blocco, raccoglie le chele e si lascia cadere per seguire Elio. Riprende la corsa sul piano inferiore conservando il conteggio degli attacchi. Può saltare il varco verso la piattaforma una sola volta per attacco, poi deve pungere o cercare riparo. Durante la fuga evita i varchi più larghi del suo appoggio. Un colpo sulla corazza produce scintille e lo respinge senza ferirlo. Segui la punta verde petrolio che oscilla insieme alla coda e scatta verso Elio durante la puntura.

**Nuova tana.** Dopo tre affondi Scorpiondino cerca una pietra integra da due colpi su entrambi i lati della galleria. Può saltare i pozzi. Se manca un rifugio sul suo piano, cerca un pozzo che porti a una tana fino a quattro metri più in alto. Dopo 1,5 s di ricerca a vuoto, se vede Elio entro 6,7 m lo insegue per una puntura preceduta dal sonaglio. Poi cerca di nuovo una tana anche se manca il bersaglio. Se Elio è fuori vista ricontrolla le uscite ogni secondo. Due Scorpiondino possono attaccare insieme e prenotano tane diverse. Elio resta invulnerabile per 1,8 s dopo la prima puntura subita. Ai lati della nave ci sono quattro pietre di riserva.

![La corsa verso una nuova tana](scorpiondino-fuga.jpg)

**Animazione.** La pietra oscilla all’uscita e al rientro. Le quattro zampe visibili alternano il passo e sollevano granelli di terra. Scorpiondino si infossa a metà, si dimena e sparisce di colpo in uno sbuffo di terra. Fino a quel momento puoi colpire la punta. La pietra trema ancora per mezzo secondo e ripete il segnale una volta se Elio si trova vicino dopo due secondi. Il primo colpo di raggio base lo stana.

**Raggio potenziato.** Se il primo colpo distrugge il blocco in un solo impulso, lo Scorpiondino fugge senza attaccare. Questa eccezione vale solo prima che sia iniziato il sonaglio.

**Prova di gioco.** Predisponi una prima tana con spazio per arretrare. Confronta un singolo impulso e il fuoco continuo sulla pietra. In entrambi i casi la puntura deve partire dopo un secondo. Ripeti senza audio e verifica che il riflesso acquamarina e la vibrazione della coda bastino per mirare. Prova separatamente la schivata, il colpo al pungiglione e la distruzione al primo impulso con raggio potenziato.

**Ocra · [Sputaspine](atlante-fauna.html#Ocra-sputaspine) · Godot · est a 16 m e ovest a 34 m.** Dodici bulbi color mirtillo emergono da una frattura. I due frammenti più grandi al centro e i due medi ai lati restano fermi mentre la pianta vibra. Le pietrine non offrono riparo. Ogni bulbo porta un aculeo d’avorio su un calice dorato. Allo sparo la pianta si ritrae nella frattura sollevando pietre e detriti. I frammenti rimbalzano sul terreno e non infliggono danni. La scarica è simultanea. Ogni bulbo rincula con una propria oscillazione, poi riaffiora e si rigonfia a un ritmo diverso. Quando Elio si avvicina, il corpo si contrae e vibra per un breve intervallo. La contrazione deve essere leggibile anche senza audio.

**Radici dello Sputaspine.** Le radici tengono insieme i due blocchi in verticale sotto la pianta. Finché è viva, né il fucile né lo scatto né le bombe possono romperli. Alla sua morte ogni blocco recupera la resistenza del proprio materiale. Nel prototipo la pianta non si può ancora uccidere. Per passare, scava di lato o sotto il secondo blocco.

**Scarica radiale.** Al termine della vibrazione tutti gli aculei partono insieme dal centro della pianta lungo raggi fissi a 360°. Ogni aculeo si ferma sul primo blocco solido. Un salto sopra lo Sputaspine può esporre Elio alle spine dirette verso l’alto. Nella sala di prova puoi ripararti dietro il muretto a ovest.

![Spine di Sputaspine](../../assets/ui/items/sputaspine_spines.svg) **Spine di Sputaspine · in progetto.** Raccogli le spine come ingrediente solo dopo aver ucciso la pianta. Gli aculei sparati durante la scarica non si raccolgono.

**Ricrescita.** Dopo la scarica la pianta resta inerme, anche al contatto. I bulbi riemergono entro 1,7 secondi. Dopo 0,2 secondi con tutti i bulbi scoperti, gli aculei spuntano uno alla volta tra 1,9 e 3,35 secondi dalla scarica. Ciascuno si allunga a velocità diversa. L’ultimo raggiunge la lunghezza completa a 5 secondi. Solo a ricrescita completa può iniziare un nuovo ciclo. Se Elio è ancora vicino, la contrazione e la vibrazione devono durare quanto la prima volta.

**Prova.** Avvicinati da entrambi i lati e dall’alto. Verifica che la scarica mantenga le stesse direzioni. Ripeti dietro una parete, poi attraversa la pianta spoglia e fermati vicino fino alla ricrescita completa. Nessun danno da contatto durante la ricrescita e nessuna seconda scarica senza preavviso. Valori di prova da tarare · meno di 4,5 m in vista, 0,9 s di vibrazione, 12 aculei e 5 s di ricrescita.

### Ferrum · Terrazze di ambra

[Guida illustrata ai tre pericoli](ferrum.md) · [Rimbombo](ferrum.md#rimbombo) · [Cirripede](ferrum.md#cirripede)

**Giocabile · Cristallo baionetta.** Nella camera a est a 4 m di profondità, tra x = 17 e 20 m, tre punte vibrano e scattano dal lato da cui arrivi. La prima sale dopo 0,85 s, le altre seguono a intervalli di 0,26 s. Un’ondata costa al massimo un cuore. Aspetta sul ripiano, sorvola le punte o rompi il sostegno di una punta per rimuoverla. Servono 10 colpi anche con il raggio potenziato. Una bomba vale un colpo, lo scatto non consuma il sostegno.

| Pericolo | Segnale e movimento | Contromisura di base | Vantaggio facoltativo del gas |
| --- | --- | --- | --- |
| Cristallo baionetta | Le punte vibrano e scattano in sequenza lungo una terrazza. | Avanzare dietro l’onda o scavare un passaggio sotto il bordo. | Attirare Luccivola col verde verso il tratto sicuro prima di attraversare. |
| Cascata di lava | La fenditura pulsa per 1,35 s, poi la lava cade fino al primo blocco. | Aspettare sul ripiano, scavare sopra la sorgente o costruire una copertura. | Richiamare col verde i blob lontano dal passaggio. |

**Elemento ambientale giocabile · Cascata di lava.** La fenditura si apre a x = −35,5 m, a 28 m di profondità. La camera ha il fondo a 31 m. Il getto dura 2,4 s, poi la coda della colata raggiunge il terreno e inizia una pausa di 2,6 s. Attraversa dopo l’ultima scintilla. Il contatto con la lava toglie tutti i cuori anche durante uno scatto. La spinta orizzontale di un colpo viene frenata vicino alla colata. Un cubo intercetta il getto. Se rompi il sostegno, la fenditura ripete il preavviso prima che la lava scenda oltre.

### Viridia · Foresta delle radici

| Pericolo | Segnale e movimento | Contromisura di base | Vantaggio facoltativo del gas |
| --- | --- | --- | --- |
| Saltabaccello | Rotola e salta per scaricare elettricità. | Colpiscilo quando si apre. | Da definire |
| Liana affamata | Una goccia tradisce il bocciolo appeso. | Schiva il morso e spara quando resta a terra. | Da definire |
| Soffialia | Vola tra i tronchi e libera polline velenoso. | Evita la nube e continua a colpirla. | Da definire |

### Fulmen · Valle schermata

La [guida agli incontri](fulmen.md) distingue colonie, rotaie e reti di funghi della spedizione dai due pennelli ancora da distribuire. Su Corazzap il gas verde vale soltanto nella prova. Miopia Blu si attiva toccando un fiore acceso. Il gas blu scuro che emette appanna la vista per 5 s e non è una nuova miscela per il fucile.

### Nox · Foresta di micelio

La vegetazione reagisce al passaggio. **Giocabile · Fungo a soffietto.** A est oltre la nube verde, sul ripiano a 15 m, il fungo si gonfia in 0,7 s e sporca la tuta del 48% entro 1,3 m, poi riposa 3 s. Una parete ferma le spore. Il filtro riduce la dose e Sporello la annulla. La nube viola preparata interrompe anche uno sbuffo in carica e il riposo dura fino a 3 s dopo la sua scomparsa. Scavando il terreno sotto al fungo lo rimuovi.

| Pericolo | Segnale e movimento | Contromisura di base | Vantaggio facoltativo del gas |
| --- | --- | --- | --- |
| Fungo a soffietto | Il cappello si gonfia, sbuffa spore contaminanti e si affloscia. | Passare subito dopo lo sbuffo o scavare nel ramo parallelo. | Il viola calma il fungo per un ciclo. |
| Liane spinose | I germogli si tendono tra due pareti e invadono a turno metà del corridoio. | Cambiare lato al ritrarsi delle spine o seguire l’anello esterno. | Il viola tiene le spine ritratte per un passaggio. |

Provare anche una fila di spuntoni velenosi indistruttibili alla base delle liane. Al contatto aumenta la contaminazione. Il giocatore può costruire una passerella di cubi blu o aggirare le radici. Il fungo si gonfia appena lo si sfiora, con un breve intervallo per arretrare prima dello sbuffo. Tenere le piante mobili distinte dalle cortine permanenti del lago, dove restano valide le due soluzioni già previste, Sporello oppure Filtro 2.

### Abisso · Abissi d’ombra

La minaccia principale è perdere la strada verso l’aria. Abisso ospita nubi naturali viola. Usare il gas sui ripiani asciutti e mantenere l’inseguimento di Luccivola risolvibile senza esca verde. **Giocabili · Spuntoni di fondale.** A 19 m nel primo pozzo occidentale due punte si alzano di quasi un metro. Ogni anello si stringe per 1 s e la punta emerge per 0,75 s. Un contatto costa mezzo cuore. Restano ritratte all’asciutto e spariscono se scavi il sostegno. Prima di introdurre un sifone, verificare che lo scavo non allaghi la nicchia di arrivo.

| Pericolo | Segnale e movimento | Contromisura di base | Vantaggio facoltativo del gas |
| --- | --- | --- | --- |
| Sifone | Aprendo un diaframma scavabile, le bolle si inclinano verso lo scarico. Una breve corrente trascina il nuotatore. | Aspettare nella nicchia laterale o seguire la corrente fino alla prossima camera d’aria. | Rallentare col viola il blob sul ripiano d’arrivo prima dell’immersione. |
| Spuntoni di fondale | Una fila di anelli luminosi si contrae. Le punte emergono dal basso e rientrano. | Nuotare nella fascia alta sempre libera. | Usare il viola dalla riva per calmare il bulbo emerso che muove le punte. |
| Funghi di marea | Le lamelle sulla riva si accendono in sequenza. Un soffio spinge verso il pozzo. | Fermarsi dietro la sporgenza e risalire tra due soffi. | Il viola sospende un soffio e facilita l’uscita. |

Mantenere una nicchia respirabile al termine di ogni corrente anche dopo lo scavo. Con 12 secondi d’aria, provare percorsi che al primo tentativo lascino almeno il 30% di riserva. Nessun tratto sommerso richiede di usare il raggio o di lanciare esche.

## Verifiche prima di estendere il sistema

1. **Un posto basta.** Completare le spedizioni senza acquistare capienza. Su Ocra verificare il conteggio dei soli blu, su Viridia la consegna di Echofin e su Fulmen la raccolta del jetpack con la bolla piena. Contare i rientri fatti soltanto per svuotare il carico.
2. **Il pieno si capisce.** Con un animale nell’unico posto, provare ad aspirare una nube. Verificare che il gas resti nella grotta. Dopo il deposito, tornare, aspirare e interrompere. Verificare che due depositi del 60% e del 40% permettano una sola conversione.
3. **La perdita è leggibile.** Con due posti o più, perdere l’ultimo cuore trasportando gas, un animale e un diamante verde a 48/50. Verificare che il riepilogo corrisponda alle perdite e che la nave conservi il 48/50. Ritrovare l’animale alla tana e raccogliere due nuovi diamanti blu. Verificare la vittoria al deposito.
4. **I varchi tengono.** Provare i raggi massimi e Mossback accanto al nucleo, alla base e a ciascun ingresso del lago. Verificare che l’aspiratore rispetti i varchi e che lo sbuffo della bomba a gas lasci intatti gli ostacoli e i bersagli vicini.
5. **Si impara guardando.** Mostrare ciascun primo incontro senza spiegazioni. Chiedere di indicare il prossimo punto pericoloso e una via sicura. Se si capisce solo dopo aver perso un cuore, anticipare il segnale prima di aumentare il danno.
6. **La mira è affidabile.** Riordinare il ciclo, convertire una bolla e usare l’ultima bomba di quel colore. Provare con mouse e pad un tocco ai piedi, un tiro sotto una volta bassa, una carica annullata e un tuffo a carica piena. Verificare che ogni lancio consumi una sola unità e che l’uscita dall’acqua lasci intatta la scorta.
7. **Gli strumenti si distinguono.** Premere Q a metà dell’arco di una bomba normale. Passare all’aspiratore e verificare che rilasciare il comando interrompa il flusso senza consumare cariche. Lanciare poi una bomba a gas accanto a Luccivola e a un blob. Verificare che le loro traiettorie rimangano invariate.
