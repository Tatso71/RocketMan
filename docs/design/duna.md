# Duna · Lista di lavoro

[Guida di design](README.md) · [Mondi e creature](atlante-fauna.html#Duna) · [Catalogo del pianeta](planets.md#duna) · [Fulmen](fulmen.md)

**Mappa breve giocabile** — Duna è nel launcher, nell’editor e nella campagna. Si raggiunge da Fulmen con 5 tacche. La [scena di prova](../../arcade/duna_sandbox.tscn) usa la stessa mappa. Avvio diretto con `sh tools/godot.sh arcade/duna_sandbox.tscn`.

### Piazzare una fessura

In **Pericoli autoctoni → Fessura di sabbia → Crea** scegli il verso, la larghezza (1–4 m) e la portata (1–24 m). Clicca in una cella libera del sottosuolo. Per i getti orizzontali scegli la cella più bassa della bocca, per quelli verticali la cella centrale. Con **Modifica** clicca sulla freccia o sulla fascia colorata e cambia i valori nel pannello. Con **Cancella** clicca sulla freccia da rimuovere.

Il contorno indica la portata massima, il riempimento mostra la parte raggiunta dalla sabbia. Le rocce bloccano solo la porzione che intercettano. Lo scavo riapre il passaggio. Per ripararsi sulla scala bisogna portare il casco sotto il getto. I granelli anticipano il verso durante la calma. Tutte le fessure seguono la stessa tempesta.

- [x] Dune ferme, parallasse delle piante decorative, crosta ocra e rame, sottosuolo prugna. La luce entra dalle aperture in superficie.
- [x] Camere a 4, 8 e 13 m e sei scale percorribili senza jetpack. A ovest della prima scala, la galleria di prova mostra il monolite sfaccettato in forme diverse, tra cui una colonna, un arco e una cornice cava. Il corridoio di 10 m ha pareti di arenaria levigata indistruttibile e una scala di fuga a metà.
- [x] Parallasse della camera su dune lontane, dune dorate e vegetazione. Il cielo resta fisso. La sabbia si anima separatamente.
- [x] [Tempesta di prova](../../arcade/duna_storm.gd) con 9 s di calma, 2 s di preavviso e 3 s di raffica. In superficie è visiva. A 8 m il getto da destra respinge verso l’ingresso. La scala di mezzo protegge quando il casco scende sotto il pavimento. A 13 m si alza una colonna rettangolare larga 2 m, quanto è alto il getto orizzontale. Il danno complessivo provvisorio è di mezzo cuore per ciclo. Audio di prova ricavato dagli effetti di Rimbombo.
- [x] [Lastroni continui](../technical/duna-lastroni.md) di arenaria con estremità erose anche ai lati della scala. Sabbia color miele e granelli in caduta distinguono le fessure attive tra le lastre del fondale. Getti dai giunti più larghi con fronte di sabbia che determina l’impatto. Elio fa da uno a tre capitomboli e disperde una sola volta per raffica da 1 a 3 blu recuperabili, entro la quantità trasportata e non spesa. Restano al sicuro i depositi e gli altri colori.

## Cosa riutilizzare

- [x] [Carta stellare](../../arcade/story/stellar_atlas.gd) con tratte bidirezionali da Fulmen (5 tacche), Brina (4) e Concordia (5). Il passaggio da Fulmen resta obbligato per arrivare dai pianeti iniziali.
- [x] [Aspetto orbitale](../../arcade/story/planets/duna.png) e [icona del catalogo](../../assets/design/icons/planet_duna.svg).
- [x] [Pesi dei diamanti](../../arcade/gem_economy.gd) già configurati. Quando un Blob porta una gemma, le probabilità sono 54% blu, 25% verde, 14% rosso, 6% viola e 1% giallo. Questi pesi non determinano le vene nella mappa.

## 1 · Decisioni e prima prova grafica

- [ ] **Identità visiva.** Confrontare in Godot la sfera turchese della carta con il deserto ocra del [catalogo](../../design/v1/planets.json). Prima proposta da valutare insieme, cielo turchese e sabbia dorata con ombre fredde. Confrontare con Ocra alla stessa distanza da Elio.
- [x] **Prima schermata.** Mostrare nave, Elio, Robbie e imbocco del pozzo nella Conca rocciosa. Il catalogo propone 12 m sicuri attorno all’atterraggio. Confermare la distanza prima di piazzare incontri.
- [ ] **Prima grotta.** Provare il letto del fiume secco sotto la crosta di sabbia. Verificare che il cambio fra superficie e sottosuolo resti naturale anche scavando un’apertura larga.
- [ ] **Materiali.** Distinguere roccia tenera, dura, breccia e acciaio. Provare fratture, vene, detriti, rocce con fenditura e contenuti nascosti. Verificare il parallasse in movimento e lasciare libera la fascia in cui cammina Elio.

## 2 · Una spedizione breve, giocabile e modificabile

- [x] **Accesso.** Tracciato in [Sites](../../arcade/sites.gd), [destinazione giocabile](../../arcade/editor/map_design.gd), launcher, editor, orbita e atterraggio.
- [ ] **Batteria.** Verificare in partita che prima della partenza da Fulmen si possa ottenere il livello III, pari a 5 tacche. Provare anche il rifiuto con 4. Controllare che menu nave e carta indichino la stessa carica.
- [ ] **Percorso.** Aprire un pozzo centrale fra conca e fiume secco. Provare discesa, scavo e risalita con le scale, sia con il jetpack sia senza. Su Fulmen si può ripartire senza raccoglierlo.
- [ ] **Scopo della visita.** Scegliere con Paolo l’obiettivo, l’indizio di storia e gli interventi di Robbie. Oro, riserva idrica e riparo dalla sabbia sono spunti del catalogo. I 600 blu e gli 8 Nuclei appartengono al progetto precedente.
- [ ] **Rientro.** Provare decollo anticipato, ritorno gratuito dalla stessa orbita, visita a un altro pianeta e rientro. Controllare scavi, raccolte, depositi e ripristino degli incontri.

## 3 · Tempesta, fauna e flora

- [x] **Fessure di sabbia.** Quattro direzioni, larghezza e portata configurabili, anteprima, ostacoli dinamici, salvataggio e prova. [Test di integrazione](../../tests/integration/duna_editor_smoke.gd).
- [ ] **Compagno.** Confrontare [catalogo](creatures.md) e atlante. Sabbuffo, Dorimio e Fosfolino sono candidati di Duna. Argillotto compare nell’atlante di Duna ma il catalogo lo assegna a Ferrum. Risolvere la discrepanza prima del piazzamento. Il designer propone di provare prima Sabbuffo, che anticipa le tempeste.
- [ ] **Recupero.** Verificare trasporto in bolla, deposito in nave, disponibilità in squadra e persistenza fra pianeti senza duplicati.
- [ ] **Flora autoctona.** Definire almeno una pianta locale, la sua reazione alla sabbia o al passaggio di Elio e come scoprirla nell’album. Tenere separati il pennello della flora e quello delle eventuali imitazioni pericolose.
- [ ] **Pericoli autoctoni.** Proporre le sagome e provare un incontro alla volta. Per ciascuno definire attivazione, avviso, danno, difesa, sconfitta, ingrediente ed eventuale rigenerazione. Verificare collisioni su terreno rotto, suoni e leggibilità anche senza audio.
- [ ] **Blob.** Definire [famiglie, pause e divisioni](../../arcade/blobs.gd). Provare le fenditure senza sovrapporre il primo incontro alla prima tempesta.

## 4 · Mappa completa, audio e collaudo

- [x] [Tema originale di Duna](../../arcade/music/duna.wav) approvato e integrato nella sandbox. Loop di 60 secondi a 112 BPM sul canale musica.

- [ ] **Geografia.** Valutare cresta di sabbia, arco dorato, letto di argilla e cava di fosfati dell’atlante. Distribuire scale, diamanti, deviazioni e ripari. Decidere se la riserva idrica è giocabile. In quel caso provare l’uscita dall’acqua costruendo una scala.
- [ ] **Figurine.** Il [piano dell’album](album-figurine.md) propone il box B14 da quattro carte (P10, M11, A03, S02) dietro due pozzi sfalsati nella galleria inferiore. Verificare radar, roccia senza segni, trasporto e apertura in nave.
- [ ] **Audio.** Preparare vento, raffiche e suoni degli incontri. Verificare i volumi rispetto ai segnali di pericolo e il passaggio alla musica della nave.
- [ ] **Editor.** Controllare pennelli per pianeta d’origine, anteprima, vincoli di posa, annulla, ripristina, salvataggio, riapertura e prova della bozza.
- [ ] **Ultima passata grafica.** A mappa definitiva aggiungere dettagli ai bordi e negli spazi vuoti. Ricontrollare la leggibilità dei percorsi e delle minacce.
- [ ] **Verifica e pubblicazione.** Testare carta, atterraggio, editor, pericoli, morte e ritorno. Aggiornare gli indicatori di livello e musica, la guida e l’atlante con schermate Godot dei contenuti giocabili. Per nuovi ingredienti o sblocchi rigenerare icone e mappa della produzione.
