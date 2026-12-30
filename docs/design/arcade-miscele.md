# Spedizioni Arcade · Gas e miscele

[Indice](README.md) · [Raccolta e trasporto](ocra-gas-e-pericoli.md) · [Poteri degli animali](ocra-poteri.md)

## Cosa puoi fare in partita

L’aspiratore raccoglie **gas verde** e **gas viola**. Il fucsia sulla fascia del lanciabombe indica il viola. La nave somma le quantità depositate per colore. Una bomba richiede il 100% di un colore e 2 diamanti blu. La nube dura 4 secondi, si ferma contro la roccia e non si può riaspirare. Su Nox il viola calma temporaneamente il fungo a soffietto.

### Dove raccogliere i due gas disponibili

Questi sono esempi tratti dalle [mappe delle spedizioni](../../arcade/sites.gd). Le coordinate indicano il centro orizzontale della zona e la profondità del pavimento in metri. Le ascisse negative sono a ovest dell’origine della mappa.

| Pianeta | Gas verde | Gas viola (fucsia) |
| --- | --- | --- |
| Ferrum | x = 7 a 4 m, x = −16 a 8 m | x = −4 a 9 m, x = −14 a 20 m |
| Nox | x = −15,5 a 4 m, x = 12,5 a 4 m | x = −7 a 20 m, x = 21 a 32 m |
| Abisso | Nessuna nube verde naturale | x = 8 a 5 m, x = −21,5 a 6 m |

### Funghi elettrici

I [funghi elettrici](../../arcade/electric_fungi.gd) sono esclusivi di **Fulmen**. Le reti pulsano indipendentemente dai temporali e dalle scale elettrificate. Nel prototipo né il gas verde né il viola li distruggono. Nel design la raccolta richiederà una bomba speciale ancora da definire. La prima deve essere ottenibile senza i frammenti che permette di raccogliere.

Due funghi possono collegarsi entro 4,5 metri se il tratto è libero da rocce o blocchi. Il collegamento diretto sparisce quando un terzo fungo vede entrambi e ciascuno dei due tratti è più corto del diretto. La rete ricalcola i collegamenti quando cambia la visibilità tra i cappelli. Le scariche cambiano forma e il danno segue il loro tracciato. I funghi collegati pulsano insieme. Dopo tre pulsazioni la rete resta attiva per 3 secondi. Il contatto costa ¼ di cuore ogni 0,35 secondi. Segue una pausa di 3 secondi.

Le regole si trovano nel [laboratorio](../../arcade/laboratory.gd), nella [spedizione](../../arcade/rush.gd) e nella [nube della bomba](../../arcade/gas_burst.gd). Le combinazioni qui sotto sono **proposte da provare**. Il laboratorio attuale prepara bombe di un solo colore.

## Ingredienti raccoglibili

**Regola generale.** Le mappe non contengono mai ingredienti già pronti, nemmeno nascosti nella roccia. Ogni ingrediente nasce da un’azione del giocatore. La mappa può contenere la fonte, per esempio un fungo elettrico. La lista completa e le ricette che consumano gli ingredienti sono da definire.

### Dalla prima spedizione al bunker di Fulmen

Gli ingredienti dello stesso tipo condividono una bolla con il contatore delle unità. Al portello passano nelle scorte. Il jetpack si installa direttamente e lascia la bolla libera.

