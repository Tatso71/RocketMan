# RocketMan · Menu iniziale e ripresa della storia

Direzione concordata per la campagna Arcade. Una prima schermata 3D con Sfera, Terra, dialoghi, impostazioni e passaggio al prologo è in prova. Le conseguenze delle difficoltà e il salvataggio della campagna sulla carta stellare sono da collegare alla progressione. Il prologo e la carta stellare sono già giocabili.

## Schermata iniziale

Una scena 3D in tempo reale mostra la Sfera in orbita terrestre. La Terra occupa buona parte del lato sinistro e continua oltre il bordo dell'inquadratura. Il globo è inclinato verso l'Europa per rendere riconoscibile l'Italia, con un alone atmosferico azzurro e nubi in movimento. Il cielo nero mostra le stelle lontane. La Sfera occupa il terzo destro e ruota lentamente sul proprio asse. I piccoli detriti nello spazio scorrono in primo piano e suggeriscono la velocità orbitale. La composizione lascia spazio per i comandi e per i sottotitoli.

| Posizione | Elemento |
| --- | --- |
| Sinistra, parte superiore | Titolo RocketMan |
| Sinistra, zona centrale | **GIOCA**, pulsante principale di grande formato |
| Sotto GIOCA | Modalità selezionata tra parentesi |
| Sinistra, sotto GIOCA | Configurazione e Credits |
| Fascia inferiore | Battute del pilota e di Robbie |
| Destra | Sfera in orbita, visibile anche quando si naviga tra i comandi |

Tipografia semplice, testo bianco e accenti ciano della strumentazione della Sfera. Una sfumatura scura discreta facilita la lettura sullo sfondo terrestre. Ogni pulsante mostra chiaramente il focus, il passaggio del mouse e la pressione. Si naviga con tastiera, mouse o controller. GIOCA ha il focus iniziale.

