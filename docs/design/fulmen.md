# Fulmen · Valle schermata

[Mondi e creature](atlante-fauna.html#Fulmen) · [Percorso interattivo](arcade.html#atlante) · [Carta stellare e batteria](ocra-volo.md#carta-stellare-e-batteria-galattica) · [Ingredienti](mappa-produzione.md#ingredienti-raccoglibili)

Da Ocra si passa per Viridia o Ferrum. Da entrambi servono quattro tacche per raggiungere Fulmen. La tempesta verso Nox e gli asteroidi verso Brina impediscono le scorciatoie. Fulmen è il passaggio obbligato verso Duna e Vulcania.

## La discesa

| Dove | Cosa osservare | Cosa fare |
| --- | --- | --- |
| Campo abbandonato | Parabole e pannelli rotti. Un’unica apertura nella piattaforma d’acciaio, a destra della nave. | Dopo il primo lampo segui le frecce di Robbie. |
| Prima scala, 4 m | Un esploratore disteso stringe il piolo. Il teschio lampeggia nella visiera quando la scala conduce corrente. | Raggiungi il ripiano per chiudere «Scendi la scala». Il diamante viola è facoltativo. |
| Gallerie | 28 scale collegano il percorso asciutto. I rami laterali ospitano le colonie. | Guarda le venature nella roccia prima di cambiare piano. La via centrale evita le colonie. |
| Bunker, 47 m | L’unico ingresso è la scala sul tetto. Dietro l’esploratore seduto fluttua il jetpack. | Toccalo per installarlo. Anche senza prenderlo puoi risalire dalle scale. |

**La corrente.** Il lampo genera un fronte che si ramifica dall’alto verso il basso. Se raggiunge Elio agganciato a una scala, anche immobile, gli toglie mezzo cuore e lo fa cadere. Saltare prima del contatto evita la scossa. In profondità il segnale utile è la roccia che si illumina. I tuoni lontani suonano a intervalli indipendenti. I funghi e i carrelli seguono ritmi propri.

**Il jetpack.** Quando entra in vista Robbie dice «Un jetpack! Sembra ancora in ottimo stato!». Finché resta lì Robbie lo ricorda ogni 30 secondi su Fulmen. Non compare un obiettivo. L’installazione è immediata e permanente, anche con tutte le bolle e la cintura occupate. Tieni premuto il salto in aria per dare spinta.

## Incontri nella mappa pubblicata

| Incontro | Come riconoscerlo | Come affrontarlo |
| --- | --- | --- |
| Pippilettrico | Due colonie da dieci sotto l’acciaio, a ovest sul piano dei 16 m e a est su quello dei 32 m. | La vicinanza, i colpi sul gruppo o sul soffitto e le esplosioni li svegliano. Il morso giallo costa ¼ di cuore. Passano in fila nei pozzi stretti. Dopo 2,6 s senza vedere Elio tornano al soffitto. |
| Saldatore Pazzo | Nove carrelli su rotaie di sfondo. Uno Dritto, quattro Doppi e quattro Pesanti. | Il raggio di Elio inverte la marcia. Durante lo sparo resta valida la traiettoria annunciata. Riparati dietro la roccia. Dritto e Doppio tolgono ½ cuore per raggio, il Pesante 1 cuore. |
| Funghi elettrici | 21 cappelli in quattro reti, a 20, 28, 36 e 46 m. | Conta tre pulsazioni e aspetta che gli archi si spengano. Per raccogliere i frammenti usa Sovraccarico durante la scarica. Ogni cappello colpito ne libera tre. |

![Il Doppio colpisce il terreno ai due lati di Elio nella prova dei carrelli](fulmen-saldatori.png)

Ogni Pippilettrico eliminato con una bomba lascia un’ala finché la colonia ha scorte. Le due colonie pubblicate hanno due ali ciascuna. Tutte le bombe attingono alla stessa riserva per colonia. Per ripristinare individui e ali occorre atterrare su un altro pianeta e poi tornare. Un passaggio in orbita non basta. Gli ingredienti dello stesso tipo viaggiano nella stessa bolla fino al portello.

## Incontri disponibili in editor e nelle prove

Queste due specie vanno aggiunte alla [mappa pubblicata](../../arcade/maps/fulmen.json) per incontrarle durante la discesa ordinaria.

### Corazzap

L’armadillo pattuglia il terreno. Quando trema e si carica di luce blu restano 0,3 s prima dello scatto. La scia e i detriti indicano la direzione. Lo slancio permette di superare piccoli vuoti, ma nei pozzi più larghi cade. Il contatto toglie mezzo cuore e respinge Elio. Il raggio è inefficace. **Solo nella prova** la bomba a gas verde lo frantuma in scaglie viola e libera una Scaglia dura elettrica. Il gas definitivo è da scegliere.

![Corazzap sulla destra della galleria di prova](fulmen-corazzap.png)

### Miopia Blu

Il bulbo pulsa sullo sfondo. **Solo il centro acceso dei fiorellini visibili è sensibile.** Si possono sfiorare steli, radici scure e foglie. Una parete protegge anche quando il fiore è appena oltre uno spigolo.

1. Al contatto i fiori sfiorati si ritraggono con un pop. Gli altri restano sullo stelo e si spengono in sequenza.
2. Il centro si contrae e vibra. Dopo 0,76 s si apre, muove le foglie e proietta il gas. La nube si allarga fino alla roccia. Può colpire una sola volta per emissione nei primi 1,65 s e si dissolve in 3 s complessivi.
3. Ogni nube che raggiunge Elio toglie ¼ di cuore e appanna la vista per 5 s. Si sommano fino a tre effetti. Un quarto colpo può ferire ancora. Il centro della visuale e l’interfaccia restano leggibili.
4. Dopo il recupero la pianta aspetta che Elio liberi i punti di contatto. Le luci si riaccendono dal centro verso l’esterno. Solo i fiori ritratti ricrescono. Per scatenare un nuovo spruzzo serve un altro contatto.

![Prova di Miopia Blu su ripiani sfalsati. I fiori luminosi sono ancora attivi](fulmen-miopia.png)

## Piazzamento nell’editor

Apri Fulmen e scegli **Pericoli autoctoni**. Prova il percorso sia in discesa sia in risalita prima di pubblicare.

| Pennello | Posizione e controllo |
| --- | --- |
| Pippilettrico ×5 o ×10 | Clicca al centro sotto un soffitto d’acciaio. Imposta da 0 a 1 ala per cinque, da 0 a 2 per dieci. |
| Saldatore | Scegli la variante e clicca al centro di cinque celle orizzontali libere. La rotaia è sullo sfondo e non richiede un soffitto. |
| Fungo elettrico | Collega almeno due cappelli entro 4,5 m senza roccia in mezzo. Controlla l’avviso di fungo isolato. |
| Corazzap | Scegli un ripiano con spazio di rincorsa. Verifica dove atterra se cade. |
| Miopia Blu | Clicca in una cella libera per fissare il centro sullo sfondo. Controlla in anteprima i fiori esposti e lascia spazio per schivarli. |

In **Terreno e scale** puoi cambiare la finitura dell’acciaio con piastre, griglie e condotti. Mantieni libero l’accesso alla prima scala.

## Decisioni aperte

- Definire la flora innocua, le sue reazioni, il pennello e il modo di scoprirla nell’album. Miopia Blu e funghi elettrici sono pericoli.
- Scegliere quali creature reagiranno alle scariche e quale gas sconfiggerà Corazzap.
- Definire l’indicatore della carica, l’animazione di recupero del jetpack e la scena in cui Robbie proietta l’ologramma di Nina.
- Dopo il blocco della mappa, rifinire l’ambiente e verificare la leggibilità dei segnali sui ripiani.
