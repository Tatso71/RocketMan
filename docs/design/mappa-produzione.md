# Mappa di produzione di RocketMan

## Spedizioni arcade

All’inizio della spedizione l’astronauta esce dalla nave. I blob aspettano la prima azione. I blocchi metallici beige sotto la nave formano una piattaforma continua indistruttibile. Scava e costruisci scale ai lati della piattaforma. Solo Cenere ha una scala laterale per il tutorial.

Nel tutorial su Cenere, Robbie guida la raccolta di 8 diamanti blu fisici e il rientro a bordo. La ricarica rende disponibile la partenza per Ocra senza scalare i diamanti dal saldo. Il tutorial è obbligatorio solo alla prima visita. Al ritorno su Cenere puoi ripartire liberamente.

Su Cenere il jetpack è disattivato. Su Ocra si parte senza jetpack. Su Ocra si usano raggio di livello 1, granate normali e scale. Il raccogli gas è disattivato. La mappa contiene quattro gallerie asciutte, brecce da aprire con le granate e pozzi da risalire. L’obiettivo di Ocra richiede il deposito di 100 diamanti blu. Puoi viaggiare anche con obiettivi incompleti sulle tratte alla portata della batteria. Decollare e riatterrare sullo stesso pianeta non consuma batteria. I progressi restano sul pianeta durante la sessione.

Le sacche facoltative di Ocra contengono vene di diamanti blu. Le nuove sacche ospitano Blob Rossi. La [mappa annotata](ocra-mappa-zone.png) identifica le zone da A a Q. Su Ocra la piattaforma della nave è continua e le scale si costruiscono ai lati. Su Cenere una scala laterale è già montata.

Parte delle vene di Ocra è sepolta sotto terreno scavabile. Nelle zone J, K e O si trovano anche nove diamanti blu liberi.

Cenere e Fulmen non ospitano compagni locali. Su Ocra nella storia Luccivola si unisce gratis al primo deposito della creatura. Viridia ospita Echofin, Ferrum ospita Mossback e Nox ospita Sporello. Solo le creature locali contano per il relativo obiettivo. La squadra ha tre posti. Il Radar segnala solo le specie già incontrate. Avvicinati con la visuale libera per registrare la scoperta nell’album permanente, consultabile a bordo in Ordine armi. Se Luccivola fugge, segui la scia luminosa.

Su Ocra, Ferrum, Viridia, Fulmen e Nox i contatori registrano pezzi fisici. Apri Ordine armi a bordo per vedere valore e rarità di ciascuna gemma. Fuori dalla nave Esc apre solo la pausa e le impostazioni audio. Il saldo e i prezzi sono espressi in diamanti blu equivalenti. Il laboratorio accetta tutti i colori. I conteggi per colore e i progressi verso i 50 diamanti blu restano invariati. Le creature depositate, lo studio delle specie e la squadra seguono la nave tra pianeti durante la partita. Le catture in bolla restano provvisorie fino al deposito.

Una granata normale colpisce anche il pilota entro il raggio di scavo più mezzo metro, con visuale libera prima dello scoppio. Il danno varia da un quarto di cuore a un cuore in base alla distanza. Il pilota perde il 20% dei diamanti fisici in viaggio, almeno uno se presenti e fino a 8 pezzi. Rimbalzano lontano dalla granata e si recuperano dopo 0.8 secondi. Su Cenere il danno massimo è mezzo cuore e si perde al massimo un diamante.

### Ingredienti raccoglibili

**Pacchetti di figurine** · In editor scegli Pacchetti di figurine e posa da 1 a 4 figurine in una roccia scavabile senza vena. Un altro pennello cambia la quantità. Togli pacchetto libera la roccia. Il Radar equipaggiato dal livello 2 segnala fino a tre box vicini. Ogni box occupa una bolla di Robbie. Alla nave i box si aprono in sequenza. Le carte restano nella sessione. Ogni doppione aggiunge al saldo un diamante del colore della sua rarità, senza avanzare la missione. Valori provvisori. In `arcade/album/viridia_trial.tscn` il Radar parte già attivo.

