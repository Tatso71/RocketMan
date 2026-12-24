# Viridia

[Confronta le viste nell’atlante](atlante-fauna.html#Viridia)

## Liana affamata e Saltabaccello in prova, Soffialia proposta

![Saltabaccello, Liana affamata e Soffialia](viridia-nemici-proposta.png)

| Nemico | Preavviso | Attacco | Come reagire |
| --- | --- | --- | --- |
| Saltabaccello | Quando Elio è entro 2,35 m e in vista, esce già aperto dalla tana con un salto e uno spruzzo di pietrisco. Durante l’inseguimento rotola pulsando di giallo e si apre in volo. Un colpo sulla sfera la fa rimbalzare indietro. | Salta come un rospo. Al culmine del salto emette lampi in tutte le direzioni. Entro 1,28 m toglie mezzo cuore e spinge Elio fino a 2,15 m. | Colpiscilo a guscio aperto. Riparati dietro la roccia per evitare la scarica. |
| Liana affamata | Apre le fauci per 0,45 s. | Accelera per gli ultimi due metri in 0,16 s e serra le fauci anche a vuoto. | Esci dalla verticale. Dopo un morso a vuoto resta stordita per 1 secondo. Colpisci la testa chiusa. |
| Soffialia | La falena resta ferma, raccoglie le ali a foglia e solleva polline. | Una raffica orizzontale spinge al massimo di 1 metro senza danno diretto. | Riparati dietro la roccia o cambia quota. |

Il Saltabaccello si nasconde nell’erba a 9,5 m a destra della nave. Ha quattro zampe a uncino, senza testa né antenne. Insegue Elio a vista e rientra al cespuglio quando lo perde o fallisce un salto senza avvicinarsi. Scava con tre oscillazioni sempre più piccole, sollevando detriti. Circa una volta ogni tre atterraggi resta a guscio aperto per altri 0,25–0,40 s, mai due volte di fila. Lascia due gusci che galleggiano a mezza altezza e viaggiano nella stessa bolla. Il suo pennello è fra i pericoli di Viridia, separato dalla flora.

La prima Liana è appesa nella galleria a sinistra della nave, a x = −12,5 m. Il cespuglio copre tre celle. A riposo il bocciolo resta fermo a filo delle foglie. Il fusto nascosto si estende durante il preavviso in base alla profondità e il fiore resta della stessa dimensione. I nemici sono senza occhi. Il bocciolo si apre prima del morso, che costa mezzo cuore. Dopo una schivata la testa chiusa pulsa per un secondo. La Liana abbassata blocca il passaggio. La testa spinge di lato durante la discesa e la risalita. Solo il morso infligge danni. Il morso riuscito respinge il pilota di circa due metri se ha spazio. Cadono foglie in discesa e solo tre al rientro della testa nel cespuglio. La bava compare soltanto a riposo. Dopo ogni attacco il conteggio riparte dal rientro completo nel cespuglio e la prima goccia attende 7,65 secondi. Un colpo di raggio stacca la testa, che esplode in petali con un breve grido vegetale. Lo stelo si ritrae e il cespuglio resta innocuo anche tornando sul pianeta nella stessa partita. Nell’editor usa il pennello dei pericoli di Viridia sulla prima cella libera sotto il soffitto.

Il Bocciolo pendulo è flora innocua da soffitto. Avvicinandosi al fiore lo si registra nell’album. A riposo la Liana gli somiglia, ma lascia cadere una goccia di bava rossa innocua ogni 7,65 secondi e scopre i denti prima del morso.

La felce a spirale è flora innocua. Restano da definire la sua reazione e la scoperta nell’album.

## Grafica progettata

![Simulazione della zona di atterraggio](viridia-concept.png)

![Il giardino a 19 metri](viridia-sottosuolo.png)

A 19 metri, la cascata segna il margine del giardino. Scava sotto il getto per farlo scendere oppure costruisci un ripiano per accorciarlo.

![La grotta a 40 metri](viridia-profonda.png)

A 40 metri, le radici dorate corrono sulla parete di fondo. Puoi attraversarle. Per saltare cerca il bordo dei blocchi verdi.

## Tavola botanica

![Set visivo](viridia-set.png)

Direzione grafica adottata per il primo tratto Arcade. Viridia è una foresta diurna di foglie larghe, radici ramificate e terrazze verdi. Nox ospita il micelio luminoso.

![Sezione del livello](viridia-mappa.svg)

## Set grafico

- Chioma: grandi foglie smeraldo sul fondale, illuminate da luce calda dall’alto. Liane sottili fra terrazze.
- Felce: foglie a spirale verde lime, sagoma leggibile su un ripiano. Usare il lime con misura vicino ai pericoli.
- Radici: legno ocra ramificato nella roccia verde petrolio. Le radici decorative seguono il blocco che le sostiene.
- Muschio: piccoli punti turchesi sulle pareti in ombra. Lasciare visibili bordi, scale, proiettili e gemme.
- Creatura: Echofin vive nel lago sigillato.
- Acqua: superficie azzurra orizzontale, bacini separati da pareti scavabili.

## Percorso

Dalla nave si scende fra le radici alte. Il giardino basso costeggia la cascata. Il nodo centrale collega due percorsi. A est si può aprire il bacino, con un passaggio asciutto alternativo. La camera profonda premia l’esplorazione con gemme e una risalita costruibile.

## Primo tratto in Godot

Dalla carta stellare di prova usa Maiusc + clic su Viridia oppure selezionala nel launcher o nell’editor. Lo schema sopra è lo schizzo iniziale. La [mappa degli incontri](atlante-fauna.html#Viridia) segue il livello attuale.

In Godot la foresta illustrata e due fasce di felci a spirale scorrono a velocità diverse. Il vento muove le fronde. L’erba resta legata ai blocchi scavabili. Le gallerie hanno rocce verdi, ciuffi d’erba. Felci, funghi e cespugli si piegano e diventano semitrasparenti al passaggio del pilota. Se il ripiano si allaga, le piante restano nascoste finché torna asciutto. Scavare il blocco le rimuove definitivamente.

| Incontro | Posizione iniziale in metri | Percorso |
| --- | --- | --- |
| Echofin | x 17 · fondo 35 | Apri le radici a destra con Luccivola oppure usa il raggio II a sinistra. |

Luccivola arriva da Ocra. La squadra e le creature depositate viaggiano con la nave. Il bacino orientale è separato dal lago e la discesa occidentale resta utilizzabile per costruire una scala. Una grotta di gemme si trova in fondo a ovest a 40 metri.

Il Designer segnala che foglie molto sature possono nascondere blob verdi e gas. Tenere il fondale più tenue, con contorni netti per le minacce.

**TODO · Succo di liana affamata.** Rendere raccoglibile questo ingrediente solo quando il giocatore uccide la Liana affamata con il metodo corretto. Il metodo è ancora da definire.
