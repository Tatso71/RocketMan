# Vulcania · Lista di lavoro

[Guida di design](README.md) · [Catalogo](planets.md#vulcania) · [Mondi e creature](atlante-fauna.html#Vulcania)

**Direzione scelta** · **2 · Fornace di ossidiana**. Lava, calore e fuoco. Per il contorno solo cristalli e rocce, in superficie e nelle grotte. Nessuna pianta o erba. La prima zona prevista dal catalogo è la Caldera tiepida. Avvio della prima prova con `sh tools/godot.sh arcade/vulcania_sandbox.tscn`. Le gallerie si trovano a 5 e 10 m.

[Calore e scale](atlante-fauna.html#Vulcania-calore) · [Le quattro fasi del Falso Geode](atlante-fauna.html#Vulcania-pericoli) · [Bombardino](atlante-fauna.html#Vulcania-bombardino) · [Scaldino](atlante-fauna.html#Vulcania-scaldino) · [Lapilli disgustosi](atlante-fauna.html#Vulcania-lapilli) · [Due nidi, una bolla](atlante-fauna.html#Vulcania-due-nidi) · [Sacca di lava](atlante-fauna.html#Vulcania-lava) · [Lastre A e B](atlante-fauna.html#Vulcania-lastre)

## Quattro specie autoctone giocabili

| Creatura | Dove incontrarla | Come affrontarla | Premio |
|---|---|---|---|
| Falso Geode | A destra della nave | Evita il risucchio. Se ti ingoia, alterna rapidamente destra e sinistra. | Nessuno, è indistruttibile |
| Bombardino | A sinistra della nave e nella prima galleria | Schiva i tre lapilli. La bomba lo sbalza e toglie 2 tacche su 6. La lava lo uccide. | Uovo di lava |
| Scaldino | A sinistra della prima scala, nella galleria a 5 m | Arretra e spara. La roccia scherma il calore. La bomba toglie 2 tacche su 5. | Nucleo ardente |
| Lapilli disgustosi | A destra della prima scala, sotto lo sperone a 5 m | Schiva la sortita, raccogli la Scheggia e difendi la bolla. | Scheggia di madre terra |

I tre ingredienti viaggiano in bolla. La sandbox contiene due Bombardini, un Falso Geode, uno Scaldino e un nido di 16 Lapilli.

La prova non contiene ancora amici da recuperare. Il progetto degli habitat prevede Sulfina allo sfiato sulfureo, Carbonello nello strato di carbone, Lavillo nella caldera e Titanello sulla terrazza di titanio.

## Già disponibile

- [x] Pianeta sulla [carta stellare](../../arcade/story/chart.gd), immagine orbitale e icona.
- [x] [Pesi dei diamanti](../../arcade/gem_economy.gd) in ordine blu, verde, rosso, viola e giallo — 56, 25, 13, 5, 1.
- [x] Il catalogo descrive Lavillo, Titanello e Sulfina. L’album prevede il pacchetto B13. Queste voci sono di design.

## P0 · Scegliere l’aspetto

- [x] Scelta la seconda proposta, Fornace di ossidiana.
- [ ] Usare rossi di brace e ruggine, evitando di saturare il canale rosso a 255. Verificare anche la sovrapposizione dei bagliori di lava e fuoco.
- [ ] Preparare fondali separati per la parallasse, raccordo tra superficie e sottosuolo, rocce scavabili e lastroni sfaccettati. Controllare che vuoto, terreno freddo e terreno pericoloso si distinguano anche da fermi.
- [ ] Separare lava, fuoco, cenere e bagliori dagli sfondi per animarli in Godot.

## P1 · Prima prova giocabile

- [x] Collegare una piccola mappa al launcher e all’editor. Dalla nave scendere in una galleria con due terrazze, una colata e una scala di ritorno.
- [x] Nell’editor, sotto il controllo del buio, si impostano i secondi tra gli inizi di due eventi. Vulcania consente 11–60 s per i tremori, Duna 7–60 s per le tempeste e Fulmen 18–60 s per una serie di sei fulmini. Il pulsante ↺ ripristina rispettivamente 30, 14 e 19,4 s. Le quattro piastre di Vulcania conservano il ciclo indipendente di 8 s.
- [x] Con le impostazioni iniziali il primo tremore arriva dopo 20 s. Ogni 30 s la pressione affiora a chiazze dietro le rocce, a tutte le profondità. Un tremore della terra e della camera precede gli sbuffi di vapore. Per 2,7 s il calore percorre le fughe tra i blocchi. I rami gialli si dividono alle giunzioni della roccia, privilegiano i varchi larghi e arroventano per ultime le rocce vicine alla posizione di Elio al primo tremore. I rifugi restano scuri. Alle estremità dei rami una punta di fuoco sfuma nella fuga successiva senza trasmettere danno. Gli sbuffi di vapore dalle fughe e dal fondale sono solo scenografici. Gli effetti seguono la camera in una finestra di 32 × 20 m. Ogni roccia accende le proprie fiamme in base all’arrivo del magma. Tremore e danno da mezzo cuore coincidono con gli 1,7 s di fuoco locale. Le scale e le quattro lastre mantengono i rispettivi tempi. Ogni roccia si raffredda in 2 s, in ordine di arrivo del magma. Il rossore residuo è innocuo quando il tremore si ferma. I rifugi cambiano a ogni ciclo. Le rocce isolate e la piattaforma della nave restano sicure.
- [x] Su Vulcania le scale sono in acciaio grigio-blu, comprese quelle costruite da Elio. Il calore avanza dai montanti verso il centro dei pioli. Quando il nucleo è giallo chiaro la scala è pericolosa. Dopo la scarica il metallo torna freddo in 2 s, dal centro verso i montanti. Solo se agganciato perde mezzo cuore e salta via.
- [x] Quattro lastre alternate con ciclo indipendente. Le crepe si accendono 1,6 s prima della fiammata. Mezzo cuore al contatto con la lastra rovente. La colata intermittente è letale come su Ferrum.
- [ ] Verificare quali parti della cascata di Ferrum riusare per la colata intermittente. Provare uno sfiato ciclico separato. Lasciare un punto sicuro da cui osservare ogni ciclo.
- [ ] Verificare andata e ritorno senza jetpack, anche dopo aver scavato attorno alla lava.

## P2 · Editor, vita e suoni

- [x] In **Elementi ambientali** si possono disegnare le lastre termiche, piazzare la cascata di lava e rimuoverle separatamente.
- [ ] Valutare sfiati indipendenti. Oggi il vapore accompagna il tremore.
- [x] In Piante si trovano nove massi con cristalli d’ambra e tredici formazioni di cristalli decorativi, scalabili dal 25% al 100%. La gomma rimuove la formazione più vicina al cursore. Il bagliore segue la scala dei cristalli. Erba sparge pietrisco e schegge di cristallo in primo piano. I massi e il guscio chiuso del Falso Geode stanno dietro Elio. Il pietrisco resta davanti ai suoi stivali. Le decorazioni hanno ascissa libera e appoggio sul terreno.
- [x] Il Falso Geode 03 si piazza tra i pericoli autoctoni. Un indicatore lo distingue dai massi solo nell’editor. È indistruttibile e protegge il blocco di appoggio. L’album registra la creatura quando si rivela. Per evitarla Elio può saltare o decollare prima di entrare nel raggio di presa a terra. Alla rinascita il Geode è già riarmato. I 2 s di protezione della nave evitano i danni ma consentono la presa. Dopo lo sputo Elio è protetto da una nuova presa per 1,8 s. Il Geode verifica che ci sia spazio per tutta la tuta lungo il percorso fino alla bocca.
- [x] Dal primo istante del risucchio il Geode controlla il movimento di Elio. In 0,43 s due correnti di polvere trascinano Elio e il pietrisco vicino verso la bocca. I frammenti sono scenografici. Elio resta davanti a entrambe le mandibole e dietro al vento e ai sassolini. Raccoglie gambe e fucile al centro del vortice mentre il guscio si chiude in 0,36 s.
- [x] A guscio chiuso il vento si ferma e Robbie dice «Usa i tasti dx e sx per liberarti!». Elio ha 2 s per riempire l’anello con almeno 14 pressioni alternate di sinistra e destra. Dopo 0,16 s senza alternare la barra comincia ad arretrare. Se completa l’anello esce illeso e resta protetto senza lampeggiare di rosso. Altrimenti perde un cuore e lampeggia. Il guscio si riapre in 0,10 s e allo sputo tornano subito i comandi. Un clic del fucile durante la riapertura viene eseguito appena Elio è libero. La pausa congela la sequenza. Una presa interrotta libera Elio senza danno. Se la sequenza si inceppa, il blocco scade dopo 3,14 s di simulazione dall’inizio del risucchio.
- [x] Scaldino fluttua a sinistra della prima scala, a 5 m di profondità. La medusa punta Elio quando lo vede entro 6 m e prosegue brevemente verso l’ultima posizione vista. La campana si apre in 0,7 s. Per 1,65 s il calore toglie mezzo cuore al secondo entro 2 m, senza spinta. Le rocce lo schermano. Durante il raffreddamento di 1,5 s puoi avvicinarti. Ha 5 tacche, il raggio ne toglie una e una bomba due. Lascia un Nucleo ardente da portare alla nave in bolla. In **Pericoli autoctoni → Scaldino** clicca su una cella libera in aria.
- [x] Bombardino 01 in superficie e in galleria, disponibile tra i pennelli autoctoni. Avvista Elio fino a 7,6 m. Carica per 0,45 s e lancia tre lapilli a intervalli di circa 0,32 s, poi riposa 1,1 s. Ogni lancio punta alla posizione di Elio in quell’istante. La perdita del bersaglio, il tremore o la ritirata interrompono la raffica. Il lapillo si rompe sulla prima roccia e toglie mezzo cuore se colpisce Elio. Quando Elio è fuori vista, il Bombardino cammina vicino al punto di partenza, si interra per riposare senza curarsi o vola di 2–3 m verso un altro appoggio entro 4 m dalla tana, evitando quando possibile gli ultimi due punti di partenza. Tra gli attacchi vola per brevi tratti verso appoggi liberi. Al tremore chiude le placche e si interra fino alla fine del calore. A interramento completo il fucile è inefficace. Scavando il sostegno lo si espone di nuovo. La pancia pulsa in oro prima dello sparo e lampeggia di rosso quando lo colpisci. Carica, lancio, impatto, ali, scavo, colpo e rottura del guscio hanno effetti sonori dedicati. Ha sei tacche, visibili per 5 s dopo un colpo o una cura. A una tacca chiude le placche e si interra in circa 0,58 s con tre spinte alternate, scalciando polvere e frammenti di basalto. Una volta coperto sceglie in base alla distanza di Elio. Entro 4 m recupera una tacca, oltre 4 m torna a piena energia. Ogni tacca richiede 2 s. Ha un solo tentativo per esemplare. Scavare il sostegno interrompe la cura. Dall’inizio della chiusura fino alla fine della discesa è invulnerabile. Fuori da questa fase, una bomba toglie due tacche e, se sopravvive, lo scaglia via dallo scoppio anche se è già interrato. La cura si interrompe e conserva le tacche completate. Se resta con una tacca e ha ancora il tentativo a disposizione, si interra dopo l’atterraggio. Il guscio si frantuma e libera un Uovo di lava, ingrediente da portare alla nave in bolla.
- [ ] Valutare Lavillo come guida al calore.
- [ ] Preparare tema musicale e suoni distinti per preavviso, ebollizione e fiammata.

### Lapilli disgustosi e Scheggia di madre terra

Entro 5 m a vista, sei dei sedici Lapilli si illuminano per 0,6 s e puntano alla posizione in cui hanno visto Elio. Cambia direzione e passa al centro. La Scheggia resta visibile a piena apertura per 1,55 s. Toccarla occupa una bolla se non hai già altre Schegge. Il magnete non la sposta. Quando il carico è pieno e manca la bolla dedicata, il tesoro rimane al nido. In difesa il contatto costa ¼ di cuore con 1,8 s di protezione.

![Lo stormo si apre e scopre la Scheggia](vulcania-lapilli.png)

Dopo la raccolta i Lapilli diventano rossi e puntano alla bolla. Almeno quattro devono avvicinarsi per preparare il furto. Hai 0,6 s per reagire. Se sei agganciato alla scala, la presa si interrompe. Durante l’inseguimento e il trasporto, il raggio disperde fino a quattro Lapilli per 1,6 s. Una bomba che raggiunge il gruppo lo disperde per 3 s. Restano indistruttibili.

![I Lapilli rossi inseguono la bolla di Robbie](vulcania-furto.jpg)

Ogni Scheggia resta legata al proprio nido anche nella bolla comune. Se lo stormo recupera la sua unità, intercettalo prima che torni al nido. Puoi toccare la Scheggia durante il trasporto oppure farla cadere colpendo i portatori. Al deposito spariscono soltanto gli stormi delle Schegge consegnate, anche nelle visite successive della stessa spedizione.

### Due nidi, una bolla

**Il numero sulla bolla indica quante Schegge trasporti.** Anche con tre posti disponibili, due Schegge occupano un solo posto. Gli altri due restano liberi per carichi diversi.

Le tre schermate provengono da una prova in Godot con due nidi nella stessa galleria. La mappa iniziale ne ha uno solo.

**1 · Due Schegge in viaggio.** I due gruppi di 16 Lapilli diventano rossi. Tutti e 32 puntano alla stessa bolla.

![Il contatore della bolla indica 2 e due stormi rossi convergono su Robbie](vulcania-bolla-doppia.png)

**2 · Uno stormo recupera la sua Scheggia.** Il contatore scende a 1. Sulla destra si vede il tesoro che torna al nido. L’altro gruppo continua a inseguire la bolla.

![Una Scheggia fuori dalla bolla e il contatore sceso a 1](vulcania-bolla-recupero.png)

**3 · Consegna al portello.** Premi **E** alla nave. Sparisce lo stormo della Scheggia consegnata. Tornando in galleria trovi i guardiani che hanno recuperato il loro tesoro. Se consegni entrambe le Schegge, spariscono entrambi gli stormi.

![Dopo la consegna rimane il solo nugolo arancione a destra](vulcania-bolla-consegna.png)

### Sacca di lava e vasca di raccolta

Scendi a 5 m e vai a sinistra oltre Scaldino. Resta sul bordo destro della vasca e colpisci il blocco alla base della parete opposta. La sacca è larga 4 m e contiene 1,8 m di lava. La riserva si esaurisce mentre la vasca si riempie. A destra della scala la cascata intermittente segue invece un ciclo proprio. Entrambe sono letali per Elio.

![La lava esce dalla breccia e riempie la vasca](vulcania-deflusso.png)

Se il Bombardino tocca la lava della sacca o il suo deflusso, esplode con gli stessi frammenti e lo stesso suono del colpo mortale. Lascia un solo Uovo di lava. L’uovo segue il livello della pozza e torna a fluttuare sopra la roccia quando il fondo si asciuga.

![Uovo di lava sospeso sopra la vasca](vulcania-uovo-lava.png)

Per creare una sacca scegli **Elementi ambientali → Lava → Riempi cavità**. Imposta il riempimento dell’ultima fila e clicca nella cavità. Usa **Simula liquidi** per controllare il percorso dopo aver aperto un varco nella bozza. Annulla la simulazione e richiudi la parete prima di salvare se vuoi lasciare lo scavo al giocatore. [Guida ai liquidi](../technical/liquidi-editor.md) · [Questioni aperte sui fluidi](README.md#todo--creature-e-fluidi)

### Prova nell’editor

1. Scegli **Elementi ambientali → Lastra A** e clicca su terra, roccia o lastrone a vista. Ogni cella misura un metro. Puoi anche puntare lo spazio appena sopra. Evita scale, vene minerarie, portello e altri pericoli.
2. Trascina in orizzontale per estendere la lastra. Le celle adiacenti della stessa fase si uniscono. Passa sopra il tratto con il puntatore per leggerne la larghezza.
3. Ripassa con **Lastra B** per sfalsare di 4 s il tratto scelto. **Togli lastra** rimuove il calore e lascia il materiale originale. In partita il supporto di una lastra attiva è indistruttibile e il suo ciclo è indipendente dai tremori.
4. Usa **Pericoli autoctoni** per mettere il Bombardino o il Falso Geode nello spazio sopra un pavimento con due celle libere. Lascia spazio per la traiettoria dei lapilli e un appoggio sicuro per schivare. Per Scaldino clicca in aria. **Togli pericolo** rimuove la creatura.
5. In **Pericoli autoctoni → Lapilli disgustosi** clicca al centro della fila inferiore di un rettangolo libero di 3 × 2 celle. Il simbolo della Scheggia circondato da scintille indica un nido completo. **Togli pericolo** sulla Scheggia rimuove insieme tesoro e gruppo.
6. Salva e usa **Prova** per controllare i tempi. La configurazione iniziale conserva quattro lastre. Nell’esempio la prima galleria è stata modificata per confrontare larghezze da 1 e 2 m.

![Due nidi distinti in una bozza di prova](vulcania-nidi.png)

Per controllare l’associazione, raccogli due Schegge, lascia che uno stormo recuperi la sua e deposita l’altra. Uscendo dalla nave ritroverai solo il gruppo che ha recuperato il tesoro.

![Esempio dei pennelli termici in Godot](vulcania-lastre.png)

[Guarda le quattro fasi del Bombardino in gioco](atlante-fauna.html#Vulcania-bombardino)

## P3 · Spedizione

- [ ] Verificare viaggio, atterraggio, deposito e ritorno in campagna. Definire le ricompense Arcade.
- [ ] Estendere la mappa dopo la prova. Valutare l’alcova dietro la prima colata per [B13](album-figurine.md).
- [ ] Verificare percorsi e persistenza, rifinire cristalli e rocce e aggiornare l’atlante con schermate di gioco.