<img src="../../assets/ui/items/bat_wing.svg" width="24" alt=""> **Ali di pipistrello** · Su Fulmen ogni Pippilettrico eliminato con una bomba lascia un’ala finché la colonia esaurisce la quantità impostata in editor. Da 0 a 1 per 5 individui, da 0 a 2 per 10. Più esplosioni condividono la stessa riserva. Le due colonie pubblicate hanno dieci individui e due ali ciascuna. La riserva si ripristina tornando dopo un atterraggio su un altro pianeta.

<img src="../../assets/ui/items/earth_shard.svg" width="24" alt=""> **Scheggia di madre terra** · A Vulcania i Lapilli disgustosi custodiscono una scheggia sotto lo sperone. Schiva la sortita e toccala con un posto libero per la bolla. Il magnete non la sposta. I Lapilli inferociti puntano alla bolla. Il raggio li disperde a gruppi, la bomba per 3 secondi. Due Schegge occupano un solo posto anche con più bolle disponibili. Ogni gruppo può riprendersi solo la propria Scheggia. Se il contatore scende da 2 a 1, l’altro gruppo continua a inseguirti. Al deposito spariscono soltanto gli stormi delle Schegge consegnate. [Sequenza illustrata](atlante-fauna.html#Vulcania-due-nidi). Gli altri ingredienti nascono dalle azioni del giocatore.
<img src="../../assets/ui/items/spider_slime.svg" width="24" alt=""> **Bava di ragno** · Tre colpi al bozzolo bianco di Concordia liberano un ingrediente da riportare in bolla, gas urticante e venti ragnetti.
<img src="../../assets/ui/items/spider_heart.svg" width="24" alt=""> **Cuore di mamma ragno** · Su Concordia, ogni piccolo abbattuto durante il pasto su Mammafilo lascia un cuore. Fino a cinque per nido, da riportare in bolla.
Gli ingredienti si depositano al portello, in una bolla per tipo, separati dal saldo. Alla morte si perdono quelli in viaggio. Nel design ogni pericolo autoctono è esclusivo di un pianeta e può fornire un ingrediente per bombe speciali. Su Ocra sono previste le spine dello Sputaspine e la gemma del pungiglione dello Scorpiondino, ottenibile uccidendolo con una bomba a gas al posto della nube verde petrolio. Su Ferrum la bomba al gas X spegne il cirripede. Il gas resta da scegliere e nelle prove si usa il verde. Colpisci il guscio annerito con il raggio per ottenere da 1 a 3 unità di Cenere di ferro. Nella prova di Ferrum, la bocca di Rimbombo pulsa nella tana. Tre rumori ravvicinati accendono i tagli e innescano l’urlo. Dopo 3 secondi di silenzio i tagli si spengono uno alla volta a intervalli di 1,2 secondi. Rimbombo lascia una Goccia d’urlo solo se colpito nei 0,4 secondi di stordimento dopo l’urlo, quando tutte le venature sono spente. Su Viridia il Saltabaccello eliminato a guscio aperto lascia due gusci di baccello. Su Viridia la Soffialia lascia un Pezzo d’ala fatato. È previsto il Succo di liana affamata, da ottenere con un metodo di uccisione ancora da definire. Per l’Agave infame è previsto solo un diamante giallo, ancora da bilanciare. Le ricette miste sono ancora da definire. Nella [prova di Fulmen](fulmen.md#corazzap) Corazzap lascia una Scaglia dura elettrica. Il gas X resta da scegliere e solo nella prova dedicata funziona la bomba verde. Saldatore Pazzo e Miopia Blu non rilasciano ingredienti. Su Duna il [Verme antipatico](duna.md#verme-antipatico) lascia un Dente di verme antipatico alla morte. Il [Gemmivoro](duna.md#gemmivoro) lascia una Gemma madre bianca. Attendi che si dissipi la nube di acido prima di raccoglierla. Lingualunga lascia una Lingua appiccicosa fuxia da portare alla nave in bolla. Nella prova di Duna il gas verde provvisorio annerisce la [Spora di morte](duna.md#spora-di-morte) e converte ogni spora ancora attaccata in un diamante (50% blu, 25% rossi, 25% viola, con arrotondamento e sorteggio dei pareggi). Il gas definitivo resta da scegliere. Su Vulcania Scaldino lascia un Nucleo ardente da trasportare in bolla. Ogni Bombardino abbattuto lascia un Uovo di lava da portare alla nave in bolla. La raccolta dei funghi elettrici richiederà una bomba speciale da definire. La prima dovrà essere ottenibile senza frammenti di fungo elettrico. Sovraccarico è la soluzione provvisoria. Le bombe a gas di base restano disponibili senza ingredienti autoctoni.

<img src="../../assets/ui/items/overload_bomb.svg" width="24" alt=""> **Sovraccarico** (6, caricatore condiviso con le bombe normali). Solo su Fulmen, lancia durante la scarica. All’atterraggio ogni fungo colpito entro il raggio e senza ostacoli produce <img src="../../assets/ui/items/cursed_fungus.svg" width="24" alt=""> **3 pezzetti di funghi elettrici maledetti**.

### Diamanti dei blob

Ogni famiglia di blob ha il 50% di probabilità di portare una gemma, anche alla rinascita. Il colore del premio è indipendente dalla specie. Il pianeta determina i pesi del colore. La seguente tabella mostra la distribuzione di Ocra, incluse le nascite senza premio.

| Diamante | Rarità | Valore in blu | Peso su 100 | Probabilità per nascita | Vene ogni 100 celle idonee | Gemme per vena |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Diamante blu | Comune | 1 | 90 | 45,00% | 8 | 3 |
| Diamante verde | Non comune | 2 | 10 | 5,00% | 3 | 4 |
| Diamante rosso | Raro | 3 | 0 | 0,00% | — | — |
| Diamante viola | Molto raro | 4 | 0 | 0,00% | — | — |
| Diamante giallo | Rarissimo | 5 | 0 | 0,00% | — | — |

Distribuzione per pianeta quando il Blob contiene un diamante. I pianeti futuri sono parametrizzati in anticipo.

| Pianeta | Blu | Verde | Rosso | Viola | Giallo |
| --- | ---: | ---: | ---: | ---: | ---: |
| Cenere | 100% | 0% | 0% | 0% | 0% |
| Ocra | 90% | 10% | 0% | 0% | 0% |
| Viridia | 76% | 20% | 4% | 0% | 0% |
| Ferrum | 70% | 23% | 7% | 0% | 0% |
| Nox | 65% | 24% | 9% | 2% | 0% |
| Fulmen | 62% | 25% | 10% | 3% | 0% |
| Brina | 60% | 24% | 12% | 4% | 0% |
| Pelagia | 58% | 24% | 13% | 4% | 1% |
| Vulcania | 56% | 25% | 13% | 5% | 1% |
| Duna | 54% | 25% | 14% | 6% | 1% |
| Prismara | 52% | 25% | 14% | 7% | 2% |
| Nimbo | 50% | 25% | 15% | 8% | 2% |
| Concordia | 48% | 25% | 16% | 8% | 3% |
| Ombra | 46% | 25% | 17% | 9% | 3% |

Ogni colore estraibile rende in media 24 diamanti blu ogni 100 celle ordinarie del sottosuolo. Le quote si arrotondano sul totale del pianeta e includono le vene iniziali. Le gemme libere sono 4 nella prima galleria e 2 per ogni scia. [Simula la resa delle spedizioni](arcade.html#gemme).

Monta Crea blocchi sulla cintura. Su Cenere e nella spedizione iniziale di Ocra la costruzione è disattivata. Tieni premuto Maiusc e punta una cella libera e asciutta entro la portata del raggio. Il tratteggio azzurro indica dove puoi costruire. Usa il clic sinistro per posare un cubo alla volta. Sul controller usa LT e X. Lo scatto si attiva con Ctrl o RB.

Ogni cubo costa 1 diamante blu. Il laboratorio usa prima il valore degli altri colori. Il mirino mostra quanti blu restano disponibili. Puoi chiudere un foro o costruire una passerella. Distruggere il cubo non restituisce diamanti e non assegna punti. Il totale raccolto per la missione resta invariato.

Il vortice indica un nucleo vuoto. Gli animali pacifici offrono abilità extra.

<img src="../../assets/ui/items/blob_electric.svg" width="24" alt=""> **Elettrico** · Entro 3.5 metri carica un raggio.

<img src="../../assets/ui/items/blob_fissure.svg" width="24" alt=""> **Tana** · La specie e il tempo di riposo variano secondo i pesi del pianeta. Puoi colpire il blob appena spunta. Impiega 1.5 secondi a uscire, gonfiarsi e rimbalzare prima di attaccare. Puoi ostruire la tana con un cubo azzurro.

<img src="../../assets/ui/items/blob_coral.svg" width="24" alt=""> **Corallo** · Al colpo si divide in due. Il sorteggio vale per la famiglia intera. Segui il piccolo che eredita la gemma. La libera quando viene sconfitto senza potersi dividere ancora. [Tipi di blob](ocra-blob.md).

<img src="../../assets/ui/items/blob_egg.svg" width="24" alt=""> **Blob Egg** · L’uovo si rompe a terra. Pepe corre su pareti e soffitti. Schiva il salto quando gli occhi rossi si illuminano. Il morso costa ¼ di cuore.

<img src="../../assets/ui/items/blob_thief.svg" width="24" alt=""> **Blob Ladro** · Presente solo dove piazzato nell’editor, al massimo uno per mappa. Tre colpi ravvicinati liberano la bolla rubata. Recuperala con un posto libero per riportare alla nave la creatura, il gadget o il gas.

Premi E al portello per salire a bordo. Quando il portello si chiude, gli animali in bolla vengono depositati gratuitamente e si apre il laboratorio. Studiare una specie costa 5 diamanti blu e rivela la sua abilità. Cambiare squadra è gratuito. Premi Esc o scegli Torna alla spedizione per uscire. Solo i compagni selezionati ti seguono e attivano i loro bonus.

Per entrare nel lago di Echofin su Viridia, scava la roccia compatta con il raggio di livello 2 oppure porta Luccivola alle radici sul lato opposto. Su Nox entrambe le cortine di spore si aprono con il filtro di livello 2 oppure con Sporello in squadra. Sporello protegge anche dalle nubi naturali. Acidi e attacchi dei blob restano pericolosi.

Hai tre cuori divisi in quarti. Un piccolo di Corallo toglie ¼ di cuore, un adulto o uno sputo acido ½ cuore, una scarica elettrica un cuore. Catturare animali lascia invariata la salute.

<img src="../../assets/ui/items/arcade_heart.svg" width="24" alt=""> **Cuore bonus** · Uno per mappa. Toccalo per recuperare fino a un cuore. A salute piena resta sul posto. Una volta consumato torna solo in una nuova spedizione.

Il casco ha 12 secondi di aria in acqua e acido. Robbie avvisa al 30%. A zero perdi un cuore e poi un altro ogni tre secondi. Porta il casco sopra il pelo del liquido per ricaricare la riserva. Sotto le cascate puoi respirare.

Ogni impulso si ferma sulla prima parete. Tieni premuto per scavare uno strato alla volta. Il raggio base rompe la pietra in due impulsi. Ai livelli 2, 3 e 4 rompe anche la roccia compatta a strati grigio-azzurri in tre, due e un impulso rispettivamente. La breccia ramata con frammenti chiari richiede una bomba. I nuclei neri e lucidi sono indistruttibili.

Gas e acido colorano la tuta e intasano il jetpack. Al 100% di contaminazione il consumo aumenta del 65% e la velocità di salita cala del 20%. Puoi lavarti sotto la cascata. La nave pulisce gratis la tuta a ogni rientro e ripristina la spinta e il consumo normali senza modificare i cuori.

Il jetpack si ricarica ovunque quando non dà spinta, anche in aria, sulle scale e mentre nuoti. I tempi per livello sono 3.2 / 2.6 / 2.1 / 1.7 secondi. Echofin in squadra prolunga il volo e aumenta la velocità di ricarica del 20%. A serbatoio vuoto tieni Spazio o A per ripartire alla prima tacca (20%). In acqua o acido la spinta riprende dopo l’emersione.

Premi L per prolungare gratis la scala dal fondo del pozzo asciutto. A ogni pressione aggiungi fino a 1, 4 o 10 blocchi. Il livello 4 copre tutto il tratto. La scala laterale di Cenere resta protetta per il tutorial.

Clicca le icone o premi 1 per il raggio, 2 per la bomba normale, 3 per l’aspiratore, 4 per la bomba verde e 5 per la viola. B segue l’ordine scelto a bordo. Con il lanciabombe tieni premuto il clic sinistro, mira e rilascia per lanciare. Le bombe normali esplodono con Q, anche in volo. Il raggio di scavo parte da 3.18 m e cresce di 0.38 m per livello.

Le bombe normali fanno sobbalzare gli oggetti vicini al rimbalzo. Allo scoppio la spinta arriva fino a 1.5 m oltre il raggio di scavo. La roccia fa da riparo.

Con l’aspiratore tieni premuto il clic sinistro e segui la nube. Lo strumento riconosce il colore e riempie la bolla trasportata da Robbie senza consumare bombe. La portata passa da 2.00 a 2.35, 2.70 e 3.05 metri.

Il cono si amplia da 40° a 44°, 48° e 52°. Da vicino raccogli più in fretta. Puoi aspirare in sicurezza finché resti fuori dalla nube. Solo il contatto del corpo con il gas naturale sporca la tuta durante la raccolta. Il filtro riduce la contaminazione e Sporello protegge dalle nubi naturali.

Puoi completare una bolla con gas dello stesso colore anche a carico pieno. Al 100% rilascia e premi di nuovo per riempire un’altra bolla se hai posto. Il gas in eccesso resta nella nube. Alla nave i depositi dello stesso colore si sommano tra i viaggi. Il laboratorio conserva il gas avanzato dopo ogni conversione. Le bombe preparate esplodono all’atterraggio e liberano una nube per quattro secondi. L’aspiratore raccoglie solo gas naturale. Su Nox una nube viola addormenta il fungo a soffietto fino a tre secondi dopo la sua scomparsa. Le reazioni di creature, materiali e blob restano da scegliere.

Ogni creatura appena raccolta, gadget, bolla di gas o tipo di ingrediente occupa un posto. La prima bolla è gratuita. A bordo seleziona le bolle in alto per sbloccare la seconda con 5 diamanti blu equivalenti e la terza con 10. Puoi trasportare fino a 3 carichi insieme. La squadra parte con un posto libero. Sblocca gli altri due dalla sezione Squadra per 5 e 10 diamanti blu equivalenti. I compagni volano liberi e non occupano bolle. Al portello confermi diamanti e bolle. Per vincere deposita tutti gli animali del sito e raggiungi 50 diamanti blu cumulativi. Se muori riparti dalla nave e perdi le bolle e i diamanti in viaggio. Gli animali persi tornano alla tana. Il mondo e le ricerche restano.

- <img src="../../assets/ui/items/gas_bubble_green.svg" width="24" alt=""> 1 bolla di gas verde al 100% + 2 diamanti blu → <img src="../../assets/ui/items/gas_bomb_green.svg" width="24" alt=""> 1 bomba a gas verde
- <img src="../../assets/ui/items/gas_bubble_violet.svg" width="24" alt=""> 1 bolla di gas viola al 100% + 2 diamanti blu → <img src="../../assets/ui/items/gas_bomb_violet.svg" width="24" alt=""> 1 bomba a gas viola

### Gadgets

Le tre posizioni sono separate dalle bolle. La prima è libera. Le altre costano 5 e 10 diamanti blu equivalenti. Seleziona una posizione per aprire il popup. Ogni livello può contenere zero o più gadget. Nell’editor si posizionano in Gadgets, al massimo uno per tipo per livello. Ogni gadget occupa una bolla fino al deposito alla nave. Solo i gadget consegnati appaiono nella lista di bordo. Il jetpack di Fulmen si trova nel bunker di acciaio a 47 m di profondità. È un add-on permanente. Si installa al contatto senza bolla o slot e rimane attivo fra pianeti nella sessione. Tieni premuto il salto in aria per volare. Se perdi la bolla alla morte, il gadget torna nel livello. Monta, Smonta e Sposta sono gratuiti e conservano livello e cariche. La sostituzione ripone il gadget precedente a bordo. La lista scorre con due dita, rotella, barra laterale o comandi direzionali. In missione usa Z, X, C oppure RT con X, Y o B.

Il + verde apre la conferma del livello successivo. Il jetpack ha un terzo potenziamento da 15 diamanti blu equivalenti. I primi due potenziamenti costano 5 e 10 diamanti blu equivalenti e restano acquisiti tra pianeti durante la partita.

- <img src="../../assets/ui/items/belt_cloak.svg" width="24" alt=""> **Mimetismo** · Ricarica per 4 diamanti blu. I blob ti perdono di vista per 8 s. Restano pericolosi al contatto. Livelli · Invisibile ai Blob per 8 s → Invisibile ai Blob per 10 s → Invisibile ai Blob per 12 s
- <img src="../../assets/ui/items/belt_recall.svg" width="24" alt=""> **Teletrasporto nave** · Ricarica per 7 diamanti blu. Fermo all’asciutto per 2,5 s. Rientri con tutto il carico. Livelli · Rientro in 2.5 s da fermo → Rientro in 2.0 s da fermo → Rientro in 1.5 s da fermo
- <img src="../../assets/ui/items/belt_heal.svg" width="24" alt=""> **Ricarica totale** · Ricarica per 8 diamanti blu. Ripristina tutti e tre i cuori. Usala quando sei ferito. Livelli · Ripristina tutti i cuori → Cura e scudo per 1 s → Cura e scudo per 2 s
- <img src="../../assets/ui/items/arcade_magnet.svg" width="24" alt=""> **Magnete** · Riutilizzabile. Passivo. Estende di 0,60 m il raggio di raccolta mentre è equipaggiato. Livelli · Raccolta a +0.60 m → Raccolta a +1.20 m → Raccolta a +1.80 m
- <img src="../../assets/ui/items/radar.svg" width="24" alt=""> **Radar** · Riutilizzabile. Mostra le distanze. Usa il tasto dello slot per cambiare bersaglio fra le scoperte dell’album. Livelli · Distanze e bersagli → + nome specie e ricerca box → Tutte le creature
- <img src="../../assets/ui/items/helmet_cell.svg" width="24" alt=""> **Luce sul fucile** · Riutilizzabile. Passiva. Aumenta il raggio della luce del fucile senza consumare cariche. Livelli · Luce a 6.7 m → Luce a 8.2 m → Luce a 9.7 m
- <img src="../../assets/ui/items/blue_cube.svg" width="24" alt=""> **Crea blocchi** · Riutilizzabile. Maiusc + clic o LT + X per posare un blocco al costo di un diamante blu. Livelli · 1 blu per blocco · Maiusc + clic

Sparare o scattare interrompe il mimetismo. Il Teletrasporto nave ha tre cariche al primo deposito. Seleziona uno slot e scegli Monta. Riporlo o spostarlo conserva le cariche. Movimento e danni interrompono la preparazione senza consumare cariche. Al rientro il portello conferma il carico. A zero cariche seleziona Ricarica teletrasporto nel popup per acquistare una ricarica completa al prezzo indicato. Il pagamento in diamanti gialli è una proposta.

### Potenziamenti

Sulla plancia scegli il + di uno strumento. Robbie può richiamare un diamante sciolto entro un metro, a visuale libera. Dal livello 2 la pausa tra i richiami passa da 2,5 a 1,75 e poi a 1 secondo. I livelli costano 5, 10 e 15 diamanti blu equivalenti. La conferma mostra il beneficio e il costo in diamanti blu equivalenti. Creature permette di studiare e scegliere i compagni. Laboratorio ingredienti mostra la scorta depositata. Fabbrica bombe usa le boccette verdi e fucsia. La boccetta gialla è solo illustrativa.

- <img src="../../assets/ui/items/arc_ray.svg" width="24" height="24" alt=""> **Raggio** · 5 → 10 → 15
- <img src="../../assets/ui/items/arcade_bomb.svg" width="24" height="24" alt=""> **Bombe** · 5 → 10 → 15
- <img src="../../assets/ui/items/gas_intake.svg" width="24" height="24" alt=""> **Aspiratore** · 5 → 10 → 15
