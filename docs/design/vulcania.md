# Vulcania · Lista di lavoro

[Guida di design](README.md) · [Catalogo](planets.md#vulcania) · [Mondi e creature](atlante-fauna.html#Vulcania)

**Direzione scelta** · **2 · Fornace di ossidiana**. Lava, calore e fuoco. Per il contorno solo cristalli e rocce, in superficie e nelle grotte. Nessuna pianta o erba. La prima zona prevista dal catalogo è la Caldera tiepida. Avvio della prima prova con `sh tools/godot.sh arcade/vulcania_sandbox.tscn`. Le gallerie si trovano a 5 e 10 m.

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
- [x] Nell’editor, sotto il controllo del buio, si impostano i secondi tra gli inizi di due eventi. Vulcania consente 11–60 s per i tremori, Duna 7–60 s per le tempeste e Fulmen 18–60 s per una serie di sei fulmini. Il pulsante ↺ ripristina rispettivamente 12, 14 e 19,4 s. Le quattro piastre di Vulcania conservano il ciclo indipendente di 8 s.
- [x] Con le impostazioni iniziali, ogni 12 s la pressione affiora a chiazze dietro le rocce, a tutte le profondità. Un tremore della terra e della camera precede gli sbuffi di vapore. Per 2,7 s il calore percorre le fughe tra i blocchi. I rami gialli si dividono alle giunzioni della roccia, privilegiano i varchi larghi e arroventano per ultime le rocce vicine alla posizione di Elio al primo tremore. I rifugi restano scuri. Alle estremità dei rami una punta di fuoco sfuma nella fuga successiva senza trasmettere danno. Gli sbuffi di vapore dalle fughe e dal fondale sono solo scenografici. Gli effetti seguono la camera in una finestra di 32 × 20 m. Ogni roccia accende le proprie fiamme in base all’arrivo del magma. Tremore e danno da mezzo cuore coincidono con gli 1,7 s di fuoco locale. Le scale e le quattro lastre mantengono i rispettivi tempi. Ogni roccia si raffredda in 2 s, in ordine di arrivo del magma. Il rossore residuo è innocuo quando il tremore si ferma. I rifugi cambiano a ogni ciclo. Le rocce isolate e la piattaforma della nave restano sicure.
- [x] Su Vulcania le scale sono in acciaio grigio-blu, comprese quelle costruite da Elio. Il calore avanza dai montanti verso il centro dei pioli. Quando il nucleo è giallo chiaro la scala è pericolosa. Dopo la scarica il metallo torna freddo in 2 s, dal centro verso i montanti. Solo se agganciato perde mezzo cuore e salta via.
- [x] Quattro lastre alternate con ciclo indipendente. Le crepe si accendono 1,6 s prima della fiammata. Mezzo cuore al contatto con la lastra rovente. La colata intermittente è letale come su Ferrum.
- [ ] Verificare quali parti della cascata di Ferrum riusare per la colata intermittente. Provare uno sfiato ciclico separato. Lasciare un punto sicuro da cui osservare ogni ciclo.
- [ ] Verificare andata e ritorno senza jetpack, anche dopo aver scavato attorno alla lava.

## P2 · Editor, vita e suoni

- [ ] Aggiungere pennelli per lastre termiche, colate e sfiati. Verificare modifica, cancellazione, salvataggio, riapertura e prova.
- [x] In Piante si trovano nove massi con cristalli d’ambra e tredici formazioni di cristalli decorativi, scalabili dal 25% al 100%. La gomma rimuove la formazione più vicina al cursore. Il bagliore segue la scala dei cristalli. Erba sparge pietrisco e schegge di cristallo in primo piano. I massi e il guscio chiuso del Falso Geode stanno dietro Elio. Il pietrisco resta davanti ai suoi stivali. Le decorazioni hanno ascissa libera e appoggio sul terreno.
- [x] Il Falso Geode 03 si piazza tra i pericoli autoctoni. Un indicatore lo distingue dai massi solo nell’editor. È indistruttibile e protegge il blocco di appoggio. Aprendo il guscio risucchia Elio verso la bocca. Si evita saltando o arretrando prima della presa. Alternare rapidamente sinistra e destra riempie l’anello, che arretra quando il ritmo cala. Allo scadere dei 2 s lo sputo costa un cuore. Se l’anello si completa prima, Elio esce illeso. L’album registra la creatura quando si rivela.
- [ ] Rivedere il risucchio e l’animazione del Falso Geode dopo la prova in gioco. Verificare la presa camminando da entrambi i lati, la schivata e la scala di Elio durante ingoio e sputo.
- [ ] Bombardino 01 scelto per la prossima prova.
- [ ] Valutare Lavillo come guida al calore.
- [ ] Preparare tema musicale e suoni distinti per preavviso, ebollizione e fiammata.

## P3 · Spedizione

- [ ] Verificare viaggio, atterraggio, deposito e ritorno in campagna. Definire le ricompense Arcade.
- [ ] Estendere la mappa dopo la prova. Valutare l’alcova dietro la prima colata per [B13](album-figurine.md).
- [ ] Verificare percorsi e persistenza, rifinire cristalli e rocce e aggiornare l’atlante con schermate di gioco.
