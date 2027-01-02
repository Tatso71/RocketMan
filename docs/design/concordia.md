# Concordia · Le guglie di seta

[Indice di design](README.md) · [Mondi e creature](atlante-fauna.html#Concordia) · [Diario](diario.html) · [Campagna](casa.html)

## Stato del prototipo

- [x] [Carta stellare](../../arcade/story/stellar_atlas.gd) con pianeta ad anelli, texture e descrizioni IT/EN. Le tratte bidirezionali costano 5 tacche da Duna e 6 da Nimbo.
- [x] [Pesi dei diamanti](../../arcade/gem_economy.gd) già configurati. Blu 48%, verdi 25%, rossi 16%, viola 8%, gialli 3%.
- [x] Prima [sandbox](../../arcade/concordia_sandbox.tscn) con due circuiti sotterranei, cinque scale e fondali in parallasse. Avvio diretto con `sh tools/godot.sh arcade/concordia_sandbox.tscn`.
- [ ] Tema musicale e altri insetti autoctoni.
- [x] Mammafilo, Vedova d’ambra con nido e cinque piccoli.

[Superficie](concordia-superficie.png) · [Gallerie](concordia-gallerie.png)

## P0 · Direzione scelta

- [x] Le guglie di seta. Superficie verde salvia, pinnacoli calcarei uniti da fili di seta, cielo ad anelli, gallerie con pareti continue di calcare eroso verde petrolio scuro. I ragni dominano il pianeta. Gli insetti popolano le nicchie.
- [x] [Test della sandbox](../../tests/integration/concordia_smoke.gd) per posa e rimozione di una scala, salvataggio e riapertura della mappa con la flora. Verificato anche l’attracco dalla posizione iniziale.
- [ ] Provare il rientro alla nave dopo aver percorso le due gallerie.

## Tela trappola

![Mammafilo davanti alla tela ottagonale](concordia-tela.png)

Scendi la prima scala a destra della nave e vai a destra. La tela d’ambra sul fondale è attraversabile. Otto raggi sostengono gli anelli di seta. Due fili verticali tesi e quattro diagonali incurvate raggiungono il soffitto e il pavimento. Due fili laterali sfumano sul fondale.

### Attacco e difesa

Mammafilo percorre a scatti il pavimento, le pareti continue vicine e il soffitto. Nei corridoi aperti sale e scende lungo fili verticali. Quando Elio si avvicina sul pavimento, prepara il salto in 0,22 secondi e copre fino a 8 metri in orizzontale. Mira alla posizione iniziale di Elio e frena in discesa se lui le corre incontro. Se manca la presa di poco, può recuperare fino a 1,45 m con una breve rincorsa. Raccoglie le otto zampe e si distende negli ultimi 0,06 secondi tenendo ferme le punte contro la superficie. Il corpo rincula nella direzione del colpo. Se la colpisci, interrompe la carica e salta a testa in giù sul soffitto oppure arretra fino a 4,5 metri. Resta colpibile in volo. Servono quattro colpi o una bomba. La tela rimane sul fondale anche dopo spari, esplosioni e scavi. Nei 20 secondi dopo la morte di Mammafilo, luminosità e saturazione della seta si dimezzano gradualmente.

### Come liberarsi

Quando Mammafilo afferra Elio, lui urla e si dibatte tra le chele. La madre lo avvolge nella seta e lo trascina al centro della tela. Alterna destra e sinistra già durante il trasporto. Servono dieci pressioni alternate, con perdita di progresso dopo 0,45 secondi di pausa. I cinque piccoli escono solo all’arrivo. Il gruppo infligge un quarto di cuore dopo 1,5 secondi, poi ogni 0,7 secondi. Dopo la fuga hai due secondi di protezione da nuove catture e puoi sparare ai piccoli durante la ritirata.

| Trasporto | Arrivo dei piccoli |
| --- | --- |
| ![Elio avvolto nella seta](concordia-trasporto.png) | ![Il bozzolo sulla tela](concordia-bozzolo.png) |

### Piazzamento

Nell’editor scegli **Pericoli autoctoni → Tela trappola**. Clicca nella colonna centrale di tre colonne vuote con pavimento e soffitto allineati, alte da 2 a 5 celle, senza scale. **Togli tela** funziona in tutta l’area occupata. Ogni tela crea una madre.

## Il pasto dei piccoli

Al colpo fatale Mammafilo libera subito Elio, cade a terra, ripiega le zampe e trema. Si annerisce in circa cinque secondi. Mentre i piccoli mangiano, il corpo si abbassa senza perdere larghezza né opacità. Se interrompi il pasto resta alto quanto in quel momento. Dopo un pasto completo conserva il 38% dell’altezza. La carcassa resta nella galleria per tutta la spedizione.

I piccoli sopravvissuti escono a turno e si radunano sul corpo. Puoi colpirli dal momento in cui emergono fino alla ritirata. Ogni piccolo eliminato in questa sequenza lascia un **Cuore di mamma ragno** da portare alla nave in bolla, fino a cinque per nido. Dopo circa sette secondi i superstiti spariscono.

I ragnetti misurano 26 px in larghezza. Il cuore flottante misura 14 px e torna alla dimensione normale nella bolla.

![Il cuore accanto ai piccoli](concordia-cuore.png)

![La tela dopo venti secondi e la carcassa sul pavimento](concordia-resti.png)

## Ragnetti bianchi multipli

Scendi dalla seconda scala a destra della nave e guarda a destra nella prima galleria. Nel bozzolo bianco si intravedono i piccoli che spingono contro la seta. I bozzoli immobili sul fondale sono decorativi.

I primi due spari fanno oscillare il bozzolo. Il terzo libera una **Bava di ragno** da portare in bolla alla nave e rende scavabile il blocco di sostegno. La nube urticante dura 2,2 secondi e può togliere un cuore una sola volta.

I venti ragnetti corrono anche sulle pareti e sul soffitto. Saltano verso Elio a tempi diversi. Ogni morso toglie ⅛ di cuore, con 0,7 secondi di protezione condivisa. Un colpo elimina un ragnetto. Una bomba può colpirne diversi.

Nell’editor scegli **Pericoli autoctoni → Bozzolo bianco** e clicca nella prima cella sotto il soffitto. Servono due celle libere in verticale, senza scale. **Togli bozzolo** funziona su entrambe.

## Flora decorativa

[Tavola dei pennelli](concordia-flora.png) · [Giardino in Godot](concordia-giardino.png)

Dalla nave vai a destra, oltre la prima scala. Fra le due discese in superficie trovi le sei specie in ordine da sinistra a destra.

| Pennello Piante | Posizione X |
| --- | ---: |
| Ventaglio di giada | 0,35 |
| Campane di perla | 2,02 |
| Spirale di seta | 3,69 |
| Coppa di rugiada | 5,36 |
| Felce a merletto | 7,03 |
| Lanterna dorata | 8,70 |

In **Piante** restano anche Stella di seta, Felce perlata e Germoglio di menta. Scegli una taglia dal 25% al 100% prima di piantare. In **Erba** trascina il pennello **Erba di seta** per aggiungere ciuffi a grandezza naturale davanti alle foglie.

Puoi sovrapporre più elementi sullo stesso blocco. La radice segue il cursore in orizzontale e si appoggia al pavimento. Le due gomme tolgono l’elemento più vicino della categoria selezionata. Le piante sono decorative. Reazioni e scoperta nell’album restano aperte.

## Proposte precedenti da rivalutare

La storia è in sospeso. La stazione, il disco e la risonanza sono ipotesi e non vincolano la sandbox.

- [ ] Provare un disco dentato con una tacca fissa. Quando combaciano, il disco scatta e resta fermo. Una pulsazione luminosa e un accordo confermano l’allineamento. Verificare che si capisca anche senza audio e che si possa lasciare e riprendere la prova.

## P1 · La risonanza come pericolo

- [ ] Esperimento da valutare. Due sorgenti emettono impulsi lungo le pareti delle gallerie. Il passaggio di un solo impulso è innocuo. Dove si sovrappongono, la roccia vibra prima della scarica. Elio può aspettare in una nicchia o cambiare percorso. Tenere liberi nave e comandi della stazione.
- [ ] Provare il percorso nei due sensi, anche dopo aver scavato una scorciatoia. Verificare che il preavviso sia visibile prima di entrare nella zona pericolosa. Se funziona, esporre sorgenti e intervallo nell’editor.
- [ ] Preparare tema musicale e suoni distinti per impulso, sovrapposizione e scatto del disco.

## P2 · Popolamento e campagna

- [ ] Definire la reazione della flora agli impulsi e la scoperta nell’album. Tenere separati i pericoli che imitano la vegetazione.
- [ ] Provare due [tane vicine](../technical/tane-blob.md). La campagna propone Egg e Corallo con nascite sospese durante la regolazione. Progettare a parte i pericoli autoctoni.
- [ ] Estendere la stazione a tre pianerottoli. Elio allinea i dischi, Robbie raggiunge la presa nel condotto e Nina attiva due piste in ordine libero per liberare il sincronizzatore. Riservare il pianerottolo laterale e l’archivio ai [pacchetti B17 e B18](album-figurine.md).
- [ ] Dopo le prove, espandere la mappa, verificare gli accessi, decorare e aggiornare l’atlante con immagini di gioco.

## Decisioni aperte

La campagna prevede Prismara → Concordia → Prismara. La carta attuale non ha una tratta diretta. Lasciare le rotte invariate nella prima prova e verificare il viaggio di ritorno prima di collegare la missione.

Il [catalogo](creatures.md) propone Accordino, Reticolino e Astralume. Casa cita Metro, Tacca e Corista. Chiarire se siano gruppi distinti prima di creare carte o asset. Anche Reticolo concorde, santuario e ricompense del catalogo sono proposte di design.