La Terra usa la mappa globale Blue Marble di Reto Stöckli (NASA/GSFC), [NASA Scientific Visualization Studio, visualizzazione 2915](https://science.nasa.gov/svs/blue-marble-a-seamless-image-mosaic-of-the-earth-wms/). Il disco, il movimento e l'illuminazione sono calcolati dal renderer del gioco.

## Dialoghi di attesa

Il pilota sta tornando a casa e non vede l'ora di rivedere la figlia. Robbie la conosce bene e mantiene un canale privato di comunicazione con lei, a insaputa del padre. Durante il dialogo affiorano piccoli dettagli sulla vita di Nina che il robot non dovrebbe conoscere. Il giocatore può intuire l'amicizia segreta. I nomi di lavoro del [Diario](diario.html) sono Elio e Nina.

Le conversazioni sono brevi, intervallate da alcuni secondi di silenzio. Si riproducono in loop, scegliendo scambi interi in ordine variabile senza ripetizioni immediate. Il testo compare nella stessa tipografia e con i colori distintivi dei personaggi già usati nelle cutscene. I dialoghi sono esclusivamente tra il pilota e Robbie. Si interrompono quando si apre Configurazione o si preme GIOCA.

Prime conversazioni da provare.

| Pilota | Robbie |
| --- | --- |
| Non vedo l'ora di riabbracciare Nina. | Ti ricordo che le hai promesso un regalo dallo spazio. |
| Mi manca perfino quando mi ruba le patatine. | Ora prende solo quelle croccanti. |
| E tu come lo sai? | Deduzione statistica. |
| Robbie, preparati. Tra poco siamo a casa. | Ho già preparato una lista delle tue scuse per il ritardo. |
| Quando atterriamo, prima cosa: una pizza gigante. | Per Nina, margherita senza origano. |
| Ma se lo adorava… | Allora lo facciamo mettere a parte. |

## Da GIOCA alla partita

Al comando GIOCA scompaiono i pulsanti e le didascalie di attesa. La sequenza comincia immediatamente dalla stessa inquadratura e dallo stesso modello della Sfera. La modalità scelta viene acquisita prima della partenza.

| Tempo di prova | Evento |
| --- | --- |
| 0–0,3 s | Dissolvenza dei comandi e interruzione del dialogo di attesa |
| Circa 3–5 s dopo la dissolvenza dei comandi | La camera si allontana dolcemente e la battuta del pilota rimane visibile per il tempo necessario alla lettura |
| Apertura e permanenza del wormhole | Si apre a destra della Sfera un wormhole più piccolo. La durata e le curve provengono dal montaggio salvato del prologo. Le stelle e le particelle vengono attirate verso il centro. La Sfera arretra leggermente per resistere, poi accelera e compie due giri sullo stesso asse del prologo prima di sparire nel vortice |
| Fine del wormhole | Chiusura con lo stesso tempo e curva del prologo, suono caratteristico e dissolvenza a nero |
| Schermo nero | Caricamento e passaggio alla destinazione corretta |

I tempi sono valori iniziali di regia da verificare. Dopo la prima visione si può prevedere di saltare la sequenza con Esc o Start, mantenendo rapido l'accesso a una partita esistente. La transizione usa il wormhole e la Sfera già realizzati per il prologo.

- [ ] Aggiungere scariche elettriche irregolari tra il bordo del wormhole e lo scafo della Sfera durante la resistenza e il risucchio. Le scariche diventano più intense quando la nave si avvicina al vortice e cessano quando viene inghiottita.

### Prima lista di battute di partenza

Il pilota pronuncia una sola frase. Per ottenere varietà, il repertorio è traducibile e viene mescolato senza ripetizioni consecutive. Deve crescere durante la scrittura della storia.

1. Hey Robbie, senti anche tu uno strano sapore metallico sotto la lingua?
2. Robbie, quelle lucine sul pannello dovrebbero lampeggiare tutte insieme?
3. Dimmi che quel rumore fa parte della manovra.
4. Robbie, mi sa che oggi abbiamo preso la strada panoramica.
5. Ho come l'impressione che la gravità non sia d'accordo con noi.
6. Non mi ricordo di aver ordinato l'effetto terremoto.
7. Robbie, ti prego, dimmi che non hai toccato il pulsante rosso.
8. Interessante. Il caffè sta galleggiando verso il finestrino.
9. Hai controllato l'ultimo aggiornamento del navigatore?
10. Robbie, hai presente quando ti ho detto che mi fidavo dei tuoi calcoli?
11. Questo è il momento in cui dovresti dirmi che è tutto normale.
12. La prossima volta facciamo un viaggio in treno.

Le frasi sul ritorno a casa possono apparire nel dialogo di attesa. Durante la ripresa, le battute di partenza restano indipendenti dallo stato della storia.

### Destinazione dopo il caricamento

```mermaid
flowchart TD
    M[Menu in orbita terrestre] -->|Gioca| W[Wormhole e schermo nero]
    M -->|Configurazione| C[Impostazioni]
    C --> M
    M -->|Credits| R[Credits]
    R --> M
    W --> S{Partita valida da riprendere?}
    S -->|No| P[Prologo]
    P --> T[Cenere e tutorial]
    T --> A[Carta stellare]
    S -->|Sì| A
    A -->|Vai| V[Viaggio e atterraggio]
    V --> E[Spedizione]
    E -->|Decolla| A
    A -->|Salva ed esci| M
```

La prima partita continua con il prologo attuale nello spazio sconosciuto. La partita esistente recupera il sistema stellare, l'orbita esatta del pianeta raggiunto e i progressi salvati. Il prologo e il tutorial già conclusi non vengono ripetuti.

## Configurazione

La configurazione si apre sopra la scena 3D con un pannello compatto. La Terra e la nave continuano la loro orbita. Le impostazioni audio e della lingua possono cambiare anche durante una partita.

### Modalità di gioco

Riprendiamo i quattro nomi e le regole del [Diario di spedizione](diario.html#morte). La modalità scelta vale per tutta la partita. È proposta **Ce la posso fare!** come selezione iniziale. In presenza di una partita esistente la configurazione mostra la sua modalità, così una scelta diversa richiede l'avvio di una nuova partita.

| Modalità | Conseguenza della sconfitta |
| --- | --- |
| Trooooop facile, zio! | Riparti dalla nave con il carico. Da confermare la conservazione completa di gemme, strumenti e progressi della spedizione. |
| Ce la posso fare! | Riparti dalla nave e perdi il carico non depositato. Le gemme perse riappaiono in filoni raggiungibili. Scavi, scale, missioni, acquisti e gemme già depositate restano acquisiti nella sessione. |
| Un gran casino... | Riparti dall'ultimo salto interplanetario completato. Perdi tutti i progressi successivi, comprese le modifiche al terreno. Prima del primo salto riparti dall'inizio. |
| Ma tu sei pazzo!?! | Alla sconfitta termina la partita e ricominci l'intera storia. Il gioco avverte esplicitamente prima dell'avvio. |

Quando selezioni una modalità ne leggi in poche righe le conseguenze prima di confermare. Si propone di mantenere la sola voce GIOCA nella schermata principale e rendere disponibile Nuova partita in Configurazione, con conferma se esiste un salvataggio.

### Altre impostazioni

- Volume musica.
- Volume effetti sonori.
- Lingua dei testi e dei sottotitoli, italiana predefinita e inglese già disponibile nel sistema di traduzione della storia.

Le altre impostazioni di accessibilità, visualizzazione e comandi saranno definite durante lo sviluppo dei menu. Le preferenze di configurazione possono essere salvate indipendentemente dallo stato narrativo della partita.

## Menu di bordo

- [x] Aprire il menu di bordo quando il pilota rientra nella Sfera dalla superficie di un pianeta.
- [x] Mostrare insieme la tuta del pilota, la Sfera e la portata della batteria. La plancia usa i cuori e i contatori di gioco.
- [x] Aprire la carta da terra, consultare gli ingredienti depositati, gestire creature e gadget, fabbricare bombe e confermare i potenziamenti disponibili nella missione.
- [ ] Definire i potenziamenti di rigenerazione e le ricette di evoluzione delle creature. Il rientro gratuito completa soltanto il cuore parziale.
- [ ] Permettere di ricaricare le batterie con i diamanti raccolti. Mostrare il costo e la carica ottenuta prima della conferma. Restano da definire i colori accettati e il tasso di conversione.

Il decollo e il rientro sullo stesso pianeta restano gratuiti.

## Salvataggio della partita

**Regola di campagna.** Si può salvare e uscire solo dalla carta stellare reale mentre la Sfera è in orbita. La carta aperta durante una missione a terra, la carta di prova del launcher e le anteprime dell'editor non consentono il salvataggio della storia. Durante il volo o una cutscene si attende il raggiungimento del prossimo stato stabile di orbita.

Si propone il salvataggio automatico a ogni raggiungimento della carta in orbita e il comando esplicito Salva ed esci. Un'uscita anticipata mostra un avviso chiaro sulla perdita dei progressi dell'ultima spedizione. Prima della prima carta, un'uscita riporta alla nuova partita.

Il salvataggio conserva insieme:

- la modalità di gioco, la posizione nella carta, i pianeti raggiunti e la capacità della batteria cosmica;
- gli equipaggiamenti sbloccati, i livelli, i diamanti depositati, gli ingredienti e le scorte;
- le creature e l'album degli incontri, i task, il completamento dei pianeti e le scene narrative già viste;
- le modifiche persistenti ai pianeti, comprese le rocce, le scale, i cubi, le risorse raccolte, i fluidi, le fenditure e i pericoli modificati.

Nel modo Un gran casino... il checkpoint di sconfitta coincide con l'ultimo salto interplanetario completato, anche se si è salvato e tornati in orbita sullo stesso pianeta nel frattempo. Nel modo Ma tu sei pazzo!?! un esito di sconfitta invalida il salvataggio della partita, così il menu non può riaprire quella corsa. L'invalidazione registra la fine della partita senza creare un nuovo salvataggio di avanzamento a terra.

Questa regola sostituisce la precedente proposta di salvataggio a ogni deposito delle [schede di lavoro](manuale-lavoro.html#budget). I depositi aggiornano lo stato della sessione corrente, che verrà scritto quando la Sfera torna in orbita. Le modalità di ripresa e la conservazione dell'album di campagna dovranno usare lo stesso stato.

## Localizzazione ed editor

Riutilizzare il registro dei testi `arcade/story/text.gd` e i dizionari per lingua. Assegnare una chiave stabile a ogni battuta, modalità, voce di menu e sottotitolo. Le durate possono restare modificabili con l'editor delle cutscene già presente. La scena del menu deve essere provabile dal launcher di sviluppo, che continua a mostrare le scorciatoie tecniche.

Credits resta una voce della schermata iniziale. Contenuto e impaginazione saranno decisi in seguito.

## Verifiche previste

- Prima esecuzione e ripresa di una partita salvata da due pianeti diversi.
- Il menu è leggibile anche con la Terra in movimento e su uno schermo piccolo.
- GIOCA chiude i dialoghi di attesa senza sovrapposizioni e la battuta di partenza cambia nei tentativi successivi.
- Nessun salvataggio di campagna da un pianeta, durante il volo o dalle modalità di prova.
- Interruzione imprevista durante un salto, ripresa dall'ultima carta stabile e assenza di doppio accredito di risorse.
- Una sconfitta in ciascuna delle quattro modalità, compresa la verifica della partita definitivamente conclusa nella più difficile.
- Configurazione di musica, effetti e lingua con ripristino delle preferenze dopo la riapertura.
