# Ombra

[Superficie, sottosuolo e habitat nell’atlante](atlante-fauna.html#Ombra) · Proposta per Arcade

La prima volta che Elio illumina il cristallo sulla sponda opposta, vede una fila di punte nere. Abbassa la torcia per prendere la rincorsa. Quando rialza la testa, le punte si sono spostate.

## La prima discesa

- **Al portello.** Il primo cristallo si vede dalla nave. La sua luce viola si spegne a pochi passi dalla base. Il cielo in eclissi lascia appena intuire le creste. Nessun sentiero luminoso collega le due zone.
- **Al bivio.** La torcia segue la mira anche mentre Elio cammina all’indietro. Puoi controllare la volta o il fondo del pozzo. Un tenue riflesso sugli stivali rende leggibile l’ultimo appoggio. Se scavi, la luce attraversa il varco appena aperto.
- **Sotto la volta.** Un raschio e la polvere che cade anticipano il movimento sopra Elio. Il primo incontro lascia il tempo di fermarsi. Il fascio rivela solo un frammento della creatura. La proposta per questo incontro è Falce, il predatore della volta.
- **Al ritorno.** Riconosci il bivio dal gruppo di cristalli biforcuti. Luccivola lascia una scia breve e facoltativa. I cristalli ambientali sono ancorati alla parete di fondo e si distinguono dalle gemme raccoglibili per la base opaca e le punte irregolari.

## La torcia segue la mira

**Prototipo giocabile dal launcher con «Ombra · Prova torcia».** Muovi il mouse per orientare la torcia e l’arma verso lo stesso punto. Con il clic sinistro spari dove stai guardando. Quando smetti di sparare la torcia resta accesa. Premi **F** per spegnerla e di nuovo **F** per riaccenderla. Puoi continuare a mirare e sparare al buio. Il movimento è indipendente dalla mira.

Il centro intenso del fascio dà luce diretta. Ai margini la luce di taglio rivela sagome e provoca reazioni diverse. Fuori dal cono resta quasi tutto buio, salvo le piccole zone illuminate dai cristalli. L’alone agli stivali resta visibile anche a torcia spenta e non attiva i pericoli. Scavare apre una linea di luce, ricostruire un blocco la interrompe.

### Una scelta sotto la volta

Stai sparando alla parete quando cade polvere. Interrompi il tiro e alzi la mira. Falce ritira gli artigli. Torni alla breccia e vedi un’ala passare nel fascio. Quanto tempo puoi permetterti di stare al buio?

**Variante da provare per Vespro.** Se lo attiri fino alla canna del fucile, le ali coprono la lampada. Spegni la torcia con F per qualche istante, aspetta che si stacchi e riaccendila per controllare la volta. L’appoggio resta visibile. Prima insegna separatamente a respingere Falce e ad allontanare Vespro. Nel primo incontro combinato lascia il tempo di riaccendere la luce prima dello scatto di Falce.

## Torcia base e quattro potenziamenti

La torcia base ha un fascio corto e stretto. Funziona senza consumo continuo di batteria. Anche con tutti i potenziamenti, guardare la volta significa perdere di vista una parte del cammino.

| Potenziamento | Che cosa cambia per chi gioca |
|---|---|
| Lente grandangolare | Allarga la visione periferica. Puoi scorgere un bordo di lato mentre tieni la mira sul soffitto. |
| Lente di profondità | Allunga il fascio. Dal bordo di un pozzo puoi controllare un appiglio più lontano. |
| Flash | Un lampo a 360° rivela per un istante lo spazio attorno a Elio. Prima di ripeterlo devi attendere la ricarica. |
| Filtro ultravioletto | Fa emergere tracce biologiche e dettagli del mimetismo, come il profilo vivo alla base di Falsoquarzo. |

**Regole da provare.** Il grandangolo potrebbe attirare Vespro mentre respingi Falce. Mantieni invariata la fascia che provoca reazioni e usa la periferia aggiuntiva solo per vedere. Anche il flash serve solo a orientarsi. Non respinge Falce e non attira Vespro. Nessun potenziamento vede attraverso le pareti.

### Luce e cristalli nell’editor

Il cursore **Buio** vale per il singolo livello. A 0% resta la luce normale, al 95% rimane il 5% di luce ambiente come nella prova di Ombra, al 100% restano solo le sorgenti locali. Sopra lo 0% è disponibile la torcia del fucile (**F**). Per mantenere leggibile la griglia, l’editor limita l’oscuramento dell’anteprima. Usa **Prova** per vedere la luce effettiva.

Il **Cristallo di Ombra** è flora autoctona. Il **Falsoquarzo** è un pericolo autoctono che imita la pianta. Nell’editor i due pennelli sono nelle rispettive categorie e restano disponibili sulle altre mappe per le prove. Scegli una cella libera e asciutta sulla parete di fondo. Usa **Togli flora** per il cristallo e **Togli pericolo** per il Falsoquarzo. La bozza conserva posizioni e buio.

L’album registra la prima reazione visibile all’avvicinamento. Per il Falsoquarzo conta anche la reazione al fascio diretto. Il biosonar può cercare ciascuna specie dopo la scoperta.

### Comandi nella prova

La grotta usa grafica e musica di Nox su una mappa separata. Dal portello, vai a destra fino al cristallo e scendi la scala. Apri la parete a destra con il raggio. Con **Maiusc + clic sinistro** puoi richiudere un foro con un cubo. La prova fornisce 24 diamanti blu e non modifica la campagna.

| Tasto | Effetto nella prova |
|---|---|
| F | Accende o spegne la torcia senza consumare carica. |
| G | Alterna grandangolo e cono stretto. Solo il centro fa ritrarre il Falsoquarzo oltre la parete. |
| H | Alterna la portata base di 5,2 m e quella di 9,7 m. |
| U | Attiva il filtro UV per vedere la pista e i punti luminosi alla base del Falsoquarzo. |
| V | Produce un lampo anche a torcia spenta. Si ricarica in 4 secondi. |

Se Elio arriva a meno di 2,3 m senza pareti in mezzo, le punte fanno un balzo e si ritirano in 0,2 secondi sollevando sassolini. Resta un bagliore alla base. A 2,8 m le punte attendono 0,4 secondi e riemergono una alla volta, a intervalli di mezzo secondo. Ogni punta impiega 0,42 secondi a distendersi. Ognuna ripristina un terzo della luce mancante. Se Elio si riavvicina, le punte già emerse si ritraggono e le altre restano nascoste. Il Falsoquarzo reagisce anche alla luce diretta da lontano.

I valori servono al confronto in questa scena. Falsoquarzo è un campione visivo senza danno. Il secondo pozzo conduce a un Blob. Gli altri abitanti di Ombra restano proposte.

Il gadget [Luce sul fucile](ocra-poteri.md) estende già il raggio della luce del fucile. Resta da decidere come collegarla alla lente di profondità, insieme a costi, ordine di sblocco, comando e ricarica del flash.

## Prova di leggibilità

Per la prima prova la [torcia del fucile](ocra-poteri.md) è disponibile a bordo prima di scendere e non si scarica. Costo e sblocco nella campagna restano aperti. Il fascio si arresta sul primo ostacolo. Le luci dei cristalli non si sovrappongono e non attraversano la roccia.

Al minimo zoom, punta la torcia all’indietro sul bordo del pozzo. Devi poter arrestare Elio senza vedere il fondo. Scava, richiudi la breccia e verifica che la luce segua entrambe le modifiche. Ripeti il ritorno senza Luccivola e con audio disattivato. Polvere, bordo del ripiano e cristalli devono bastare per orientarsi.

## Pericoli autoctoni

[Apri i ritratti e confronta le reazioni alla torcia](atlante-fauna.html#Ombra-pericoli). **Falsoquarzo è approvato nel design.** Falce, Scaglia e Vespro sono proposte. I quattro pericoli restano separati dai [sei amici](atlante-fauna.html#Ombra-creature).

**Falce** si appende alla volta. Se due artigli si aprono e cade polvere, alza la torcia verso gli occhi. Una passata di luce interrompe la preparazione e lo fa arretrare fino a lasciarti attraversare il varco. Se gli artigli sono già scattati, spostati di lato. Nel primo incontro Falce afferra una pietra, così puoi osservare il gesto da un ripiano sicuro.

**Scaglia** smuove la terra che cade sul ripiano sottostante. **Vespro** plana verso il fascio e copre per un istante il bordo del salto. **Falsoquarzo** imita una fonte di luce, ma si ritrae quando il fascio lo investe. I tre incontri sono facoltativi.

Solo il fascio del fucile provoca queste risposte. Cristalli, Luccivola e lampi delle armi non tengono Falce bloccato. Se Elio scava via il suo appiglio, Falce interrompe il colpo e si ritira. Se manca un nuovo appiglio, lascia libera la stanza.

**Prova senza audio.** Metti Luccivola e Falce nella stessa inquadratura. Osserva se il giocatore distingue la scia dalle due punte che si aprono e se riesce a evitare il colpo, ritrovare il bordo e attraversare prima del ritorno di Falce. Ripeti dopo avere scavato la volta.


**Prova con i potenziamenti.** Ripeti la scena sotto la volta prima con la torcia base, poi con tutte le migliorie. Verifica che il solo margine aggiunto dal grandangolo non richiami Vespro. Attiva il flash durante la preparazione di Falce e controlla che serva ancora puntargli la torcia negli occhi. Richiudi la breccia e verifica che anche in ultravioletto le tracce dietro la parete spariscano.