| Pianeta | Azione e ricompensa | Limiti della prova |
| --- | --- | --- |
| Cenere e Ocra | Nel tutorial si raccolgono diamanti. Su Ocra le [ricompense autoctone](ocra-gas-e-pericoli.md#ricompense-di-ocra) sono in progetto. | L’esca dell’Agave non è un ingrediente. |
| Viridia | Il Saltabaccello aperto lascia due gusci alla morte. La Soffialia lascia un Pezzo d’ala fatato. | Il succo della Liana è previsto. Il Bocciolo pendulo è innocuo. |
| Ferrum | Colpisci Rimbombo dopo l’urlo per una Goccia d’urlo. Sgretola col raggio il Cirripede morto per 1–3 unità di Cenere di ferro. | Il gas verde per il Cirripede è provvisorio. |
| Fulmen | Ogni Pippilettrico eliminato con una bomba può dare un’ala. La riserva è di 0–1 per cinque individui o 0–2 per dieci. | Più bombe condividono la riserva. Si rinnova solo dopo un atterraggio altrove e il ritorno. |
| Fulmen, prova | Corazzap lascia una Scaglia dura elettrica. | Gas verde solo nel test. Miopia Blu e Saldatore non danno ingredienti. |
| Duna | Il Gemmivoro lascia una Gemma madre bianca alla morte. Attendi che si dissipi la nube di acido. | Ricetta da definire. |
| Duna | Il Verme antipatico lascia un Dente di verme antipatico alla morte. | Ricetta da definire. |

Il gas di [Miopia Blu](fulmen.md#miopia-blu) è un attacco. Il suo effetto visivo può sovrapporsi tre volte. Non entra nelle ricette del laboratorio.

### Succo di liana affamata

**Previsto su Viridia.** Si otterrà uccidendo la Liana affamata con un metodo ancora da definire. La goccia rosa che tradisce il bocciolo è solo un indizio. Il laboratorio elenca il succo tra gli ingredienti in preparazione.

### Pezzetti di funghi elettrici maledetti

**Giocabile solo su Fulmen.** Seleziona la modalità provvisoria **Sovraccarico** con **6**, con un clic sul sesto strumento o con **B** entro 10 m dai funghi. Usa una carica del caricatore delle bombe normali.

1. Aspetta le tre pulsazioni. Puoi cominciare a caricare il tiro in anticipo. Rilascia mentre i fulmini sono visibili.
2. All’atterraggio esplodono solo i funghi in scarica al momento del lancio, ancora presenti, nel raggio della bomba e senza roccia di mezzo. Il tiro resta valido se la scarica finisce durante il volo. Un lancio anticipato consuma la carica senza produrre pezzetti. La corrente non propaga l’esplosione lungo la rete.
3. Ogni fungo esploso libera **3 pezzetti**. Rimbalzano, poi fluttuano sopra il terreno. Si raccolgono per vicinanza o con l’aspiratore, come i diamanti.
4. Il contatore distingue i pezzi in viaggio da quelli a bordo. Entrare nella nave li deposita per la spedizione corrente. Alla morte si perdono solo quelli in viaggio. Occupano una bolla per tipo, non valgono diamanti e non fanno avanzare l’obiettivo economico.

**Prova su Fulmen.** Nella sala profonda lancia su due funghi vicini e lascia il terzo fuori dal raggio. Raccogli sei pezzi e depositali. Ripeti il tiro durante il preavviso in un’altra rete e verifica che non cada nulla. Il deposito deve restare a sei anche dopo la morte.

## Ingredienti e costi in diamanti

Il [valore dei diamanti](../../arcade/gem_economy.gd) permette di confrontare le ricette. **Un diamante verde vale due diamanti blu.** I prezzi sono espressi in diamanti blu equivalenti. Si può pagare anche con il ricavato di diamanti di altri colori.

| Preparazione | Ingredienti per una bomba | Costo in diamanti equivalenti | Stato |
| --- | --- | --- | --- |
| Verde o viola pura | 100% del gas scelto | 2 blu oppure 1 verde | Giocabile |
| Ciascuna delle 24 miscele elencate sotto | 50% del primo gas e 50% del secondo | 2 blu oppure 1 verde | Costo comune ipotetico di 2 diamanti blu |

**Esempio di scelta tra Nox e Viridia.** Con il 100% di viola, il 50% di verde e 2 diamanti blu puoi preparare una bomba viola per calmare il fungo a soffietto. Se introducessimo **Esca quieta**, potresti invece usarla per avvicinare Luccivola. Ti resterebbe il 50% di viola. In entrambi i casi, per attraversare la rete elettrica puoi aspettare la pausa tra due scariche.

## Dodici gas ed effetti proposti

Le prime due righe propongono usi aggiuntivi dei colori esistenti. Le altre dieci introducono gas immaginari. Ogni riga suggerisce un luogo di prova, un segno riconoscibile anche senza colore e un effetto della bomba pura. Per i dieci nuovi ingredienti la seconda colonna indica una possibile zona di raccolta. Per provare ricette che abbinano gas di pianeti diversi serviranno entrambe le fonti sulla stessa mappa di prova.

| Gas | Zona di prova proposta | Segno della nube | Effetto proposto e limite |
| --- | --- | --- | --- |
| Verde | Viridia, radici | Spirali verso il centro | Attira i piccoli di Corallo già usciti. Il contatto resta pericoloso. |
| Viola | Viridia, galleria delle spore | Anelli che si stringono | Interrompe la carica del Blob Elettrico. Alla fine della nube riparte il preavviso completo. |
| Ambra | Ocra, terrazze | Gocce lente | Rallenta i diamanti in caduta sopra un pozzo. Quando la nube svanisce ricominciano a cadere. |
| Brina | Nox, riva del lago | Stelle a sei punte | Forma un gradino sul pelo dell’acqua dolce. Si incrina un secondo prima di sciogliersi. |
| Eco | Ocra, gallerie cieche | Doppi archi | Fa risuonare le pareti sottili dietro cui c’è aria. Tace davanti a minerali e varchi speciali. |
| Perla | Nox, sacche d’aria | Bolle concentriche | Porta una bolla d’aria sotto il pelo dell’acqua. Al primo contatto restituisce due secondi di fiato. |
| Resina | Viridia, tronchi cavi | Fili pendenti | Trattiene sulla parete il primo blocco di terra rimasto senza appoggio in una prova di frana. |
| Vento | Ocra, fondo di un pozzo | Frecce ascendenti | Una corrente solleva tuta e diamanti fino alla prima sporgenza libera. |
| Ombra | Nox, nicchia asciutta | Mezzelune | Nasconde la coda delle bolle al Ladro finché resta nella nube. Una bolla già rubata resta al Ladro. |
| Prisma | Ocra, nicchia di quarzo | Piccoli rombi | Proietta sul suolo l’ordine di uscita delle punte per un ciclo. |
| Polline | Viridia, tappeto di muschio | Grani a coppie | Traccia le ultime impronte dell’animale passato sulla superficie raggiunta. |
| Rame | Viridia, grotta elettrica | Zigzag corti | Attira la prossima scarica di un Blob Elettrico sul punto d’impatto. La rete dei funghi resta attiva. |

## Ventiquattro miscele proposte

Per ogni ricetta si propone di usare **due gas diversi al 50% ciascuno e 2 diamanti blu** per una bomba. L’ordine è indifferente. Con un solo posto di carico si possono portare i due campioni in viaggi separati. Prima della conferma si leggono bersaglio, effetto e scorte residue. Con 49% e 100% la preparazione si ferma e indica quale 1% manca.

Ogni miscela produce solo l’effetto descritto. Per esempio, una bomba contenente il 50% di viola lascia intatti i funghi elettrici. Due nubi sovrapposte in galleria non fabbricano nuove miscele. La nube dura 4 secondi salvo durata esplicita, rispetta la roccia e non genera altro gas raccoglibile. I due simboli sulla bomba ne ricordano gli ingredienti.

### Animali e ritorno alla nave

| Ingredienti | Miscela | Cosa cambia nella grotta |
| --- | --- | --- |
| Verde + Viola | Esca quieta | Luccivola si avvicina al centro e si posa per un secondo. Serve un posto libero per portarla con sé. |
| Verde + Polline | Sentiero profumato | Mossback segue la striscia di muschio fino al primo gradino che non riesce a superare. |
| Perla + Polline | Scia di bolle | Sulla superficie appaiono le tracce del passaggio di Echofin sotto la nube. |
| Ombra + Eco | Falso carico | Una bolla sonora distrae il Ladro a pancia vuota fino al primo tentativo di furto. |
| Ambra + Vento | Rete di raccolta | Solleva i diamanti liberi e li trattiene al centro. Bisogna avvicinarsi per raccoglierli. |
| Prisma + Ombra | Filo di ritorno | Una linea collega l’astronauta alla bolla rubata se entrambi sono in vista della nube. Si spezza dietro una parete. |

### Scavo e attraversamento

| Ingredienti | Miscela | Cosa cambia nella grotta |
| --- | --- | --- |
| Eco + Prisma | Finestra | Disegna il profilo della prima cavità vuota dietro una parete sottile, senza rivelarne gli abitanti. |
| Ambra + Resina | Presa | La parete trattiene gli stivali per un salto. Il segno si stacca dopo la spinta. |
| Brina + Vento | Scalino sospeso | Una lastra di brina sale di un metro e si ferma sotto il primo ostacolo. |
| Perla + Vento | Risalita | Una colonna di bolle accelera la risalita in acqua. Non ripristina il fiato. |
| Verde + Resina | Trampolino | Il muschio si gonfia sul terreno asciutto e restituisce un salto alto, poi si affloscia. |
| Viola + Eco | Pietra tenera | Una pulsazione evidenzia la pietra ordinaria che il raggio iniziale può rompere in un colpo. Breccia, quarzi e varchi restano intatti. |

### Blob e inseguimenti

| Ingredienti | Miscela | Cosa cambia nella grotta |
| --- | --- | --- |
| Verde + Rame | Parafulmine | Un’esca induce il Blob Elettrico a mirare in una direzione scelta dal giocatore. Il fascio resta pericoloso. |
| Brina + Resina | Suola fredda | Il primo Blob Rosso che atterra sulla chiazza impiega un secondo in più a ripartire. |
| Ombra + Polline | Impronte nere | Le zampe di Pepe lasciano una traccia visibile anche sul soffitto. Il morso mantiene il suo preavviso. |
| Viola + Vento | Corrente laterale | Devia lo sputo verde nel verso del lancio. La prima parete lo arresta. |
| Ambra + Eco | Richiamo a terra | Il Corallo adulto salta verso il punto del rumore. I frammenti restano liberi di inseguire la tuta. |
| Brina + Ombra | Nebbia bassa | Il Viola perde la mira vicino al pavimento. La scia già emessa continua a contaminare. |

### Pericoli e vie alternative

| Ingredienti | Miscela | Cosa cambia nella grotta |
| --- | --- | --- |
| Prisma + Rame | Mappa della scarica | Durante le tre pulsazioni mostra per terra la sagoma della prossima rete. La corrente segue il ciclo normale. |
| Eco + Rame | Conto alla rovescia | Ogni impulso dei funghi produce una nota diversa. La terza lascia una breve traccia sul bordo del visore. |
| Brina + Prisma | Ghiaccio sonoro | Fa vibrare la superficie sopra gli spuntoni di Nox durante il loro preavviso. |
| Resina + Polline | Filtro di muschio | Blocca il prossimo sbuffo del fungo a soffietto. Il cappello resta visibile e ricomincia a gonfiarsi dopo la pausa. |
| Ambra + Prisma | Meridiana | Sul ripiano sicuro di Ocra appare un arco che si consuma fino alla prossima colata di lava. |
| Perla + Resina | Goccia sospesa | Sotto una cascata resta una goccia che lava una volta la tuta al passaggio, senza ripristinare cuori. |

## Ordine di prova

1. **Fulmen, con i due colori attuali.** Prova prima il corridoio senza gas. Dopo il terzo lampo, aspetta che sparisca la rete e torna indietro senza danni. Prova poi il verde e il viola sui funghi elettrici. Verifica che entrambi lascino intatti i cappelli e che la rete si riattivi. Su Nox, sul fungo a soffietto il viola deve ancora produrre l’effetto calmante.
2. **Ocra, una sola nuova fonte di Eco.** Confronta l’indizio acustico di Eco puro con la scorciatoia di Pietra tenera. Verifica che il raggio di livello 1 lasci intatti la roccia compatta e i sostegni dei quarzi al primo impulso.
3. **Nox, un bivio sommerso.** Metti Perla e Vento in due nicchie asciutte. Lancia dalla riva. Compara l’aria extra di Perla con la risalita veloce della miscela. Ripeti a scorte esaurite per controllare che resti possibile riemergere.

Per ogni prova annota quale bomba è stata scelta, quale strada ha aperto e che cosa il giocatore ha rinunciato a fare con le stesse scorte. Se si sceglie sempre la stessa ricetta, cambia prima la stanza e poi il costo.

<a id="robbie"></a>
## TODO · Robbie collega le scoperte

**Da progettare.** Robbie annota la prima volta che Elio vede una risorsa o incontra un pericolo. Basta osservarlo, anche se Elio non può ancora raccoglierlo. Il diario distingue la scoperta dalla quantità in stiva.

Al livello X, ancora da definire, Robbie confronta gli appunti con le ricette. Quando riconosce tutti gli elementi di una combinazione, prende la parola e aggiunge la ricetta al diario. La scheda mostra cosa manca per prepararla. Se il giocatore chiude il messaggio, può rileggerla a bordo.

**Esempio di dialogo da valutare** — «Ehi, Elio! Ho capito come usare il gas viola contro quei funghi elettrici!»

Il dialogo illustra il momento della scoperta. L’uso del gas viola nella bomba speciale resta da decidere. Per suggerire la prima bomba basta aver osservato il bersaglio e scoperto i materiali richiesti.

**Prova di progressione.** Inverti l’ordine delle due scoperte e prova il potenziamento prima, fra le due e dopo entrambe. In tutti e sei i casi Robbie consulta anche le vecchie note e interviene una sola volta, appena tutte le condizioni sono soddisfatte. Un nuovo incontro o il rientro sulla nave non ripetono l’annuncio.
