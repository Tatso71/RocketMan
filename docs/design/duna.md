# Duna · Lista di lavoro

[Guida di design](README.md) · [Mondi e creature](atlante-fauna.html#Duna) · [Catalogo del pianeta](planets.md#duna) · [Fulmen](fulmen.md)

**Mappa grande giocabile, prima stesura** — Duna è nel launcher, nell’editor e nella campagna. Si raggiunge da Fulmen con 5 tacche. La [scena di prova](../../arcade/duna_sandbox.tscn) usa la stessa mappa. Avvio diretto con `sh tools/godot.sh arcade/duna_sandbox.tscn`.

### Orientarsi nella prima stesura

La [geometria](../../arcade/duna_mine.gd) e i [piazzamenti ufficiali](../../arcade/maps/duna.json) si modificano insieme dall’editor. Le coordinate X crescono verso destra. La profondità è espressa in metri sotto la superficie.

| Profondità | Percorso |
| --- | --- |
| 0–13 m | Scendere a destra della nave a X −2 oppure dall’ingresso orientale a X 33. A ovest le scale nell’arenaria portano alle Pulci. A est si incontrano il Gemmivoro e una colonna di sabbia. |
| 20–26 m | Il fiume secco alterna passaggi esposti e nicchie. L’erba e le gocce segnalano le tane di Lingualunga. |
| 32–39 m | Attraversare i corridoi di monolite tra i getti. Il cuore è all’estremità est a 32 m. |
| 45 m | Le scale a X −16 e X 15 collegano i due lati della cava. Il pacchetto da quattro è nascosto sotto il margine ovest. |

Prima distribuzione da equilibrare in editor. Ci sono 4 Vermi, 4 Gemmivori, 5 Lingualunga, 8 Spore nelle tre taglie, 40 Pulci, 8 Blob, 10 getti e 141 diamanti liberi. Le zone umide hanno 45 piante, 56 ciuffi e 12 punti di gocciolamento. Il [test della mappa](../../tests/integration/duna_map_smoke.gd) controlla i collegamenti a piedi e su scala, i getti e i piazzamenti dopo il salvataggio.

### Piazzare una fessura

In **Pericoli autoctoni → Fessura di sabbia → Crea** scegli il verso, la larghezza (1–4 m) e la portata (1–24 m). Clicca in una cella libera del sottosuolo. Per i getti orizzontali scegli la cella più bassa della bocca, per quelli verticali la cella centrale. Con **Modifica** clicca sulla freccia o sulla fascia colorata e cambia i valori nel pannello. Con **Cancella** clicca sulla freccia da rimuovere.

Il contorno indica la portata massima, il riempimento mostra la parte raggiunta dalla sabbia. Le rocce bloccano solo la porzione che intercettano. Lo scavo riapre il passaggio. Per ripararsi sulla scala bisogna portare il casco sotto il getto. I granelli anticipano il verso durante la calma. Tutte le fessure seguono la stessa tempesta.

- [x] Dune ferme, parallasse delle piante decorative, crosta ocra e rame, sottosuolo prugna. La luce entra dalle aperture in superficie.
- [x] Due accessi dalla superficie e 30 scale fino a 45 m di profondità. A ovest della prima scala, la galleria di prova mostra il monolite sfaccettato in forme diverse, tra cui una colonna, un arco e una cornice cava. Il corridoio di 10 m ha pareti di arenaria levigata indistruttibile e una scala di fuga a metà.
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

## 2 · Una spedizione estesa, giocabile e modificabile

- [x] **Accesso.** Tracciato in [Sites](../../arcade/sites.gd), [destinazione giocabile](../../arcade/editor/map_design.gd), launcher, editor, orbita e atterraggio.
- [ ] **Batteria.** Verificare in partita che prima della partenza da Fulmen si possa ottenere il livello III, pari a 5 tacche. Provare anche il rifiuto con 4. Controllare che menu nave e carta indichino la stessa carica.
- [ ] **Percorso.** Aprire un pozzo centrale fra conca e fiume secco. Provare discesa, scavo e risalita con le scale, sia con il jetpack sia senza. Su Fulmen si può ripartire senza raccoglierlo.
- [ ] **Scopo della visita.** Scegliere con Paolo l’obiettivo, l’indizio di storia e gli interventi di Robbie. Oro, riserva idrica e riparo dalla sabbia sono spunti del catalogo. I 600 blu e gli 8 Nuclei appartengono al progetto precedente.
- [ ] **Rientro.** Provare decollo anticipato, ritorno gratuito dalla stessa orbita, visita a un altro pianeta e rientro. Controllare scavi, raccolte, depositi e ripristino degli incontri.

## 3 · Tempesta, fauna e flora

- [x] **Fessure di sabbia.** Quattro direzioni, larghezza e portata configurabili, anteprima, ostacoli dinamici, salvataggio e prova. [Test di integrazione](../../tests/integration/duna_editor_smoke.gd).
- [ ] **Compagno.** Confrontare [catalogo](creatures.md) e atlante. Sabbuffo, Dorimio e Fosfolino sono candidati di Duna. Argillotto compare nell’atlante di Duna ma il catalogo lo assegna a Ferrum. Risolvere la discrepanza prima del piazzamento. Il designer propone di provare prima Sabbuffo, che anticipa le tempeste.
- [ ] **Recupero.** Verificare trasporto in bolla, deposito in nave, disponibilità in squadra e persistenza fra pianeti senza duplicati.
- [x] **Flora paludosa.** Cinque piante innocue in primo piano. Avvicinati a ciascuna per scoprirla nell’album.
- [x] **[Cinque pericoli autoctoni](atlante-fauna.html#Duna-pericoli).** Tutte e cinque le specie sono presenti nel livello e modificabili con i pennelli di Duna.
- [x] **Blob manuali.** In Pericoli generici puoi collocare tutte e sette le specie, anche con peso zero. Restano senza fenditura e senza rigenerazione. Vale per tutte le mappe tranne Cenere. Il Ladro resta unico.
- [ ] **Blob dalle fenditure.** Definire [famiglie, pause e divisioni](../../arcade/blobs.gd). Provare le fenditure senza sovrapporre il primo incontro alla prima tempesta.

### Verme antipatico

**Aspetto approvato · Variante 2, Tre scalpelli.** Il verme è senza occhi. Tre mandibole color ocra circondano la bocca dentata. La corazza è composta da segmenti sfaccettati color terracotta che si sovrappongono lungo il corpo.

![Verme antipatico di Duna](../../arcade/album/stickers/verme_antipatico.png)

- [x] **Primo incontro giocabile.** Nella galleria a 4 m, a destra della prima scala, il verme cerca uno sbocco vicino a Elio entro il suo raggio di udito (10 m di base). La distanza si misura dalla testa a ogni cambio di cella. I vermi cacciano indipendentemente e possono incrociarsi. A ogni passo sceglie la via più breve tra le rocce scavabili connesse sui quattro lati, comprese le vene di diamante. Aggira vuoti, acciaio e lastroni quando esiste una via alternativa. Se Elio scava sul percorso, il verme ricalcola la strada.
- [x] **Traccia.** La testa e i quattro segmenti successivi fanno sporgere le rocce esposte di circa 12, 9, 6,5, 4 e 2 cm. Il corpo segue le svolte della testa. Il verme accelera a scatti tra 6 e 9 m/s e rallenta brevemente in curva. In profondità le rocce avanzano verso la camera e lasciano intravedere la corazza. Fumo di polvere e pietrisco fine segnalano la testa. Il fruscio segue distanza e velocità. Il movimento è visivo e le collisioni restano ferme. Al preavviso della tempesta il verme sospende la caccia. Se è già emerso, termina l’attacco.
- [x] **Morso.** Il blocco trema, il verme emerge da pavimento, parete o soffitto e divarica le tre mandibole. Da ogni superficie attacca dritto se Elio è in asse. Oltre mezzo metro di scarto piega il collo a L verso Elio. Raddrizza il collo se lo scarto scende a 30 cm durante l’emersione. Se Elio fugge nella prima metà del preavviso, il verme può riprendere la caccia. Blocca la mira soltanto per gli ultimi 0,16 s dell’affondo. Il danno di prova è mezzo cuore alla chiusura. Si può schivare saltando o arretrando. La barra ha cinque tacche e compare solo dopo un colpo. Sparisce dopo cinque secondi o appena la testa torna sottoterra. Il raggio toglie una tacca. Una bomba che raggiunge il verme già emerso ne toglie tre. Se la bomba scava la roccia che lo nasconde, escono tutti e cinque i segmenti anche quando la bomba libera soltanto la coda. Lo scavo lo espone al raggio senza danno da esplosione. Il verme cade, appoggia il ventre e si distende a partire dalla testa. Gli anelli seguono a intervalli di 78 ms, anche al rientro. Se indisturbato, prova a rientrare dopo almeno 0,95 s e solo a terra. Cerca un percorso di cinque rocce scavabili distinte, ingresso incluso, collegate per lato anche in curva. Se lo scavo interrompe il percorso e manca un’alternativa, resta esposto. Dopo il morso resta vulnerabile per 0,30 s, poi si rituffa e fugge per tre celle. Un colpo interrompe subito l’attacco e allunga la fuga a quattro celle, se il terreno lo permette. Conserva i danni tra le emersioni.
- [x] **Editor.** In Pericoli autoctoni scegli Verme antipatico e clicca su una roccia scavabile anche in profondità oppure nello spazio appena sopra. Con lo stesso pennello seleziona un verme e regola **Udito** da 1 a 40 m. Il cerchio indica la portata iniziale. [Test del verme](../../tests/integration/duna_worm_smoke.gd).
- [x] **Ingrediente.** Ogni verme ucciso lascia un Dente di verme antipatico. Cade fuori dalla tana e fluttua sopra il terreno. Robbie trasporta i denti in una bolla dedicata fino alla nave.
- [ ] **Da decidere.** Ricetta e rigenerazione.

### Gemmivoro

- [x] **Prova in galleria.** Il coleottero senza occhi parte con tre diamanti blu. Pattuglia il pavimento e raccoglie altri diamanti liberi fino a un totale di dieci. Le gemme formano un mucchio sul dorso e mantengono il proprio colore. Si muove indipendentemente dal vento. Quando vede Elio a portata, apre le ali d’ambra per 0,55 s, si solleva e carica. Un morso costa un cuore.
- [x] **Aggressività.** Con dieci gemme attacca entro 3 m e riposa 1,6 s dopo la carica. Con le tre iniziali passa a 6 m e 0,9 s. A dorso vuoto arriva a 8 m e 0,5 s. Ogni gemma persa aumenta gradualmente portata e frequenza.
- [x] **Serie di morsi.** Prima di fuggire tenta un affondo con 7–10 gemme, due con 4–6 e tre con 0–3. Ogni affondo ha il suo preavviso e conta anche se Elio lo schiva. Se Elio esce dalla portata o si ripara dietro una roccia, la serie si interrompe. Il primo colpo a terra provoca subito la serie in base alle gemme rimaste dopo il colpo, anche oltre la normale portata di avvistamento se Elio è visibile. Altri colpi a terra staccano gemme senza azzerare il preavviso o i morsi rimasti. Abbatterlo in volo interrompe la serie.
- [x] **Recupero.** A terra un colpo stacca una gemma. In volo libera tutte le gemme e il coleottero cade stordito. I diamanti rimbalzano e restano raccoglibili. Il Gemmivoro aspetta due secondi prima di poterli riprendere. A corazza vuota basta un ultimo colpo a terra per eliminarlo. Una bomba normale ha lo stesso effetto di un colpo di fucile.
- [x] **Fuga.** Fugge al termine della serie. Se viene abbattuto in volo, cade sul dorso e agita freneticamente le zampe. Resta vulnerabile per 1,05 s, inclusi gli ultimi 0,2 s in cui si ribalta prima di decollare. Si allontana di 3–4 m se ha spazio. Appena atterra prepara un contrattacco se vede Elio a portata, altrimenti cerca diamanti sul piano raggiunto. Il ronzio segue l’apertura delle ali e la distanza da Elio.
- [x] **Gemma madre.** Alla morte il carapace si rompe e sprigiona acido per 2,45 s. Entro 1,65 m infligge un cuore al contatto e uno ogni secondo, fino a tre cuori, senza spinta. La roccia ripara Elio. Rimane una Gemma madre bianca a forma di corona di cristalli, un ingrediente flottante da portare alla nave in bolla.
- [x] **Editor.** In Pericoli autoctoni scegli Gemmivoro e clicca la cella libera sopra un pavimento. Lascia spazio per la carica. I diamanti sullo stesso piano sono facoltativi. [Prova di raccolta, combattimento ed editor](../../tests/integration/duna_gemmivoro_smoke.gd).
- [ ] **Distribuzione.** Rivedere i quattro incontri a 6, 26, 39 e 45 m dopo il playtest.

### Spora di morte

- [x] **Editor.** In Pericoli autoctoni scegli ×10, ×15 o ×20. Clicca la cella libera sopra un pavimento con spazio per la corolla. Le tre taglie condividono la stessa voce nell’album, scoperta avvicinandosi al fiore o subendo il danno di una spora.
- [x] **Distacco.** Ogni sparo sul fiore, nuovo contatto con una creatura o raffica libera da 2 a 5 spore casuali, fino a esaurimento. Nel sottosuolo serve un getto di sabbia che raggiunga il fiore. Una creatura ferma a contatto o un getto continuo contano una volta sola.
- [x] **Ricrescita.** Ogni spora ha un timer di 20 secondi dal distacco. I germogli si aprono con un piccolo scatto in ordine casuale, sfalsati di 45–65 ms. Quelle già in volo continuano a fluttuare senza gravità fino al contatto con Elio o con il gas X. Ciascuna si consuma al contatto e costa ⅛ di cuore se Elio è vulnerabile. [Prova di gioco ed editor](../../tests/integration/duna_spore_smoke.gd).
- [x] **Radici e bombe.** Le radici proteggono il blocco sotto il fiore vivo e avvolgono solo le rocce scavabili. Una bomba non idonea scuote la pianta, che oscilla sulla base ed espelle tutte le spore mature in un solo colpo. Ricrescono dopo 20 secondi.
- [x] **Bomba al gas X.** La nube dura 4 secondi e dissolve le spore in volo che raggiunge. Se raggiunge il centro del fiore, la pianta si contorce e sfuma al nero senza espellere altre spore. Ogni spora ancora attaccata diventa un diamante. La ripartizione è 50% blu, 25% rossi e 25% viola, arrotondata alle proporzioni più vicine con sorteggio in caso di parità. La ricrescita si ferma e il blocco torna alla sua resistenza naturale. Le rocce schermano il gas. Il gas definitivo resta da scegliere. Il verde è provvisorio nelle prove dell’editor.

### Pulce degli alberghi

Ogni pulce ricorda il punto di posa. Entro 6 m si muove liberamente, tra 6 e 10 m preferisce progressivamente il rientro e oltre 10 m cerca di tornare. Gli attacchi possono portarla fuori zona. Se almeno tre pulci tranquille condividono una cella per 2 s, una sola prova a volare verso una cella libera o cambia direzione. Il gruppo può disperdersi ancora dopo altri 2 s.

![Pulci sulla roccia e sulla parete di fondo](duna-pulci.png)

- In **Pericoli autoctoni → Pulce degli alberghi**, scegli *Macchie* e clicca una cella vuota. Ripassa sulla stessa cella per cambiare colore. Vicino a un blocco la pulce si aggrappa alla superficie. Più lontano cammina sulla parete di fondo, vista di dorso al 70% della scala.
- Corsa, atterraggi pesanti, scatti, spari ed esplosioni accendono le macchie. Solo una pulce alla volta può reagire attaccando entro 4,2 m. Dopo 3 secondi di silenzio le macchie si spengono. Le pulci volano anche spontaneamente tra le superfici. Durante questi voli non mordono e non rilasciano gas.
- Il morso in salto toglie ¼ di cuore. In volo la pulce può rilasciare una nube verde che toglie ⅛ di cuore una sola volta. Schiva il salto e allontanati dalla nube.
- Sul fondo le pulci possono passare dietro le rocce. Se rompi un blocco che ne nasconde una o più, escono in uno sbuffo di polvere. Ogni blocco ha il 75% di probabilità di provocare un contrattacco. Una sola pulce per blocco lampeggia per 0,4 s prima di attaccare, le altre fuggono. Se una bomba ne scopre diverse, gli attacchi partono a 0,65 s di distanza.
- Il raggio colpisce anche le pulci visibili sul fondo, con un bersaglio ridotto al 70% come il modello. La roccia le protegge. Basta un colpo. La bomba può raggiungerla anche sul fondo se è allo scoperto. Le macchie nere non danno premi. Quelle blu, verdi, rosse, viola o gialle garantiscono un diamante del rispettivo colore.

### Lingualunga e le grotte umide

![Lingualunga nella grotta di Duna](duna-lingualunga.png)

- **Pericoli autoctoni → Lingualunga.** Clicca la cella vuota sopra il pavimento. La rana verde oliva con macchie fucsia dorme mezza interrata. Se perde di vista Elio per 0,18 secondi, cerca piante o erba raggiungibili con un balzo fino a 3,8 m, preferendo allontanarsi da Elio. Si assesta sollevando terriccio e dorme immobile. In attacco alterna salti corti e balzi fino a 5 m. Se Elio arretra può scavalcarlo e voltarsi prima di gonfiare la gola ambrata per 0,24 secondi. I soffitti bassi limitano i salti. Salta prima che la lingua ti afferri. Alla bocca perdi mezzo cuore e la lingua ti scaglia via con uno schiocco. Una roccia ferma la lingua e la presa si interrompe prima di un getto attivo.
- **Combattimento.** Ha 5 punti energia. Le cinque tacche mostrano anche i mezzi punti per 5 secondi dopo ogni colpo e spariscono quando si interra. Allo scoperto il raggio toglie 1 punto e una bomba ne toglie 3. Recupera 1 punto appena finisce di interrarsi e poi 1 ogni 5 secondi di sonno, fino a 5. Mezza interrata subisce metà danno, anche dalle bombe. Un colpo non letale la fa balzare fuori per attaccare se vede Elio o fuggire se non lo vede. Durante il traino Elio non può sparare e perde la carica del lancio senza consumare la bomba. Se vede Elio quando viene ferita, lo insegue e contrattacca. I colpi successivi non azzerano la carica. Alla morte si disgrega e lascia una **Lingua appiccicosa fuxia**, ingrediente flottante da portare in bolla alla nave.
- **Piante.** Tifa ramata, Rosetta di fango, Felce a riccio, Carice bruna e Soldinella sono cinque pennelli separati. Scegli una scala dal 25% al 100% prima di posarle, anche nella cella della rana. La Tifa e la Felce sono più alte del 35%. Le fronde si piegano al balzo e durante la carica.
- **Erba → Erba palustre.** Trascina nelle celle vuote sopra il pavimento. L’erba si piega al passaggio di Elio e sta davanti alla pianta, che a sua volta copre Lingualunga. Puoi dipingere i tre strati in qualsiasi ordine. Clicca nella cella vuota sopra il pavimento per collocare più piante e ciuffi sullo stesso blocco. La radice segue il cursore in orizzontale e si appoggia al suolo. Il cerchio rosso indica la radice più vicina per la gomma selezionata. Usa *Togli erba*, *Togli pianta* o *Togli pericolo* per cancellarli separatamente.
- **Elementi ambientali → Gocce d’acqua.** Clicca nella cella vuota subito sotto il soffitto. La goccia si forma sulla punta della roccia e si rompe sul primo blocco sottostante. Lo scavo cambia il punto d’impatto. È un indizio visivo, senza accumulo d’acqua o effetti sull’intelligenza della rana.

[Prova di gioco e pennelli](../../tests/integration/duna_frog_smoke.gd)

### Altre due idee da provare

1. **Granchio specchio** alza una chela di quarzo e devia il raggio verso il soffitto. Elio può scavalcarlo per colpirlo alle spalle o aspettare che abbassi la chela per avanzare.
2. **Falena del deserto** si aggrappa al lato riparato di una roccia prima della raffica. Indica un rifugio, ma quando riapre le ali scuote via la sabbia. Elio deve lasciarle spazio appena torna la calma.

## 4 · Mappa completa, audio e collaudo

- [x] [Tema originale di Duna](../../arcade/music/duna.wav) approvato e integrato nella sandbox. Loop di 60 secondi a 112 BPM sul canale musica.

- [ ] **Geografia.** Valutare cresta di sabbia, arco dorato, letto di argilla e cava di fosfati dell’atlante. Distribuire scale, diamanti, deviazioni e ripari. Decidere se la riserva idrica è giocabile. In quel caso provare l’uscita dall’acqua costruendo una scala.
- [ ] **Figurine.** La roccia a (−24, −46) contiene un pacchetto da quattro. Il [piano dell’album](album-figurine.md) propone il box B14 da quattro carte (P10, M11, A03, S02) dietro due pozzi sfalsati nella galleria inferiore. Verificare radar, roccia senza segni, trasporto e apertura in nave.
- [ ] **Audio.** Preparare vento, raffiche e suoni degli incontri. Verificare i volumi rispetto ai segnali di pericolo e il passaggio alla musica della nave.
- [ ] **Editor.** Controllare pennelli per pianeta d’origine, anteprima, vincoli di posa, annulla, ripristina, salvataggio, riapertura e prova della bozza.
- [ ] **Ultima passata grafica.** A mappa definitiva aggiungere dettagli ai bordi e negli spazi vuoti. Ricontrollare la leggibilità dei percorsi e delle minacce.
- [ ] **Verifica e pubblicazione.** Testare carta, atterraggio, editor, pericoli, morte e ritorno. Aggiornare gli indicatori di livello e musica, la guida e l’atlante con schermate Godot dei contenuti giocabili. Per nuovi ingredienti o sblocchi rigenerare icone e mappa della produzione.
