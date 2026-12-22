# Viridia

[Confronta le viste nell’atlante](atlante-fauna.html#Viridia)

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
- Creatura: proposta di silhouette per Sporello con foglie sul dorso. Avvicinamento pacifico e animazione di saluto.
- Acqua: superficie azzurra orizzontale, bacini separati da pareti scavabili.

## Percorso

Dalla nave si scende fra le radici alte. Il giardino basso offre un primo incontro con Sporello. Il nodo centrale collega due percorsi. A est si può aprire il bacino, con un passaggio asciutto alternativo. La camera profonda premia l’esplorazione con gemme e una risalita costruibile.

## Primo tratto in Godot

Dalla carta stellare di prova usa Maiusc + clic su Viridia oppure selezionala nel launcher o nell’editor. Lo schema sopra è lo schizzo iniziale. La [mappa degli incontri](atlante-fauna.html#Viridia) segue il livello attuale.

In Godot la foresta illustrata e due fasce di felci a spirale scorrono a velocità diverse. Il vento muove le fronde. L’erba resta legata ai blocchi scavabili. Le gallerie hanno rocce verdi, ciuffi d’erba e foglie a ventaglio. Felci, funghi e cespugli si piegano e diventano semitrasparenti al passaggio del pilota. Se il ripiano si allaga, le piante restano nascoste finché torna asciutto. Scavare il blocco le rimuove definitivamente. Il nuovo aspetto di Sporello resta da realizzare.

| Incontro | Posizione iniziale in metri | Percorso |
| --- | --- | --- |
| Sporello | x −10,5 · fondo 10 | Scendi a ovest, poi segui la galleria alta. |
| Luccivola | x 18,5 · fondo 10 | Segui la volta verso est e insegui la scia. |
| Mossback | x −19,5 · fondo 19 | Scendi al giardino accanto alla cascata. |
| Echofin | x 17 · fondo 35 | Apri le radici a destra con Luccivola oppure usa il raggio II a sinistra. |

Tre posti in squadra. Il quarto amico può restare a bordo. Il bacino orientale è separato dal lago e la discesa occidentale resta utilizzabile per costruire una scala. Una grotta di gemme si trova in fondo a ovest a 40 metri.

Il Designer segnala che foglie molto sature possono nascondere blob verdi e gas. Tenere il fondale più tenue, con contorni netti per le minacce.
